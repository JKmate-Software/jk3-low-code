**Tarea JKmate:** #6914 -- Listado de Retenciones: mostrar nombre del proveedor y corregir anchos del reporte
**Ticket JKmate:** #75437 -- listado de retenciones

## Why

El listado impreso de retenciones emitidas (botón Imprimir de `abm/config_listado_retenciones`) solo muestra
el código interno del proveedor, así que el usuario no puede identificar a quién se le retuvo sin buscarlo en
otra pantalla (ticket #75437, Empresa Flores S.A.). Además, los importes de millones salen cortados, el título
también, y las etiquetas de los totales por proveedor y por régimen están invertidas.

## What Changes

- El reporte `reporteConfigListadoRetenciones` (COD_REPORTE_WEB 1117490) muestra, en la cabecera del grupo
  de cada proveedor, "Proveedor: <código> - <razón social>" y su CUIT.
- Las columnas "Proveedor" y "Cuit" salen del detalle; su ancho se redistribuye entre Fecha, Comprobante,
  Comprobante Pago, Total P., Base e Impuesto Retenido.
- Total P., Base, Impuesto Retenido y sus totales (proveedor, régimen, general) muestran completos importes de
  hasta 14 caracteres (p. ej. `345.396.005,69`).
- El título del reporte (`{INFO_REPORTE.DESCRIPCION}`) se muestra completo.
- El pie del grupo de régimen dice "Total Regimen:" y el del grupo de proveedor "Total Proveedor:" (hoy están
  invertidos).
- Sin cambios en `PROC_LIST_RETENCIONES`, en `wsListRetenciones` ni en el archivo de exportación.

## Capabilities

### New Capabilities
- `config_listado_retenciones/listado-retenciones-impreso`: contenido y legibilidad del listado impreso de
  retenciones (identificación del proveedor, importes completos, totales por proveedor y por régimen).

### Modified Capabilities
_(ninguna)_

## Impact

- **Código / formulario afectado**: reporte web `reporteConfigListadoRetenciones` (1117490), JSON Stimulsoft.
  No está montado en `JK3-ADA/Reportes/`: hay que tomarlo en inspección. El formulario
  `abm/config_listado_retenciones` (111741409) no se modifica.
- **Tools MCP**: `obtener_json_reporte` / `modificar_json_reporte` (o edición del reporte montado),
  `capturar_vista_previa_reporte` / `abrir_vista_previa_reporte` para verificar.
- **BD**: sin cambios de esquema ni scripts en `db-scripts/`.
- **Dependencias**: ninguna nueva. `RAZON_SOCIAL` ya viene en `wsListRetenciones` y está declarada en el
  diccionario del reporte.
- **Consumidores** (`JKMT_DONDE_SE_USA` en DESARROLLO):
  - `abm/config_listado_retenciones` → `btnImprimir` (`BTNIMPRIMIR_CLICK`, riesgo BAJO): imprime este reporte.
    Cambia solo el diseño; los parámetros y webservices siguen iguales.
  - `abm/config_listado_retenciones` → `btnExportar` (`BTNEXPORTAR_CLICK`, sin riesgo): usa
    `wsListRetenciones`, que no cambia.
- **Clientes**: reporte estándar. El cambio llega a todos los clientes que lo usen al instalar la versión.
