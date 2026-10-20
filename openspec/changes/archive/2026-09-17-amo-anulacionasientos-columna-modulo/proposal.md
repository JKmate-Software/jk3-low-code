**Tarea JKmate:** #6037 -- Agregar columna Modulo de origen en la grilla de abm/anulacionasientos

## Why

Al revisar un lote de asientos antes de anularlos en `abm/anulacionasientos`, el operador no puede
distinguir a simple vista de qué módulo del sistema (ventas, compras, personal, fondos) salió cada
asiento, y hoy tiene que salir del formulario para verificarlo. El dato ya existe en la base
(`MOVIMIENTOS_FONDOS.MODULO` / `ASIENTOS_MODULOS.MODULO`), solo falta exponerlo en la grilla.

## What Changes

- Se agrega una columna `MODULO` a la grilla `gridasientos` (control `100081467`) del formulario
  `abm/anulacionasientos`, ubicada después de `Comprob.`.
- Se modifica el procedure `PROC_GET_ASIENTOS_X_ANULAR` para que devuelva el nuevo campo `MODULO`,
  resuelto por asiento desde `MOVIMIENTOS_FONDOS.MODULO` (si el asiento vino de un movimiento de
  fondos) o `ASIENTOS_MODULOS.MODULO` (si vino de un comprobante de módulo). Un asiento cargado a
  mano en contabilidad (sin registro en ninguna de las dos tablas) devuelve `MODULO` vacío.
- El webservice `asiento_x_anular` no se modifica (es `DATASET_SQL` con `SELECT *`, así que el
  campo nuevo del procedure viaja solo).
- No se traducen los códigos de módulo (`MOD_VENTAS`, `MOD_COMPRA`, etc.) a etiquetas legibles, ni
  se agrega filtro/búsqueda por módulo — solo se muestra la columna con el valor crudo.

## Capabilities

### New Capabilities
- `anulacionasientos/modulo-origen-asiento`: la grilla de anulación de asientos muestra el módulo
  de origen de cada asiento (fondos, comprobante de módulo, o vacío si es manual).

### Modified Capabilities
(ninguna — no existe spec previa archivada para `anulacionasientos`, así que este es el primer
capability de este formulario, no una modificación de requerimientos existentes)

## Impact

**Código/formulario afectado:**
- `JK3-ADA/Forms/1000810197-anulacionasientos/` (`abm/anulacionasientos`, codProceso `1000810197`):
  grilla `gridasientos` (control `100081467`). No requiere cambios de JS — el evento
  `BACTUALIZAR_CLICK` ya llena la grilla con `FuncionesGrillas.llenarGrilla`, que mapea por nombre
  de campo.

**Tools MCP para el cambio estructural:**
- `agregar_columna_grilla` sobre el control `100081467` para la nueva columna `MODULO`.
- `compilar_y_previsualizar` al final de la tanda de cambios de estructura.

**Cambios de BD:**
- `ALTER PROCEDURE PROC_GET_ASIENTOS_X_ANULAR` (agrega el parámetro de salida `MODULO
  VARCHAR(10)`, entre `TOTAL` y `RESULTADO`). Script a redactar en
  `db-scripts/anulacionasientos/pendientes/` (ver Decisiones en `design.md`), sujeto a
  confirmación explícita del desarrollador antes de ejecutarse.

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna — no se crea ni modifica ningún
webservice, browser o reporte nuevo; `asiento_x_anular` ya está linkeado y no cambia su firma.

**Consumidores del procedure modificado** (verificado con
`JKMT_DONDE_SE_USA('PROC_GET_ASIENTOS_X_ANULAR', NULL, NULL, NULL)`):
- `abm/anulacionasientos` (control `bactualizar`, evento `BACTUALIZAR_CLICK`), vía webservice
  `asiento_x_anular`. Es el único consumidor. Riesgo **BAJO**: el cambio solo agrega un campo de
  resultado nuevo (`MODULO`); no se quita, renombra ni cambia tipo de ningún parámetro o campo
  existente, y no hay otros formularios/browsers/reportes que usen este procedure.
