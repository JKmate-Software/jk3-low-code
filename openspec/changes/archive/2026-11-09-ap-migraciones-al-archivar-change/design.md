# Design

## Context

El circuito tiene cuatro piezas, cada una en su repo (ver proposal.md, Impact):

```
jkmate-apply ──execute-query(sql, change)──▶ firebird-desarrollo (fork mcpFirebird)
                                               │ en la conexión del pool:
                                               │   login de sesión (al abrir la conexión física)
                                               │   SET_CONTEXT OPENSPEC_CHANGE = change | NULL
                                               ▼
                                         DESARROLLO ── DDL_AUDITAR_DB ──▶ DB_AUDITORIA_CAMBIOS
                                                                          (NOMBRE_CHANGE, autor real)
jkmate-archive
  ├─ archive (sin cambios)
  ├─ adopción: aplicados/ del change → objetos → filas sin change → ok → SP de adopción (FM)
  ├─ ClienteFlutterMigraciones --subir --change=X --dry-run → JSON
  ├─ ok explícito
  └─ ClienteFlutterMigraciones --subir --change=X → COD_SCRIPT
```

Restricciones que fijan el diseño:

- El pool del fork no garantiza la misma conexión entre llamadas, así que el change viaja en cada
  llamada y no como estado de sesión ni como variable de entorno.
- RN-01 (todas las filas de un objeto se suben juntas) gana sobre el filtro por change. Que un mismo
  objeto lo toquen dos changes es muy poco probable.
- La orquestación de la subida existe una sola vez, en ClienteFlutterMigraciones. Este repo no la
  reimplementa.

## Goals / Non-Goals

**Goals:**
- Que todo DDL que aplica el agente quede atribuido a su change sin intervención del desarrollador.
- Que los DDL aplicados a mano para scripts del change puedan sumarse a la migración con
  confirmación.
- Que nada se suba al repositorio central sin previsualización y ok explícito.

**Non-Goals:**
- Subir DDL que no tenga relación con scripts de `db-scripts/` del change.
- Resolver conflictos de hash desde el agente.
- Generar migraciones en otro momento que no sea el archive (por ejemplo, al aplicar).

## Decisions

### D1. El change va como parámetro de cada `execute-query`, no por `.env`

`jkmate-apply` ya sabe qué change está aplicando en cada momento. Si el valor viviera en una variable
de entorno del server MCP, quedaría fijo desde que arranca la sesión y mezclaría changes aplicados en
la misma sesión. Si viviera como estado del server, una conexión reutilizada del pool podría arrastrar
el valor anterior.

Alternativa descartada: una tool `fijar_change` con estado en el server, por el riesgo de que el valor
quede pegado.

### D2. Detección del soporte por schema de la tool

`jkmate-apply` mira si el schema de `execute-query` declara `change` (ToolSearch ya lo expone). Sin
soporte, aplica igual y avisa (spec `aplicacion-cambios-bd`). Mandar el parámetro sin que la tool lo
declare haría fallar la llamada (`additionalProperties: false`).

### D3. Correlación por objeto con un script determinista

Un script `jkmate-archive/scripts/objetos-del-change.ps1` hace la correlación, en la línea de
`partir-sql.ps1`:

1. Recorre `db-scripts/*/aplicados/*.sql`, también los `revertir-*`.
2. Se queda con los que tienen `-- Change: <nombre>` en el encabezado.
3. Parte cada archivo con la misma lógica que `partir-sql.ps1`.
4. Por cada sentencia, devuelve `TIPO_OBJETO`, `NOMBRE_OBJETO` y la fecha del prefijo del archivo, con
   los mismos valores de tipo que usa `DDL_AUDITAR_DB` (`PROCEDURE`, `TABLE`, `TRIGGER`, `VIEW`,
   `EXCEPTION`, `SEQUENCE`, `INDEX`, `DOMAIN`, `FUNCTION`, `PACKAGE`, `PACKAGE BODY`). El trigger no
   audita `ALTER SEQUENCE` ni `SET GENERATOR`: esas sentencias no generan objeto.

Las candidatas a adoptar son las filas de `DB_AUDITORIA_CAMBIOS` con `COD_MIGRACION IS NULL`,
`NOMBRE_CHANGE IS NULL`, objeto dentro de esa lista y `FECHA` mayor o igual a la del primer aplicado
del change. Se consultan con `SELECT` por `firebird-desarrollo`. Se excluyen los objetos que ya tienen
alguna fila pendiente con el change. RN-01 las suma igual al lote, así que preguntar por ellas no
cambia el resultado. Se ve en la prueba integral (6.1): declinar la adopción de un `ALTER` manual no
lo sacó del dry-run.

