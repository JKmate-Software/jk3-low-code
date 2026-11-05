**Ticket JKmate:** #74428 -- Ajuste módulo de compras

# Proposal

## Why

En `reasignar_articulos` el proveedor se asigna de a un artículo: la grilla `GRIDFORMS` no admite
multiselección y el botón **Asignar Proveedor** (`CONTROL_FORM_100381503`) trabaja solo sobre una
fila. El cliente (ticket #74428) necesita seleccionar varios artículos y asignarles el proveedor en
una sola acción, para después generar las órdenes de compra. La generación ya arma una OC por
proveedor (`PROC_GENE_ORDENES_SERV_SEP_JK3`), pero **Guardar Cambios** (`CONTROL_FORM_100381505`)
informa solo el primer número generado y graba los convenios antes de validar tipo de comprobante y
talonario.

## What Changes

- `GRIDFORMS` pasa a multiselección (`MULTISELECCION` 0 → 1).
- **Asignar Proveedor** procesa todas las filas seleccionadas:
  - abre el browser `Get_Convenio_Articulo` una vez por fila, en secuencia, con el `COD_ARTICULO`
    de esa fila. El browser se autoselecciona si hay un único convenio y pide elegir si hay varios;
  - saltea las filas que ya tienen orden (`COD_COMPROBANTE_PROVEEDOR` no nulo) y saltea las filas
    en las que el usuario cancela el browser;
  - al terminar, muestra un resumen con las filas asignadas, las salteadas por tener orden y las
    canceladas;
  - el confirm "Desea añadir el mismo proveedor a los demás artículos?" queda solo para cuando se
    selecciona exactamente una fila. Se agrega un control para cuando `Get_Datos_ArticuloxConvenio`
    no devuelve datos: esa fila no se asigna y se informa.
- **Guardar Cambios**:
  - valida `ddlTipCom` y `ddlTal` antes de ejecutar `Actualizar_Convenio_Art_sep`;
  - informa todos los `NRO_COMPROBANTE` que devuelve `Insertar_Orden_Serv_Sep` (una OC por
    proveedor), no solo el primero.

## Capabilities

### New Capabilities
- `reasignar_articulos/asignacion-proveedor-articulos`: asignación de proveedor/convenio a uno o
  varios artículos de un servicio de sepelio y generación de las órdenes de compra por proveedor.

### Modified Capabilities
(ninguna — no hay spec previa del formulario)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/100385023-reasignar_articulos/`
  - `eventos/100385023-100381503-CONTROL_FORM_100381503_CLICK.js` (Asignar Proveedor)
  - `eventos/100385023-100381505-CONTROL_FORM_100381505_CLICK.js` (Guardar Cambios)
  - `eventos/100385023-FORM_SCRIPTS.js` (funciones auxiliares nuevas)
- **Tools MCP (estructura):** `modificar_control` sobre `GRIDFORMS` (`COD_PROCESO_SISTEMA_CONTROL`
  100381501) para `MULTISELECCION = 1`, y después `compilar_y_previsualizar`.
- **BD:** sin cambios de esquema. Se reutilizan sin modificarlos el browser
  `Get_Convenio_Articulo` y los webservices `Get_Datos_ArticuloxConvenio`,
  `Actualizar_Convenio_Art_sep` e `Insertar_Orden_Serv_Sep`. No se modifica ningún objeto
  compartido, así que no aplica el análisis `JKMT_DONDE_SE_USA`.
- **Dependencias:** ninguna nueva. El browser y los webservices citados ya se usan hoy y no están
  declarados en `dependencias/dependencias.json`; linkearlos queda a criterio del desarrollador, a
  pedido y con confirmación.
