**Tarea JKmate:** #6675 -- Recepción de mercaderías: cálculo automático de IVA y neto al cargar el TOTAL

# Proposal

## Why

En `abm/recepcion_mercaderia` (1002011643) el operador solo puede corregir el importe de una línea
editando "Precio Compra" (neto unitario). El proveedor factura por total con IVA, así que hoy hay
que despejar el neto a mano. FUTURO S.A. pide que la columna "Total" de la grilla `ORDENES_COMPRAS`
se pueda cargar directamente y que el sistema calcule el neto y el IVA, igual que en
`abm/generar_orden_compra` (1002011641).

## What Changes

- La columna "Total" (`SUBTOTAL`, `CONTROL_GRID_100202446_21`) de `ORDENES_COMPRAS` pasa a ser
  editable.
- Al salir de esa celda, la línea se recalcula a partir del total ingresado: neto, IVA e impuesto
  (con el mismo webservice que ya usa el formulario, `JKMT_TOTAL_IMPORTE_ART_PROV`), "Precio
  Compra" (neto unitario), "Precio C.F" (total unitario, el valor con el que se graba la recepción)
  y el Total de la cabecera.
- Un total vacío, negativo o sobre una línea con cantidad recibida 0 no se acepta: se avisa y la
  línea queda con sus valores anteriores.
- Sumado durante la verificación (2026-11-11, decisión del desarrollador): con `PRJ_FUTURO`, cada
  fila seleccionada debe tener depósito y centro de costo cargados para grabar. Hoy el depósito se
  valida solo para los otros clientes y el centro de costo para nadie; sin depósito,
  `PROC_INGRESAR_STOCK_CBTE_PROV` falla (`HIST_MOVIMIENTOS_ARTICULOS.COD_DEPOSITO` null).
- Si el webservice de grabación falla (`PROC_SET_DET_CIRCUITOS_COMP_JK3` o `generarRecepcionMercaderia`),
  el formulario hoy igual informa "El proceso fue realizado con éxito" y muestra el reporte vacío:
  pasa a informar el error con su detalle y no continuar.

Fuera de alcance:
- Cambios en `PROC_GEN_RECEPCION_MERCADERIA` o en la grabación: ya graban con
  `PRECIO_COMPRA_FINAL` × cantidad, que es lo que este cambio actualiza.
- Las columnas Neto e IVA de la grilla siguen ocultas (como hoy).
- Unificar el comportamiento de "Precio Compra" o de la cantidad con `generar_orden_compra`.
- Declarar en `dependencias/dependencias.json` los webservices que el formulario ya usa sin
  declarar (entre ellos `JKMT_TOTAL_IMPORTE_ART_PROV`): solo a pedido.

## Capabilities

### New Capabilities
- `recepcion_mercaderia/edicion-total-linea`: carga del total con IVA de una línea de la grilla de
  recepción y recálculo de neto, IVA, precios unitarios y total de cabecera.
- `recepcion_mercaderia/validacion-grabacion`: datos obligatorios por fila (`PRJ_FUTURO`) y manejo
  de errores al grabar la recepción.

### Modified Capabilities

(ninguna)

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1002011643-recepcion_mercaderia/`
  (`abm/recepcion_mercaderia`). Se agrega una función en el evento existente
  `eventos/1002011643-FORM_SCRIPTS.js` (edición directa del `.js`) y un evento nuevo de columna.
  Además, `validarAntesGuardar`, `actualizarOrdenCompra` y `generarRecepcionMercaderia` en
  `FORM_SCRIPTS` y el evento existente `BTNGENERARORDENCOMPRA_CLICK`.
- **Tools MCP**: `modificar_columna_grilla` (columna `CONTROL_GRID_100202446_21`, `EDITABLE` = 1),
  `crear_evento_columna_grilla` (evento `blur`, tipo 16, sobre esa columna) y
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema ni de procedures.
- **Dependencias nuevas**: ninguna. `JKMT_TOTAL_IMPORTE_ART_PROV` ya lo usa el formulario
  (`getTotalImporteXArticulo`, evento de "Cant. recibida").
