## Context

Ver `proposal.md` -- Why. El SP `CUBO_INHUMADOS_SEV_SEP` vive en la BD de la instancia de Empresa
Flores (no en `DESARROLLO`); toda la evidencia de este design se obtuvo pidiéndole al desarrollador
que corriera consultas diagnósticas manualmente y compartiera los resultados. El SP tiene dos ramas
(`ES_INHUMACION = 0` y `ES_INHUMACION = 1`); solo la rama 0 (usada por el panel "Extintos") filtra por
`EXTINTOS.FECHA_FALLECIMIENTO` -- la rama 1 ya filtra por `SERVICIO_SEPELIO.FECHA_HORA_INHUMACION`
(fecha de servicio) y no tiene el problema que motiva este change.

El desarrollador confirmó (2026-09-01) las 4 preguntas abiertas de `proposal.md` y aportó el DDL real
vigente de `CUBO_INHUMADOS_SEV_SEP`, usado para escribir
`db-scripts/cubos_paneles/pendientes/agregar-filtro-fecha-servicio-cubo-extintos.sql`.

## Goals / Non-Goals

**Goals:**
- Que el panel "Extintos" pueda encontrar servicios de sepelio aunque `EXTINTOS.FECHA_FALLECIMIENTO`
  esté mal cargada, dándole al llamador la opción de filtrar por fecha de servicio en lugar de (o
  además de) fecha de fallecimiento.
- Mantener compatibilidad binaria con el llamado posicional actual (`FECHA_DESDE`, `FECHA_HASTA`,
  `ES_INHUMACION`) -- ningún caller existente debe romperse.

**Non-Goals:**
- No se corrige el dato de origen (`EXTINTOS.FECHA_FALLECIMIENTO` mal cargada) -- eso es un problema
  de calidad de datos separado, fuera del alcance de este change.
- No se modifica la rama `ES_INHUMACION = 1` del procedure (no tiene el problema).
- No se actualiza el `CONSULTA_SQL` de `DATASET_PANELES` del panel "Extintos" ni la UI del formulario
  en la instancia de Flores -- eso queda como tarea manual del desarrollador en esa instancia,
  documentada en `tasks.md` pero no ejecutada por este change.

## Decisions

**Filtro OR entre dos rangos de fecha independientes, en vez de reemplazar el campo de filtro.**
La alternativa más simple hubiera sido cambiar `E.FECHA_FALLECIMIENTO` por `S.FECHA` directamente en
el WHERE. Se descartó porque el desarrollador pidió explícitamente preservar ambos criterios como
opciones independientes (uno, otro, o los dos) -- hay casos de negocio donde filtrar específicamente
por fecha de fallecimiento real sigue siendo válido (por ejemplo, para reconciliar contra registros
civiles), y perder esa opción sería una regresión funcional aunque resuelva el bug reportado.

**Parámetros nuevos opcionales con `DEFAULT NULL`, agregados al final de la firma.**
Firebird soporta parámetros de entrada con valor por defecto agregados al final de la lista; esto
preserva el llamado posicional existente de 3 argumentos (`CUBO_INHUMADOS_SEV_SEP(:FECHA_DESDE,
:FECHA_HASTA, 0)`) sin tocar el webservice/panel actual, que sigue funcionando igual hasta que alguien
decida pasar los nuevos parámetros.

**Lógica OR con ambos extremos del par requeridos ("todo o nada" por par).**
Un rango solo aplica si sus dos extremos (`DESDE`/`HASTA`) están informados -- un extremo suelto no
filtra nada, para evitar comparaciones contra `NULL` con resultado ambiguo. Si ningún par está
completo, el procedure no devuelve filas (evita que una llamada mal armada devuelva toda la tabla sin
querer).

**No se retrofittea el contrato `RESULTADO`/`MENSAJE_ERROR` de `firebird-conventions`.**
`CUBO_INHUMADOS_SEV_SEP` es un procedure de listado (`SUSPEND` por fila, sin prefijo `PROC_LIST_`)
que ya predata esa convención. El contrato de retorno estándar aplica a operaciones invocadas
directamente por la app externa, no a procedures tipo dataset que devuelven múltiples filas -- migrar
su forma completa (naming, contrato de retorno) es una reestructuración mayor, fuera del alcance de
este change, que se limita a agregar el filtro pedido sin tocar la forma general del procedure.

