## Why

En `abm/crm_cotizaciones`, las cotizaciones de producto sin precontrato (`COTIZACIONES_MOV` sin
`COD_CONTRATO`, `TIPO_COTIZACION` = 'producto') se pintan como tarjetas de servicios sociales: el JS
solo reconoce 'pre contrato' y manda todo lo demás a la plantilla SS. Su botón "Cerrar Venta" lleva a
`abm/crm_cotizacion_adicionales?cod_configuracion=null` en vez de crear el precontrato y abrir la
carga del titular. Confirmado en SANTAROSA64_IA con el usuario VENTASCRM (vendedor 628, cotizaciones
77, 78 y 80). Pedido interno del desarrollador, sin ticket.

## What Changes

- La tarjeta de servicios sociales se usa solo para `TIPO_COTIZACION` = 'ss'. 'producto' y
  'pre contrato' usan la tarjeta de pre contrato y su botón llama a `cerrarVenta()`, que ya crea el
  precontrato (`ws_crm_crear_precontrato_2`), lo vincula a la cotización
  (`PROC_SET_CODPRECONT_COTIZ`) y abre `abm/crm_carga_titular`.
- El precontrato nuevo se crea con el **vendedor dueño de la cotización**, no con el vendedor por
  defecto del usuario logueado. Si el dato no llega (base con el SP sin actualizar), se usa el del
  usuario, como hoy.
- `PROC_GET_COTIZACIONES_VEND_CRM` agrega la salida `COD_VENDEDOR_COTIZACION` (vendedor de cada
  fila: el seleccionado o el vendedor de su equipo dueño de la cotización).
- Las tarjetas dejan de mostrar los textos "null" y "undefined" cuando faltan el número de cotización,
  el número de pre contrato, el cliente o el teléfono: se muestra vacío.

**Fuera de alcance:** el resto de `cerrarVenta()` (llamadas sincrónicas, `alert()` en el error de
`PROC_SET_CODPRECONT_COTIZ`); `PROC_GET_COTIZACIONES_TOOL_MOV` (en DESARROLLO tiene comentados los
bloques de `COTIZACIONES_MOV` y `PRE_CONTRATOS`); los precontratos repetidos sin cotización que se
vieron en SANTAROSA64_IA (391085, 391087, 391088), a revisar con el cliente; alinear las versiones del
SP y del JS de cada base de cliente.

## Capabilities

### New Capabilities
- `crm_cotizaciones/cierre-venta-cotizacion`: qué tarjeta y qué acción de cierre corresponde a cada
  tipo de cotización del listado, con qué vendedor se crea el precontrato y cómo se muestran los datos
  faltantes.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado:** `abm/crm_cotizaciones` (`COD_PROCESO_SISTEMA` 111741610), evento de script
  del formulario (`COD_TIPO_EVENTO` 1030, `eventos/111741610-FORM_SCRIPTS.js`): `cargarCotizaciones()`
  (condición de plantilla y reemplazos de texto) y `cerrarVenta()` (vendedor del precontrato).
- **Tools MCP:** ninguna estructural. Se edita el `.js` montado del evento existente y se compila con
  `compilar_y_previsualizar`.
- **Base de datos:** `CREATE OR ALTER` de `PROC_GET_COTIZACIONES_VEND_CRM` con la salida nueva
  `COD_VENDEDOR_COTIZACION` (script en `db-scripts/crm_cotizaciones/pendientes/`, con respaldo en
  `rollback/`). Sin cambios de tablas. El webservice `PROC_GET_COTIZACIONES_VEND_CRM` (111741641) hace
  `SELECT *`, así que expone la columna sin tocarlo.
- **Consumidores de `PROC_GET_COTIZACIONES_VEND_CRM`** (`JKMT_DONDE_SE_USA`):
  - `abm/crm_cotizaciones`, `FORM_SCRIPTS` (riesgo BAJO): se agrega un campo de resultado al final;
    este change es el que lo usa.
- **Dependencias:** ninguna nueva en `dependencias.json` (`ws_crm_crear_precontrato_2` y
  `PROC_SET_CODPRECONT_COTIZ` ya los usa el formulario).
- **Convivencia:** parte del `FORM_SCRIPTS.js` vigente, que ya trae los changes abiertos
  `dm-crm-cotizaciones-spinner-carga` y `dm-crm-cotizaciones-vendedor-tarjeta`. Este change no toca
  lo de ellos. El requisito "El contenido del listado no cambia" del change del spinner se refiere a
  su propio cambio de forma de carga.
- **Coordinación:** `cargarCotizaciones()` tiene el comentario "NO MODIFICAR SIN CONSULTAR A JONNATHAN
  GUTIERREZ / FUNCION DE LISTAR DEBE SOPORTAR COTIZACION DE PRECONTRATOS Y DE SERVICIOS SOCIALES".
  Este cambio sí toca qué plantilla recibe cada fila: avisarle.
