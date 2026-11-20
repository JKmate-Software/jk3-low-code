# modificarComprobantesProveedores/cambio-articulo-renglon Specification

## Purpose

Permite corregir el artículo de un renglón de un comprobante de proveedor ya cargado sin anular el comprobante, sin alterar su total, sus cuotas ni su asiento contable.

## Requirements

### Requirement: Acción Cambiar artículo sobre un renglón
El formulario `abm/modificarComprobantesProveedores` SHALL ofrecer un botón `BTNCAMBIARARTICULO` que, con un único renglón seleccionado en `GRIDARTICULOS` que puede cambiarse, abre el modal `MODAL_CAMBIAR_ARTICULO` con el `COD_ARTICULO`, `DETALLE`, `CANTIDAD` y `TOTAL` del original, el selector `selCambioArticulo` vacío y la grilla `GRILLA_CAMBIO_ARTICULO` vacía. Al abrir, el staging de ese renglón (`PROC_INS_SEMI_DIV_RENG_PROV`) SHALL quedar vacío.

#### Scenario: Abrir el cambio con un renglón seleccionado
- **WHEN** el usuario selecciona un renglón sin dependencias de `GRIDARTICULOS` y presiona `BTNCAMBIARARTICULO`
- **THEN** se abre `MODAL_CAMBIAR_ARTICULO` con los datos del renglón original, `selCambioArticulo` vacío y `GRILLA_CAMBIO_ARTICULO` vacía

#### Scenario: Sin renglón seleccionado
- **WHEN** el usuario presiona `BTNCAMBIARARTICULO` sin un renglón seleccionado en `GRIDARTICULOS`, o sin comprobante cargado
- **THEN** se muestra un `BSAlert` indicando que debe seleccionar un renglón y no se abre el modal

#### Scenario: Renglón bloqueado al abrir
- **WHEN** el usuario presiona `BTNCAMBIARARTICULO` sobre un renglón con alguna de las dependencias que bloquean la división (FKs al detalle, `COD_CIRCUITO`, stock en `HIST_MOVIMIENTOS_ARTICULOS`, descuento o recargo) o de un comprobante anulado o sin proveedor
- **THEN** se muestra un `BSAlert` con el `MENSAJE_ERROR` de `PROC_INS_SEMI_DIV_RENG_PROV` y no se abre el modal

### Requirement: Previsualización del cambio
Al elegir el artículo nuevo en `selCambioArticulo`, el formulario SHALL llamar a `PROC_SET_CAMBIO_ART_RENG_PROV` con el comprobante, el renglón y el artículo, y mostrar en `GRILLA_CAMBIO_ARTICULO` una fila con `COD_ARTICULO`, `DETALLE`, `CANTIDAD`, `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA`, `PERCEPCION_IMPUESTO` y `TOTAL`. El `TOTAL` SHALL ser igual al del renglón original y la `CANTIDAD` la del original. Elegir otro artículo SHALL reemplazar la previsualización, no sumar una fila.

#### Scenario: Artículo con la misma alícuota
- **WHEN** el usuario elige un artículo con la misma alícuota de compra que el original
- **THEN** `GRILLA_CAMBIO_ARTICULO` muestra una fila con el mismo `TOTAL`, `NETO` e `IVA` que el original

#### Scenario: Artículo con otra categoría de IVA
- **WHEN** el usuario elige un artículo cuya alícuota de compra para el proveedor es distinta de la del original
- **THEN** la fila muestra `NETO` e `IVA` recalculados con esa alícuota, con `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO = TOTAL` y `TOTAL` igual al original

#### Scenario: Artículo exento
- **WHEN** el artículo nuevo tiene `CONDICION_IMPUESTO_VENTA` 'Exento'
- **THEN** la base gravable queda en `EXENTO`, con `IVA` 0 y el mismo `TOTAL`

#### Scenario: Cambiar de artículo elegido
- **WHEN** el usuario ya eligió un artículo y elige otro
- **THEN** `GRILLA_CAMBIO_ARTICULO` muestra una sola fila, con el artículo nuevo

#### Scenario: Mismo artículo que el original
- **WHEN** el usuario elige el mismo `COD_ARTICULO` del renglón original
- **THEN** se muestra un `BSAlert` indicando que el artículo nuevo debe ser distinto del original y `GRILLA_CAMBIO_ARTICULO` queda vacía

### Requirement: Validaciones del artículo nuevo
`PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` MUST rechazar el cambio, con `RESULTADO` 0 y un `MENSAJE_ERROR` que nombra el artículo, cuando: el artículo no existe; el comprobante tiene asiento vigente en `ASIENTOS_MODULOS` y el artículo nuevo tiene otra `COD_CUENTA_COMPRA`; el original tiene base gravable y el artículo nuevo no tiene alícuota de compra para el proveedor ni es exento o no gravado.

#### Scenario: Comprobante con asiento y cuenta distinta
- **WHEN** el comprobante tiene asiento vigente y el usuario elige un artículo con otra `COD_CUENTA_COMPRA`
- **THEN** se muestra el mensaje que nombra el artículo y la cuenta distinta, y no se aplica ningún cambio

#### Scenario: Artículo sin alícuota de compra
- **WHEN** el original tiene base gravable y el artículo nuevo no tiene alícuota de compra para el proveedor
- **THEN** se muestra el mensaje que nombra el artículo y no se aplica ningún cambio

#### Scenario: Cantidad que no divide exacto la base
- **WHEN** el renglón tiene `CANTIDAD` 3 y la base sin impuestos recalculada (`NETO + NO_GRAVADO + EXENTO`) es 100
- **THEN** la previsualización muestra `IMPORTE` 33,333 y `CANTIDAD` 3, y el `TOTAL` es igual al del original

### Requirement: Confirmación del cambio
`BTNCONFIRMARCAMBIOART` SHALL validar el período contable con `getPeriodosCerrados` (mismo criterio que Guardar Cambios y la división) y llamar a `PROC_UPD_CAMBIO_ART_RENG_PROV`. Si este devuelve `RESULTADO` 1, el renglón original SHALL quedar reemplazado por uno nuevo con el artículo nuevo, `ORDEN` igual al máximo del comprobante + 1, la `CANTIDAD`, `CANTIDAD_REALIZADO` y `CANTIDAD_RECHAZADO` del original y los importes de la previsualización, todo en una sola transacción. La suma de `TOTAL` del detalle y la cabecera, las cuotas y el asiento SHALL quedar sin cambios. Después se cierra el modal y se recarga `GRIDARTICULOS`.

#### Scenario: Cambio confirmado
- **WHEN** el usuario confirma con un artículo válido
- **THEN** el renglón original desaparece, aparece uno con el artículo nuevo al final de `GRIDARTICULOS`, la suma de `TOTAL` no varía y el staging del renglón queda vacío

#### Scenario: Confirmar sin artículo elegido
- **WHEN** el usuario presiona `BTNCONFIRMARCAMBIOART` sin haber elegido un artículo
- **THEN** se muestra un `BSAlert` indicando que debe elegir el artículo nuevo y no se llama a `PROC_UPD_CAMBIO_ART_RENG_PROV`

#### Scenario: Mes cerrado contablemente
- **WHEN** el mes del comprobante está cerrado según `getPeriodosCerrados`
- **THEN** se muestra el mismo mensaje que en Guardar Cambios y no se aplica el cambio

#### Scenario: Error del SP al grabar
- **WHEN** `PROC_UPD_CAMBIO_ART_RENG_PROV` devuelve `RESULTADO` 0
- **THEN** se muestra su `MENSAJE_ERROR`, el detalle queda como estaba y el modal sigue abierto