**Alcance del cambio SQL: solo la rama `ES_INHUMACION = 0`.**
La rama 1 ya resuelve el problema de origen (filtra por fecha de servicio, no por fecha de
fallecimiento) -- replicar el cambio ahí no tiene efecto observable y agrega superficie de cambio
innecesaria en un procedure que no se puede probar desde esta instancia.

## Risks / Trade-offs

- [Cambiar la firma del procedure en la BD de producción de Flores sin acceso de este repo para
  probarlo] → Mitigación: el script se entrega como texto en `db-scripts/cubos_paneles/pendientes/`
  para que el desarrollador lo revise y aplique manualmente, con los escenarios de `specs/` como guía
  de qué validar antes de dar el fix por bueno.
- [La lógica OR podría devolver un servicio filtrando por fecha de servicio aunque su fecha de
  fallecimiento real quede fuera de cualquier rango razonable -- comportamiento intencional, pero
  podría sorprender a otro consumidor del procedure que no espere ese comportamiento] → Mitigación:
  documentado explícitamente en la spec (`Requirement: Filtro por fecha de servicio independiente...`)
  como comportamiento esperado, no un efecto secundario oculto.
- [Sin acceso a la BD de Flores desde este repo, no hay forma de correr un test automatizado contra
  el procedure modificado antes de que el desarrollador lo aplique] → Mitigación: los escenarios de
  `specs/cubos_paneles/filtro-fecha-servicio-panel-extintos/spec.md` están redactados para poder
  ejecutarse manualmente contra los 13 códigos de servicio ya diagnosticados en la conversación de
  este change (12138, 12139, 12140, 12143, 12321, 12363, 12369-12375) como caso de regresión conocido.

## Migration Plan

1. El desarrollador aplica el script de `db-scripts/cubos_paneles/pendientes/` contra la BD de
   Flores (fuera de este repo/instancia).
2. Verifica manualmente que los 12 servicios previamente faltantes (excluyendo el anulado `12321`)
   aparecen al pasar `FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO` cubriendo julio/agosto 2026.
3. Actualiza el `CONSULTA_SQL` de `DATASET_PANELES` del panel "Extintos" y la UI correspondiente en la
   instancia de Flores para exponer los nuevos parámetros (fuera del alcance de este change, ver
   `tasks.md`).
4. Rollback: `CREATE OR ALTER PROCEDURE` con la firma y el WHERE originales (sin los dos parámetros
   nuevos) -- reversible sin pérdida de datos, ya que no hay cambios de esquema de tablas.
5. (Agregado 2026-09-01, ver Tercer hallazgo) El desarrollador aplica el nuevo script de
   normalización de fecha centinela contra `CUBO_INHUMADOS_SEV_SEP` en Flores, y se actualiza
   `consultarCuboPanel()` para enviar `'0001-01-01'` en vez de omitir la clave. Rollback: revertir
   ambos cambios juntos (vuelven a dejar el procedure sin normalización y el JS con `delete`).

## Post-implementation finding (2026-09-01)

Después de aplicar el script y los parámetros nuevos en `PARAMETROS_PANELES` (ver
`db-scripts/cubos_paneles/pendientes/agregar-parametros-fecha-servicio-cubo-extintos.sql`, no
anticipado originalmente por este `design.md` -- el desarrollador lo agregó para exponer
`FECHA_DESDE_SERVICIO`/`FECHA_HASTA_SERVICIO` en la UI genérica del panel), la prueba real contra
Flores dio: `The string 'Invalid date' was not recognized as a valid DateTime` para
`FECHA_DESDE`/`FECHA_HASTA` al dejarlos vacíos.

**Causa raíz identificada: no es el procedure.** Es un bug preexistente en
`JK3-ADA/Forms/100841153-cubos_paneles/eventos/100841153-FORM_SCRIPTS.js`, función
`consultarCuboPanel()`, rama `TIPO_DATO == "Fecha"/"FecLetra"`: el valor del input se reformateaba
con `moment(fecha, "DD/MM/YYYY").format("YYYY-MM-DD")` **antes** de chequear si estaba vacío: sobre
un string vacío, `moment` produce un objeto de fecha inválido y `.format(...)` devuelve el literal
`"Invalid date"`, que pisa el `''` original y hace que el `if(fecha == '')` nunca detecte el campo
vacío -- termina mandando el string `"Invalid date"` al webservice en vez de `undefined`
(parámetro omitido). Es genérico: afecta a cualquier parámetro `Fecha`/`FecLetra` de cualquier panel
de este formulario, no solo a los dos nuevos de este ticket.

