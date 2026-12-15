**Tarea JKmate:** #6678 -- Modificar reporte cuentasPorCobrarDetallado - filtrar por categoría seleccionada en la grilla

## Why

El formulario `/abm/cuentasPorCobrarDetallado` permite seleccionar varias categorías en
`GRILLA_CATEGORIAS`, pero esa selección nunca llega al reporte: hoy siempre muestra todas las
categorías, sin importar cuántas o cuáles se marquen. El usuario necesita poder acotar el listado de
deuda a las categorías que eligió.

## What Changes

- `emitirReporte()` (evento `FORM_SCRIPTS` del formulario) arma un segundo filtro de categorías
  (`genfiltro` + `InsertTablaTempFiltro`), independiente del que ya usa `GENERAR_CUOTAS_PER_GRAL`, y lo
  envía al reporte como parámetro.
- `PROC_LIST_PADRON_COBRANZA` y `PROC_PADRON_COB_RESUMEN` aceptan un nuevo parámetro nullable
  `FILTRO_CAT_CUOTAS INTEGER` y filtran por las categorías cargadas en `TABLA_TEMPORAL_FILTRO` bajo ese
  código cuando no es nulo. Sin categorías seleccionadas, el comportamiento no cambia (muestra todo).
- El webservice del reporte `cuentasPorCobrarDetallado` declara el nuevo parámetro en sus dos métodos
  (`PROC_LIST_PADRON_COBRANZA`, `PROC_PADRON_COB_RESUMEN`).
- No hay cambios de UI: `GRILLA_CATEGORIAS` ya soporta selección múltiple (`MULTISELECCION: 1`) desde
  antes de este change.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `listado_deuda_por_zona_detallado/listado-deuda-zona`: la emisión del reporte ahora filtra por las
  categorías de cuota periódica seleccionadas en `GRILLA_CATEGORIAS` (antes siempre las ignoraba).

## Impact

- **Formulario**: `JK3-ADA/Forms/1125813952-cuentasPorCobrarDetallado/` --
  `eventos/1125813952-FORM_SCRIPTS.js` (función `generarCuotasPendientesYEmitirReporte`).
- **Tools MCP**: agregar parámetro `FILTRO_CAT_CUOTAS` a los métodos de webservice del reporte
  `cuentasPorCobrarDetallado` (`PROC_LIST_PADRON_COBRANZA`, `PROC_PADRON_COB_RESUMEN`) -- vía
  `agregar_parametro_webservice` o la tool de reporte equivalente, no alcanza con el SQL.
- **Base de datos**: `CREATE OR ALTER` de `PROC_LIST_PADRON_COBRANZA` y `PROC_PADRON_COB_RESUMEN`
  (agregan un parámetro de entrada nullable al final de la firma, sin tocar los existentes ni las
  columnas de salida). Sin cambios de tabla. SQL completo en
  `db-scripts/cuentasPorCobrarDetallado/pendientes/`, con rollback del DDL actual antes de alterar.
- **Riesgo ALTO**: ambos procedures son usados también por el reporte `padronCompletoAfiliados`
  (confirmado con `JKMT_DONDE_SE_USA`), que no pasa `FILTRO_CAT_CUOTAS` -- queda `NULL` y su
  comportamiento no cambia. No se toca `GENERAR_CUOTAS_PER_GRAL` (uso exclusivo de este formulario,
  pero se decidió no tocarlo de todos modos: se genera un código de filtro propio para el reporte en
  vez de reusar el de `GENERAR_CUOTAS_PER_GRAL`, que se borra a sí mismo al terminar).
- **Dependencias**: no se agregan webservices/browsers/reportes nuevos a
  `dependencias/dependencias.json` (los dos procedures ya están declarados).
