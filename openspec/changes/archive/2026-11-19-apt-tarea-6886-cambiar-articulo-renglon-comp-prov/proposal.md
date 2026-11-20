**Tarea JKmate:** #6886 -- Cambiar artículo de un renglón en Modificar Comprobantes de Proveedores

# Proposal

## Why

En un comprobante de proveedor ya cargado, un artículo mal imputado solo se corrige anulando el comprobante y cargándolo de nuevo. La división de renglón (tarea 6854) ya resuelve un caso parecido (un renglón pasa a varios artículos por el mismo total) con todas sus validaciones. Cambiar el artículo es el mismo caso con un solo destino, así que se puede resolver reusando esa infraestructura.

## What Changes

- **Cambiar artículo de un renglón**: nueva acción sobre `GRIDARTICULOS` en `abm/modificarComprobantesProveedores`. Se elige un renglón y el artículo nuevo, se muestra el cálculo y se confirma.
  - El `TOTAL` del renglón no cambia, así que tampoco cambian los totales de cabecera, las cuotas ni el crédito del proveedor.
  - El neto, el IVA y el impuesto se recalculan con la alícuota de compra del artículo nuevo para el proveedor, con la misma fórmula que la división.
  - Se conserva la `CANTIDAD` del renglón y se recalcula el precio unitario (`IMPORTE`), redondeado a 3 decimales. El `TOTAL` del renglón no depende del precio unitario, así que el redondeo no lo altera.
  - Valen los mismos bloqueos que en la división: comprobante anulado o sin proveedor, renglón con dependencias, que pasó por el circuito de compras, con stock ingresado o con descuentos o recargos; período contable cerrado; misma cuenta de compra si el comprobante tiene asiento; artículo nuevo sin alícuota de compra. Además, el artículo nuevo tiene que ser distinto del original.
  - El renglón nuevo queda al final del detalle (`ORDEN` = máximo + 1) y el original se borra en la misma transacción.
- **División de renglón**: sin cambio de comportamiento. Su cálculo privado pasa a admitir un mínimo de destinos configurable (por defecto 2, como hoy).

## Capabilities

### New Capabilities
- `modificarComprobantesProveedores/cambio-articulo-renglon`: reemplazar el artículo de un renglón de un comprobante de proveedor por otro, manteniendo su total y su cantidad y recalculando los impuestos.

### Modified Capabilities
_Ninguna._ `division-renglon-articulo` mantiene sus requisitos (al menos 2 destinos incluido).

## Impact

- **Formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`
  - Controles nuevos: botón `BTNCAMBIARARTICULO` junto a `BTNDIVIDIRRENGLON` y modal `MODAL_CAMBIAR_ARTICULO` (artículo original, selector del artículo nuevo, grilla de previsualización, Confirmar).
  - Eventos nuevos: click de los botones del modal. Funciones nuevas en `eventos/1111210261-FORM_SCRIPTS.js`.
- **Tools MCP**: `crear_control`, `agregar_columna_grilla`, `crear_evento_control`, `crear_webservice_desde_procedure`, `linkear_webservice_formulario`, `compilar_y_previsualizar`.
- **BD** (scripts en `db-scripts/modificarComprobantesProveedores/pendientes/`):
  - Modifica `PRV_CALC_DIV_RENGLON_PROV`: agrega el parámetro de entrada `P_MIN_DESTINOS SMALLINT DEFAULT 2` al final. Los que lo llaman sin el parámetro conservan el comportamiento actual.
  - Nuevos: `PRV_CALC_CAMBIO_ART_PROV`, `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`.
  - Sin cambios de esquema: se reusa el staging `SEMI_DET_DIV_RENGLONES_PROV`.
- **Consumidores de objetos modificados**:
  - `PRV_CALC_DIV_RENGLON_PROV` (agrega un parámetro de entrada, riesgo ALTO por tabla). `JKMT_DONDE_SE_USA` no devuelve ningún consumidor: es un privado que no llama ningún webservice ni evento. Lo llaman `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV`, ambos de este formulario. Con el `DEFAULT 2` no necesitan cambiar, y se verifica que sigan compilando y calculando igual.
- **Dependencias nuevas** a declarar en `dependencias/dependencias.json`: webservices `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`. Se reusan `PROC_INS_SEMI_DIV_RENG_PROV` y `getPeriodosCerrados`, que ya están linkeados.