**Conclusión: no hace falta ningún cambio en `CUBO_INHUMADOS_SEV_SEP`.** La lógica OR con
`BETWEEN` contra `NULL` (que no matchea sin lanzar error) ya implementada en el procedure es
exactamente el fallback simétrico pedido -- si un par de fechas no viene informado, el otro par
decide solo. El único fix necesario era que el JS realmente mande `NULL`/omitido en vez del string
basura. Se corrigió moviendo el chequeo de vacío antes del `moment(...)`, se compiló y previsualizó
el formulario (`compilar_y_previsualizar` → `exitoso: true`). No se tocó el script SQL ya aplicado.

### Segundo hallazgo (2026-09-01, mismo día): probando en el entorno de testing de Flores

Con el fix anterior aplicado, un nuevo intento (botón "Exportar a Excel", dejando vacíos
`FECHA_DESDE`/`FECHA_HASTA`) dio `String '' was not recognized as a valid DateTime` -- ya no
`"Invalid date"`, sino un string vacío. Causa: `WebserviceJKMT.PanelServicio` (`api/cWebserviceJKMT.js`)
manda los parámetros con `mime: 'application/x-www-form-urlencoded'`, es decir, `$.ajax` los
serializa con `jQuery.param()`, no con `JSON.stringify`. `jQuery.param` recorre el objeto con
`for...in` -- una propiedad asignada a `undefined` sigue siendo una propiedad propia del objeto, así
que igual se incluye en el cuerpo del POST, serializada como cadena vacía (`jQuery.param` trata
`undefined`/`null` como `""`, no como ausente). El fix anterior (asignar `undefined`) evitaba el
string `"Invalid date"` pero el parámetro seguía viajando como `FECHA_DESDE=` (vacío), y el backend
de Flores igual falla al intentar convertir `''` a `DateTime`.

**Fix real: `delete parametros[NOMBRE]` en vez de asignar `undefined`** en la rama
`Fecha`/`FecLetra` de `consultarCuboPanel()` -- así la clave nunca existe en el objeto y
`jQuery.param()` nunca la serializa, dejando que el parámetro llegue realmente ausente/`NULL` al
procedure. Recompilado y previsualizado (`exitoso: true`). Las demás ramas (`Memo`, `Caracter`,
`Entero`, `Numérico`, `Menu`, `Hora`) tienen el mismo patrón de asignar `undefined` en vez de
`delete`, pero quedan fuera de este change -- no fallan igual porque esos tipos no intentan un
parseo de `DateTime` sobre `''` en el backend; no se tocaron para no ampliar el alcance sin pedido
explícito.

### Tercer hallazgo / corrección de enfoque (2026-09-01)

El desarrollador pidió reemplazar el fix del "Segundo hallazgo" por un enfoque distinto: en vez de
omitir la clave (`delete parametros[NOMBRE]`) cuando un campo `Fecha`/`FecLetra` está vacío, el JS
debe enviar el valor centinela `'0001-01-01'` para cualquiera de los cuatro parámetros de fecha
relevantes (`FECHA_DESDE`, `FECHA_HASTA`, `FECHA_DESDE_SERVICIO`, `FECHA_HASTA_SERVICIO`) que quede
sin especificar. A cambio, `CUBO_INHUMADOS_SEV_SEP` debe normalizar ese valor centinela a `NULL`
antes de evaluar el `WHERE` OR/NULL-tolerant ya implementado (ver spec, Requirement "Normalización
de fecha centinela").

Esto **supersede** el fix de "Segundo hallazgo": la clave ya no viaja ausente, sino con el valor
`'0001-01-01'` explícito; el procedure es quien decide tratarlo como ausente, no `jQuery.param()`.

Impacto en dos capas, ambas pendientes de implementación:
- JS del formulario `100841153-cubos_paneles` (`consultarCuboPanel()`): cambiar la rama
  `Fecha`/`FecLetra` para asignar `parametros[controles[i].NOMBRE] = '0001-01-01'` en vez de
  `delete parametros[controles[i].NOMBRE]`.
- SQL de `CUBO_INHUMADOS_SEV_SEP`: agregar, al inicio del cuerpo del procedure, una normalización
  que convierta cualquiera de los cuatro parámetros de fecha recibido en `'0001-01-01'` a `NULL`
  (por ejemplo, reasignando la variable de parámetro si `= '0001-01-01'` antes del `WHERE`
  existente), sin tocar la lógica OR/NULL-tolerant ya validada. Nuevo script en
  `db-scripts/cubos_paneles/pendientes/`, mismo protocolo de confirmación y aplicación manual que
  los dos scripts anteriores de este change.
