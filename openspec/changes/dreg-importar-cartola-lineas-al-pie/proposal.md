## Why

Importar un Excel con registros después del detalle (totales, notas) o con fechas que traen hora hace
fallar la vista previa y la importación con "arithmetic exception, numeric overflow, or string
truncation ... expected length 10, actual 21" en `PRV_LEER_LINEAS_CARTOLA`. El lector convierte la
celda de fecha con `PROC_FECHA_STR_TO_DATE`, cuyo parámetro admite 10 caracteres, aunque la celda no
sea una fecha de 10 caracteres. Hoy solo se ignoran las líneas con la celda de fecha **vacía**.

## What Changes

- El lector de cartola **valida la celda de fecha antes de convertirla**: una fecha válida tiene
  dígitos y el separador del formato, con hasta 10 caracteres; si trae hora ("02/11/2026 00:00:00") se
  toma solo la parte de la fecha.
- **Todo lo que viene después de la última línea con fecha válida se ignora** (totales, notas al pie)
  sin configurar nada en el formato: se descarta antes de procesar sus demás celdas, por lo que un
  texto en una celda de importe tampoco rompe. Se cuenta en `LINEAS_SIN_FECHA`, que la vista previa y
  el mensaje de importación ya informan.
- Una celda de fecha **no vacía e inválida entre líneas con fecha válida** deja de dar un error técnico:
  la lectura se corta con un mensaje claro con el número de línea y el valor, sin grabar nada.
- Una celda de fecha vacía en medio de los datos se sigue ignorando como hasta ahora.
- Un formato **sin columna de fecha** no cambia (no hay forma automática de reconocer el pie); queda
  documentado como límite.
- Sin campo nuevo en `abm/formatos_cartolas_bancos` ni cambios de tablas (decisión del desarrollador:
  solución solo automática; el campo "líneas finales a saltar" se evalúa si aparece un caso que no
  cubra).

## Capabilities

### New Capabilities
<!-- Ninguna. -->

### Modified Capabilities
- `ImportarCartola/importacion-cartola-con-formato`: modifica "Líneas sin fecha ignoradas" (el pie se
  reconoce por la última fecha válida, también con texto o importes en la línea) y agrega la lectura
  de fechas con hora y el error claro por fecha inválida en medio de los datos. Esa spec todavía no
  está en `openspec/specs/` porque `dreg-importar-cartola-excel` (que la crea) no está archivado:
  archivar este change **después** de ese.

## Impact

- **Base de datos (DESARROLLO)**: `PRV_LEER_LINEAS_CARTOLA` (modifica; misma firma), `PRV_VALIDAR_FECHA_LINEA`
  (nuevo, privado) y la excepción `EX_CARTOLA_FECHA_INVALIDA` (nueva). Scripts en
  `db-scripts/ImportarCartola/pendientes/` (ISO-8859-1), con respaldo del DDL vigente en `rollback/`.
- **Consumidores** (`JKMT_DONDE_SE_USA`): `PRV_LEER_LINEAS_CARTOLA` es privado y lo llaman
  `PROC_IMPORT_CARTOLA` y `PROC_LIST_VISTA_PREVIA_CARTOLA` (riesgo **MEDIO**: cambian qué líneas
  devuelven con pie o fechas con hora; la firma de salida no cambia); estos dos los usa el formulario
  `abm/ImportarCartola` (1111210215) por webservice. Sin cambios de formulario ni de eventos.
- **Despliegue en FUTURO testing**: el paso 01 de `docs/despliegues/futuro64-test/ImportarCartola.sql`
  pasa a incluir la excepción, el procedure nuevo y el lector actualizado.
- **Documentación**: `tutorial-conciliacion-bancaria.md` (§2.1, §2.10, §4.1) y hallazgo F-22 en
  `auditoria-conciliacion-bancaria.md`.
- **Testing**: `abm/ImportarCartola` ya figura en `playwright/formularios.json` (smoke genérico); no hay
  cambio de pantalla. La verificación de datos va por `PROC_LIST_VISTA_PREVIA_CARTOLA` con texto de
  prueba.