En la previsualización, la herramienta consolida cada objeto en su último estado y lista solo esa
fila. Las anteriores viajan igual: quedan con `OMITIDO_OPTIMIZACION = 1` al subir. Por eso, después
del dry-run, `jkmate-archive` consulta las filas pendientes del change cuyo `COD_AUDITORIA` no está
en `filas` y las muestra como consolidadas.

Alternativa descartada: que el agente lea los SQL y deduzca los objetos. Es menos repetible y más
caro en contexto.

### D4. La adopción se hace con el SP de FirebirdMigraciones, con ok propio

Etiquetar filas modifica DESARROLLO fuera del flujo de `db-scripts/`. Por eso:

- se hace solo con `SELECT * FROM SPDB_ADOPTAR_CAMBIOS_CHANGE(NOMBRE_CHANGE, TIPO_OBJETO,
  NOMBRE_OBJETO, COD_AUDITORIA)` de FirebirdMigraciones (es un SP selectable), que únicamente toca filas con
  `COD_MIGRACION IS NULL AND NOMBRE_CHANGE IS NULL` y devuelve `CANTIDAD_ADOPTADA`, `RESULTADO` y
  `MENSAJE_ERROR`. Se pasa `COD_AUDITORIA` por cada fila confirmada, para no adoptar por objeto filas
  que el desarrollador no vio;
- se ejecuta con `execute-query` de `firebird-desarrollo`;
- se hace solo después de un ok explícito sobre la lista de filas mostrada.

`CLAUDE.md` lo documenta como la única escritura sobre DESARROLLO que no pasa por `db-scripts/`, con
su propia confirmación. Nunca es un `UPDATE` directo a la tabla.

Alternativa descartada: delegar la adopción en ClienteFlutterMigraciones (`--adoptar=<códigos>`).
Mezcla dos decisiones del desarrollador en una sola invocación y la previsualización no podría
mostrar el resultado antes de adoptar.

### D5. Subida por el modo consola de ClienteFlutterMigraciones

`jkmate-archive` invoca el ejecutable configurado en `.env` con `--subir --conexion=<conexión>
--change=<nombre> --descripcion=<texto>`, primero con `--dry-run`. Lee el JSON de stdout y el código
de salida. La descripción se arma con el nombre del change y la trazabilidad de `proposal.md`
(tarea y ticket), si existe.

Los nombres finales de los flags, el esquema JSON y los códigos de salida son los del change
`subida-cambios-modo-consola` de ClienteFlutterMigraciones, y este repo no los redefine. Según su
diseño, la salida es un JSON v1 por stdout y los códigos de salida son:

| Código | Significado |
|---|---|
| 0 | OK |
| 1 | Error |
| 2 | Sin cambios |
| 3 | Conflicto de hash |
| 4 | Uso inválido |
| 5 | Precondición local: sin sesión, conexión inexistente o esquema viejo |

El código 2 es el caso "no hay nada que subir": se informa y no es un error. El 5 se trata como
"herramienta no disponible" (spec `migracion-change-archivado`).

Hay un caso de código 1 que pide un aviso especial: `staging: "sin_registro_local"` significa que el
Repositorio ya confirmó pero falló el registro local. `jkmate-archive` informa el `COD_SCRIPT` y
avisa que la migración existe en el repositorio central y que el registro local hay que resolverlo
desde ClienteFlutterMigraciones. Nunca reintenta la subida.

El dry-run y las salidas con error antes de confirmar cancelan el lote en ClienteFlutterMigraciones.
Un `staging: "abandonado"` es solo una advertencia y no cambia lo que hace `jkmate-archive`.

El stdout llega cuando se invoca el ejecutable desde un shell (validado en
`subida-cambios-modo-consola`), así que no hay `--salida`: el JSON se lee de stdout y los mensajes
para personas salen por stderr.

Alternativa descartada: un MCP propio de migraciones. Duplicaría la orquestación de la subida.

### D6. Variables de configuración

- `.env`:
  - `CF_MIGRACIONES_EXE`: ruta del ejecutable;
  - `CF_MIGRACIONES_CONEXION`: nombre de la conexión cliente configurada en la app que apunta a
    DESARROLLO.
