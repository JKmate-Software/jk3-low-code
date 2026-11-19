# Migraciones pendientes en la base local

Cómo consultan `jkmate-explore`, `jkmate-propose` y `jkmate-apply` los scripts del repositorio central
de migraciones que todavía no se aplicaron en la base local, y cómo lo muestran. Spec:
`flujo-agente/migraciones-pendientes-base-local`. Contrato de la herramienta:
`ClienteFlutterMigraciones/docs/comandos-ejecucion.md` ("Modo consola: consultar los scripts
pendientes"), desde la versión 1.3.0.

## Reglas

- **Una sola vía**: el modo consola `--pendientes` de ClienteFlutterMigraciones. Nunca se llama a
  `SPDB_ARMAR_SCRIPTS_APLICADOS`, `SPDB_LISTAR_SCRIPTS_PENDIENTES` ni al webservice del Repositorio por
  otra vía (`firebird-desarrollo`, HTTP, SQL).
- **Solo consulta**: ningún skill aplica un script del repositorio. Si el desarrollador pide aplicarlos,
  respondé que se aplican desde la GUI de ClienteFlutterMigraciones ("Aplicar a esta base"), a su
  criterio; no ejecutes DDL ni otro modo de la herramienta.
- **Nunca bloquea**: si la herramienta no está disponible, una línea con el motivo y el skill sigue.
- **Sin caché**: cada momento previsto por el skill consulta de nuevo (la base pudo cambiar en el
  medio). Solo se reutilizan los filtros, no el resultado, al repetir con filtros corregidos.

## 1. Filtros

Opcionales y combinados por **unión**: entra un objeto pendiente si es una de las tablas (`--tabla`) o
SPs (`--sp`) indicados, o si su script está vinculado a alguno de los procesos (`--cod-proceso`); en
ese caso entran todos los objetos del script. Sin filtros, entra todo.

- **`jkmate-explore`**: sin filtros, salvo que el desarrollador indique formulario (→ proceso, según
  `_shared/procesos-del-change.md`, "Código de cada formulario"), tablas o SPs.
- **`jkmate-propose` / `jkmate-apply`**, derivados del change:
  - **Procesos**: `_shared/procesos-del-change.md` (specs del change y carpetas
    `db-scripts/<Formulario>/` de sus scripts en `pendientes/`). Los sin resolver se avisan y quedan
    afuera.
  - **Tablas y SPs**: los `.sql` del change en `db-scripts/*/pendientes/` (los que referencia
    `tasks.md`; en `jkmate-apply`, solo los del grupo a confirmar), partidos con
    ```
    powershell -NoProfile -ExecutionPolicy Bypass -File .claude\skills\jkmate-archive\scripts\objetos-del-change.ps1 -Archivos <ruta1>,<ruta2>
    ```
    De `objetos`: `tipo_objeto` `TABLE` → `--tabla`, `PROCEDURE` → `--sp`, sin repetir. Otros tipos
    (vista, trigger, índice...) no tienen filtro: quedan cubiertos por proceso. Si hay `errores`,
    mencionalos (sus objetos no entran en el filtro). Las menciones sueltas de objetos en `tasks.md`
    no se usan.
  - Sin nada derivable: consulta sin filtros.
- **Mostrar y corregir**: el aviso siempre dice los filtros usados (procesos con su formulario, tablas
  y SPs) o "sin filtros". Si el desarrollador pide sacar o agregar un proceso, tabla o SP, repetí la
  consulta con los filtros corregidos y mostrá el resultado nuevo.

## 2. Invocación

1. Leé `CF_MIGRACIONES_EXE` y `CF_MIGRACIONES_CONEXION` del `.env` del repo (las mismas que
   `--subir`).
2. El exe es una app de ventana (`/SUBSYSTEM:WINDOWS`): sin redirección no escribe ni se espera. Usá
   `Start-Process` con stdout/stderr al scratchpad:
   ```powershell
   $p = Start-Process -FilePath "<CF_MIGRACIONES_EXE>" -Wait -NoNewWindow -PassThru `
     -RedirectStandardOutput "<scratchpad>\cfm-pendientes.json" -RedirectStandardError "<scratchpad>\cfm-pendientes.err" `
     -ArgumentList '--pendientes', '"--conexion=<CF_MIGRACIONES_CONEXION>"'   # + filtros
   $p.ExitCode
   ```
   Filtros, solo los que haya, como listas separadas por coma: `'--cod-proceso=<c1>,<c2>'`,
   `'--tabla=<T1>,<T2>'`, `'--sp=<P1>,<P2>'`. Sin filtros, sin esos argumentos.
3. El JSON (v1, una línea) es el stdout completo. Válido solo si trae `"modo": "pendientes"`; stderr
   solo sirve para mostrar el motivo de un error.

## 3. Según el resultado

| Código | Qué hacer |
|---|---|
| `0` (`ok`) | Hay coincidentes: aviso (sección 4). |
| `2` (`sin_pendientes`) | Ningún coincidente. Con `resumen.scriptsTotal = 0` la base está al día: no menciones las migraciones. Con `scriptsTotal > 0` hay pendientes ajenos a los filtros: solo lo que pida el skill (en `jkmate-apply`, una línea con el total; en los demás, nada). |
| `5` con `error.codigo: repositorio_sin_procesos` | Solo si se pasó `--cod-proceso`: repetí **una vez** sin `--cod-proceso`, con las tablas y SPs que hubiera (sin ninguno, trae todo), y avisá en una línea que los procesos no se filtraron porque el Repositorio no los informa. |
| `5` (otra precondición) | Herramienta no disponible: una línea con `error.mensaje` y qué falta (`sin_sesion` / `modo_compartida`: iniciar sesión en ClienteFlutterMigraciones en modo Individual; `conexion_inexistente` / `conexion_ambigua`: revisar `CF_MIGRACIONES_CONEXION`; `repositorio_no_configurado`, `esquema_no_instalado`: configurarlo en la app). |
| `1` | Transporte o error inesperado: una línea con `error.codigo`, `error.etapa` y `error.mensaje`. No reintentes. |
| `4` | Uso inválido (bug del skill): una línea con `error.mensaje`. |

**Herramienta no disponible** (una línea y seguir, sin reintentar):

- Falta `CF_MIGRACIONES_EXE` o `CF_MIGRACIONES_CONEXION` en el `.env`: "No pude consultar las
  migraciones pendientes: falta `<variable>` en `.env`."
- El ejecutable no existe: "No pude consultar las migraciones pendientes: no existe `<ruta>`."
- stdout sin JSON con `"modo": "pendientes"` (versión anterior a 1.3.0, que abre la GUI e ignora el
  argumento, o una salida inesperada): "No pude consultar las migraciones pendientes: hace falta
  ClienteFlutterMigraciones 1.3.0 o superior con `--pendientes`."
- Los códigos `1` y `5` de la tabla.

## 4. Formato del aviso

1. Encabezado: conexión (`conexion`), filtros usados (o "sin filtros") y
   "`resumen.scriptsCoincidentes` de `resumen.scriptsTotal` scripts pendientes".
2. Una tabla por script, en el orden de `scripts` (por `codScript`): `codScript`, `fecha` (solo
   fecha), autor (`alias`), `descripcion`, objetos coincidentes (`tipoObjeto` `nombreObjeto` y, con
   filtros, su `motivo`: `tabla`/`sp`/`proceso`) y "de `cantObjetos`" si el script toca más objetos que
   los mostrados. Distinguí los que coinciden por objeto (`tabla`/`sp`) de los que entran solo por
   proceso.
3. Marcas: `esHueco` → "salteado" (un script anterior al último aplicado que quedó sin aplicar);
   `esObsoleto` → "obsoleto: aplicarlo revertiría un cambio posterior" (no se recomienda aplicar ese
   objeto); `tieneCambiosPosteriores` → "tiene cambios posteriores: revisalo en la GUI".
4. Sin filtros y con más de 10 scripts: los 10 primeros y "y <n> más".
5. `advertencias`, si hay (p. ej. `procesos_no_informados`), en una línea cada una.
6. Cierre: se aplican desde la GUI de ClienteFlutterMigraciones ("Aplicar a esta base").
