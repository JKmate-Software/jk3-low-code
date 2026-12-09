**Tarea JKmate:** #7161 -- Corregir carga de factura proveedor desde circuito con condición de compra vacía (abm/ordenescompra)
**Ticket JKmate:** #75646 -- Error en el formulario Factura proveedor desde el circuito de compras

## Why

En Plenitud, al llegar a "Factura de proveedores" desde el circuito de compras, el formulario corta la
carga con "The input string '' was not in a correct format" y no trae los datos de la orden de compra
(ej. factura 103397). La pre-factura llega con `COD_CONDICION_COMPRA` en NULL y
`cargarComprobanteProveedor()` igual llama a `getCondCompraXCod` con `""`, porque sus guardas usan
`||` en lugar de `&&` y dan siempre verdadero.

## What Changes

- En `cargarComprobanteProveedor()` (evento SCRIPTS del formulario `abm/ordenescompra`), corregir las
  5 guardas `x !== "" || x !== null` → `x !== "" && x !== null` para `COD_TIPO_COMPROBANTE`,
  `NRO_COMPROBANTE`, `COD_CONDICION_COMPRA`, `COD_SUCURSAL` y `COD_CENTRO_COSTO`.
- Con la condición de compra vacía en la pre-factura, el select `condicionCompra` queda vacío y el
  usuario la elige; la validación existente al grabar ("Debe seleccionar una condición de compra")
  la sigue exigiendo. Lo mismo para sucursal y centro de costo (quedan vacíos en vez de un ítem
  vacío) y tipo de comprobante (pasa a la rama `else` que ya aplica los filtros del select).
- Entregable para Plenitud: paquete de despliegue manual en `docs/despliegues/plenitud/`
  (verificación previa + script + README) que cambia solo esas 5 líneas sobre la versión del SCRIPTS
  que hoy tiene el cliente (igual a DESARROLLO 2026-12-02 12:29, `COD_PROCESO_SISTEMA_EVENTO`
  173487), sin los cambios posteriores de APELAEZ. Lo corre el desarrollador; el agente no escribe
  en bases de Plenitud.

Fuera de alcance (se informan al cliente, no se resuelven acá):
- Tomar la condición de compra del proveedor cuando la pre-factura no la trae (regla de negocio a
  confirmar con el cliente).
- Línea con precio 0 en la factura 103400.
- Órdenes de compra del circuito generadas sin condición de compra (`PROC_GEN_ORDEN_COMPRAS_MAS2`).

## Capabilities

### New Capabilities
- `ordenescompra/factura-proveedor-desde-circuito`: carga de la factura de proveedor a partir de la
  pre-factura del circuito de compras con datos opcionales vacíos.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js`,
  función `cargarComprobanteProveedor()`. Alcanza a todos los modos que la invocan: hoy solo
  `FACTURACIONPROVEEDORES` con `COD_COMP_PROV_FACTURACION` (alias `abm/facturaproveedor`,
  111161068). El formulario es compartido por varios clientes; para quien hoy trae los datos
  completos el comportamiento no cambia.
- **Tools MCP:** ninguna de estructura. Edición del `.js` existente + `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema. Sin scripts en `db-scripts/`.
- **Dependencias:** ninguna nueva (`getCondCompraXCod`, `getSemiCompProveedor` ya linkeados).
- **Coordinación:** el formulario en DESARROLLO incluye cambios recientes de APELAEZ (completado de
  ceros del número de comprobante, nota de crédito Santa Rosa); no se tocan ni se llevan a Plenitud
  con este change.