- `.env`, login de sesión de `firebird-desarrollo` (change `contexto-sesion-change-y-login`):
  - `FIREBIRD_LOGIN_COD_USUARIO_DB`: el código del desarrollador en `DB_USUARIOS` de DESARROLLO.
  - `FIREBIRD_LOGIN_CLAVE`: lo exige `SPDB_LOGIN_USUARIO`, que pide la clave en texto plano.

  Son configuración propia de cada desarrollador, así que van en el `.env` gitignorado del repo y no
  en `.mcp.json`, en `.env.example` con valor ni en otro archivo versionado. El fork las toma de ahí
  porque carga el `.env` de su directorio de trabajo (`dotenv`), que es la raíz del repo cuando lo
  lanza Claude Code. Si la misma variable está definida en el entorno del usuario, gana esa (`dotenv`
  no la pisa). Después de editar `.env` hay que reiniciar el server MCP. Si falta una de las dos
  variables, el fork falla con un error que la nombra. Si faltan las dos, no hace login y los cambios
  siguen quedando como ANONIMO.

  Alternativa descartada: variables de entorno del usuario, como `FIREBIRD_PASSWORD`. Quedaría la
  configuración repartida en dos lugares sin ganar seguridad, porque `.env` ya está gitignorado.

### D7. Procesos de la migración

La migración lleva los códigos de proceso (`COD_PROCESO_SISTEMA`) de los formularios del change, con
`--cod-proceso=<n>[,<n>...]` de ClienteFlutterMigraciones.

- **Formularios del change**: el primer tramo de `specs/<formulario>/...` del change archivado, más
  las carpetas `db-scripts/<Formulario>/` con scripts del change en `aplicados/`. Se excluyen
  `flujo-agente` y cualquier tramo que no sea un formulario.
- **Código de cada formulario**:
  1. Carpeta `JK3-ADA/Forms/<cod>-<nombre>/` si está montada (match por `<nombre>`, sin distinguir
     mayúsculas).
  2. Si no: `SELECT COD_PROCESO_SISTEMA, PROCESO, NOMBRE FROM PROCESOS_SISTEMAS WHERE
     UPPER(PROCESO) = UPPER('abm/' || ?)` por `firebird-desarrollo`.
  3. Sin resultado o con más de uno: no se resuelve y se avisa.
- No se verifica contra el repositorio central: el código es el mismo en todas las instancias.
- Change sin formularios: se sube sin procesos.
- La previsualización muestra los procesos junto con las filas. El desarrollador puede quitar o
  agregar códigos; su ok cubre filas y procesos. Si cambia los procesos, se repite el dry-run antes
  de pedir el ok.

## Risks / Trade-offs

- **Un DDL de otro dev cae en la ventana de fechas sobre el mismo objeto y se lo adopta por error** →
  la adopción muestra host, proceso y autor de cada fila y necesita ok fila por fila o del grupo
  mostrado.
- **Pasan semanas entre el apply y el archive** → los conflictos de hash los detecta la
  previsualización y bloquean la subida (spec `migracion-change-archivado`).
- **RN-01 arrastra filas de otro change** → se muestran marcadas en la previsualización. Es el
  comportamiento acordado.
- **Fallo a mitad de la subida real** → lo maneja ClienteFlutterMigraciones, con confirmación atómica
  en el repositorio. `jkmate-archive` informa el código de salida y no reintenta.
- **Desfase de nombres entre repos** (flags, columnas, variables) → las tareas de este change que
  dependen de otro repo se escriben después de implementar ese repo, contra lo que efectivamente
  quedó.

## Migration Plan

1. Implementar y desplegar en DESARROLLO FirebirdMigraciones `auditoria-cambios-por-change`.
2. Implementar mcpFirebird `contexto-sesion-change-y-login` y ClienteFlutterMigraciones
   `subida-cambios-modo-consola` (pueden ir en paralelo).
3. Implementar este change. Hasta que esté hecho, los skills siguen como hoy.

Rollback: revertir los skills. Las filas etiquetadas no molestan al flujo manual de
ClienteFlutterMigraciones.

## Open Questions

- Cómo se llama la conexión cliente de ClienteFlutterMigraciones que apunta a DESARROLLO en cada
  máquina. Se resuelve al configurar `.env`, sin impacto en el diseño.
