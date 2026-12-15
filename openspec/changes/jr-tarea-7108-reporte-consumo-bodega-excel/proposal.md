**Tarea JKmate:** #7108 -- Crear formulario de descarga a Excel del reporte de consumo de bodega (PROC_LIST_STOCK_CONSUMOS)

# Proposal

## Why

Santa Rosa (PRJ_SANTA_ROSA) necesita bajar a Excel el reporte de consumo de bodega: por artículo, el stock al cierre
del año, los ingresos y consumos de cada mes, el consumo promedio, el inventario en meses y el valor del stock. El
cálculo ya existe en `PROC_LIST_STOCK_CONSUMOS`, pero no hay ninguna pantalla que lo ejecute ni webservice que lo
exponga.

## What Changes

- Formulario nuevo `abm/reporte_consumo_bodega` ("Reporte de Consumo de Bodega"), no ABM, con tres filtros:
  - `txtAnio`: año, obligatorio, por defecto el año en curso.
  - `selDeposito`: depósito, opcional. Vacío = todas las bodegas.
  - `selAgrupacion`: agrupación, opcional. Vacío = todas las agrupaciones.
- Botón `btnDescargarExcel`, que ejecuta `PROC_LIST_STOCK_CONSUMOS` con los filtros y descarga un `.xlsx` con las 39
  columnas de datos (sin `RESULTADO`/`MENSAJE_ERROR`), con encabezados legibles y los números como números.
- Webservice nuevo `PROC_LIST_STOCK_CONSUMOS` (`crear_webservice_desde_procedure`), linkeado al formulario.
- Se descartó dar de alta un panel en `abm/exportador_excel`: el desarrollador eligió formulario propio, con combos
  de depósito y agrupación. El exportador solo admite parámetros tipeados.

## Capabilities

### New Capabilities
- `reporte_consumo_bodega/consumo-bodega-excel`: descarga a Excel del consumo anual de bodega por artículo, filtrado
  por año (obligatorio), depósito y agrupación (opcionales), con los avisos de error y de resultado vacío.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario**: nuevo, `JK3-ADA/Forms/<codProceso>-reporte_consumo_bodega/` (el código de proceso lo asigna la
  creación). Se crea con `jkmate-form-catalogo` (`crear_formulario`), con ok del desarrollador.
- **Tools MCP de estructura**: `crear_control` (filtros y botón), `crear_evento_formulario` (`SCRIPT`, `onLoad`),
  `crear_evento_control` (`click` del botón), `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. `PROC_LIST_STOCK_CONSUMOS` se usa como está (no se modifica). Los combos usan
  `PROC_GET_DEPOSITOS` y `PROC_GET_AGRUPACIONES`, que ya existen. Sin scripts en `db-scripts/`.
- **Dependencias a declarar** en `dependencias/dependencias.json`: webservice `PROC_LIST_STOCK_CONSUMOS` (nuevo).
- **Ningún objeto existente se modifica**: no aplica `JKMT_DONDE_SE_USA`.
- **Base del cliente**: `PROC_LIST_STOCK_CONSUMOS` tiene que existir también en la base de Santa Rosa antes de
  publicar el formulario ahí (hoy está verificado solo en DESARROLLO).
