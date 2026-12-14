## Why

Hoy importar una cartola en un período que ya tiene una **borra la anterior y la reemplaza**. Si el usuario
sube el extracto del 1 al día 10 y mañana sube el mismo archivo con los movimientos hasta el día 11, se vuelve
a cargar todo; y si el período ya tiene movimientos conciliados, la importación se bloquea ("desconcílielos
antes de reimportar"), con lo que no se puede ir completando la cartola a medida que el banco la actualiza.

## What Changes

- Si el período **ya tiene cartola**, `PROC_IMPORT_CARTOLA` ya no borra nada: agrega solo las líneas que todavía
  no están y cuenta las que ya estaban (`LINEAS_YA_IMPORTADAS`). Una línea "ya está" cuando el período tiene una
  con la misma fecha, DEBE, HABER, concepto y código de movimiento del banco; si el archivo trae varias iguales
  (dos pagos idénticos el mismo día) se compara por **cantidad**, así no se pierde ninguna.
- Ya no se bloquea por movimientos conciliados: las líneas conciliadas no se tocan. El período **cerrado** sigue
  bloqueando.
- Período sin cartola: igual que hoy.
- La vista previa (`PROC_LIST_VISTA_PREVIA_CARTOLA`) muestra y suma solo las líneas nuevas y avisa cuántas ya
  estaban y cuántas filas del período, dentro del rango de fechas del archivo, el archivo ya no trae (solo aviso:
  no se borran ni se modifican; si el banco corrigió un importe, la línea corregida entra como nueva).
- Pantalla `abm/ImportarCartola`: el resumen y el mensaje final muestran "N nuevas, M ya importadas" y el aviso
  de las ausentes. Solo JS del formulario (eventos existentes), sin controles nuevos.

## Capabilities

### New Capabilities
- Ninguna.

### Modified Capabilities
- `ImportarCartola/importacion-cartola-con-formato`: la importación con cartola previa agrega solo lo nuevo y la
  conciliación previa del período ya no la bloquea.

## Impact

- **Base de datos (DESARROLLO)**: `PROC_IMPORT_CARTOLA` (agrega la salida `LINEAS_YA_IMPORTADAS` al final) y
  `PROC_LIST_VISTA_PREVIA_CARTOLA` (agrega `LINEAS_YA_IMPORTADAS` y `EXISTENTES_AUSENTES` al final). Scripts en
  `db-scripts/ImportarCartola/pendientes/10-...` y `11-...` (ISO-8859-1), con respaldo del DDL vigente en
  `rollback/` (tasks 1.1 y 1.3). Sin tablas ni columnas nuevas.
- **Consumidores** (riesgo **MEDIO**: misma firma de entrada, salidas nuevas al final): el formulario
  `abm/ImportarCartola` (1111210215) vía los webservices de ambos SP; hay que actualizar su JS
  (`FORM_SCRIPTS`) para mostrar los conteos. Los SP no tienen otros consumidores conocidos.
- **Comportamiento**: ya no se puede **reemplazar** una cartola mal cargada importando de nuevo (antes sí, si
  no había conciliados). Una línea que el banco corrigió queda duplicada (la vieja y la nueva). Fuera de
  alcance: una acción explícita para borrar la cartola del período.
- **Despliegue**: script único para las demás bases en `docs/despliegues/ImportarCartola-solo-nuevos.sql`; pasos
  de `docs/despliegues/futuro64-test/ImportarCartola.sql`.
- **Documentación**: tutorial (§4.1) y hallazgo F-17/F-24 en `auditoria-conciliacion-bancaria.md`.
- **Testing**: `abm/ImportarCartola` ya figura en `playwright/formularios.json` (smoke genérico).
