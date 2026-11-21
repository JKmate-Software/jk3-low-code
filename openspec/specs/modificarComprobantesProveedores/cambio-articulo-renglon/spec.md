# modificarComprobantesProveedores/cambio-articulo-renglon Specification

## Purpose

Permite corregir el artículo de un renglón de un comprobante de proveedor ya cargado sin anular el comprobante, sin alterar su total, sus cuotas ni su asiento contable.

## Requirements

### Requirement: Acción Cambiar artículo sobre un renglón
El formulario `abm/modificarComprobantesProveedores` SHALL ofrecer un botón `BTNCAMBIARARTICULO` que, con un único renglón seleccionado en `GRIDARTICULOS` que puede cambiarse, abre el modal `MODAL_CAMBIAR_ARTICULO` con el `COD_ARTICULO`, `DETALLE`, `CANTIDAD` y `TOTAL` del original, el selector `selCambioArticulo` vacío y la grilla `GRILLA_CAMBIO_ARTICULO` vacía. Al abrir, el staging de ese renglón (`PROC_INS_SEMI_DIV_RENG_PROV`, con `P_ES_CAMBIO_ART` 1) SHALL quedar vacío. Los mensajes de rechazo del renglón SHALL hablar del cambio de artículo, no de la división.

#### Scenario: Abrir el cambio con un renglón seleccionado
- **WHEN** el usuario selecciona un renglón sin dependencias de `GRIDARTICULOS` y presiona `BTNCAMBIARARTICULO`
- **THEN** se abre `MODAL_CAMBIAR_ARTICULO` con los datos del renglón original, `selCambioArticulo` vacío y `GRILLA_CAMBIO_ARTICULO` vacía

#### Scenario: Sin renglón seleccionado
- **WHEN** el usuario presiona `BTNCAMBIARARTICULO` sin un renglón seleccionado en `GRIDARTICULOS`, o sin comprobante cargado
- **THEN** se muestra un `BSAlert` indicando que debe seleccionar un renglón y no se abre el modal

#### Scenario: Renglón bloqueado al abrir
- **WHEN** el usuario presiona `BTNCAMBIARARTICULO` sobre un renglón con alguna de las dependencias que bloquean el cambio (`CUENTAS_SECTORES`, `RELACIONES_COSTOS`, cotizaciones, `COD_CIRCUITO`, stock en `HIST_MOVIMIENTOS_ARTICULOS`, descuento o recargo) o de un comprobante anulado o sin proveedor
- **THEN** se muestra un `BSAlert` con el `MENSAJE_ERROR` de `PROC_INS_SEMI_DIV_RENG_PROV`, que dice que el renglón no puede cambiarse de artículo, y no se abre el modal

### Requirement: Previsualización del cambio
Al elegir el artículo nuevo en `selCambioArticulo`, el formulario SHALL llamar a `PROC_SET_CAMBIO_ART_RENG_PROV` con el comprobante, el renglón y el artículo, y mostrar en `GRILLA_CAMBIO_ARTICULO` una fila con `COD_ARTICULO`, `DETALLE`, `CANTIDAD`, `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA`, `PERCEPCION_IMPUESTO` y `TOTAL`. El `TOTAL` SHALL ser igual al del renglón original y la `CANTIDAD` la del original. Elegir otro artículo SHALL reemplazar la previsualización, no sumar una fila. Si el comprobante está contabilizado, todos los importes SHALL ser los del renglón original.

#### Scenario: Artículo con la misma alícuota
- **WHEN** el usuario elige un artículo con la misma alícuota de compra que el original
- **THEN** `GRILLA_CAMBIO_ARTICULO` muestra una fila con el mismo `TOTAL`, `NETO` e `IVA` que el original

#### Scenario: Artículo con otra categoría de IVA
- **WHEN** el comprobante no está contabilizado y el usuario elige un artículo cuya alícuota de compra para el proveedor es distinta de la del original
- **THEN** la fila muestra `NETO` e `IVA` recalculados con esa alícuota, con `NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO = TOTAL` y `TOTAL` igual al original

#### Scenario: Importes del original en un contabilizado
- **WHEN** el comprobante está contabilizado y el usuario elige un artículo válido
- **THEN** la fila muestra `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA`, `PERCEPCION_IMPUESTO` y `TOTAL` iguales a los del renglón original

#### Scenario: Artículo exento
- **WHEN** el comprobante no está contabilizado y el artículo nuevo tiene `CONDICION_IMPUESTO_VENTA` 'Exento'
- **THEN** la base gravable queda en `EXENTO`, con `IVA` 0 y el mismo `TOTAL`

#### Scenario: Cambiar de artículo elegido
- **WHEN** el usuario ya eligió un artículo y elige otro
- **THEN** `GRILLA_CAMBIO_ARTICULO` muestra una sola fila, con el artículo nuevo

#### Scenario: Mismo artículo que el original
- **WHEN** el usuario elige el mismo `COD_ARTICULO` del renglón original
- **THEN** se muestra un `BSAlert` indicando que el artículo nuevo debe ser distinto del original y `GRILLA_CAMBIO_ARTICULO` queda vacía

### Requirement: Validaciones del artículo nuevo
`PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` MUST rechazar el cambio, con `RESULTADO` 0 y un `MENSAJE_ERROR` que nombra el artículo, cuando: el artículo no existe; el comprobante está contabilizado (alguna fila de `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` no nulo) y el artículo nuevo tiene otra `COD_CUENTA_COMPRA`; el comprobante está contabilizado, el original tiene base gravable y el artículo nuevo, con su alícuota para el proveedor a la fecha del comprobante, no da sobre esa base el mismo `IVA` e `IMPUESTO` grabados en el renglón original (diferencia mayor a 0,01) o la da como exenta o no gravada; el original tiene base gravable y el artículo nuevo no tiene alícuota de compra para el proveedor ni es exento o no gravado.

#### Scenario: Comprobante con asiento y cuenta distinta
- **WHEN** el comprobante tiene asiento contabilizado (`ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` no nulo) y el usuario elige un artículo con otra `COD_CUENTA_COMPRA`
- **THEN** se muestra el mensaje que nombra el artículo y la cuenta distinta, y no se aplica ningún cambio

#### Scenario: Contabilizado y otra alícuota
- **WHEN** el comprobante está contabilizado, el original tiene base gravable y el usuario elige un artículo con la misma `COD_CUENTA_COMPRA` cuya alícuota para el proveedor no da el `IVA` grabado en el renglón (o lo da como exento o no gravado)
- **THEN** se muestra un mensaje que nombra el artículo nuevo y el original e indica que no tienen la misma alícuota, `GRILLA_CAMBIO_ARTICULO` queda vacía y no se aplica ningún cambio

#### Scenario: Configuración del original distinta de lo grabado
- **WHEN** el comprobante está contabilizado, el artículo original hoy está configurado como exento pero su renglón tiene `IVA` grabado, y el usuario elige un artículo de la misma cuenta cuya alícuota da ese `IVA` sobre la base gravable del renglón
- **THEN** la previsualización se muestra con los importes del original

#### Scenario: Contabilizado sin base gravable
- **WHEN** el comprobante está contabilizado, el renglón original es todo no gravado, exento o percepción, y el usuario elige un artículo con la misma `COD_CUENTA_COMPRA`
- **THEN** la previsualización se muestra con los importes del original, sin exigir la misma alícuota

#### Scenario: Asiento de módulo sin contabilizar y cuenta distinta
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo y el usuario elige un artículo con otra `COD_CUENTA_COMPRA`
- **THEN** la previsualización se muestra y el cambio puede confirmarse

#### Scenario: Artículo sin alícuota de compra
- **WHEN** el original tiene base gravable y el artículo nuevo no tiene alícuota de compra para el proveedor
- **THEN** se muestra el mensaje que nombra el artículo y no se aplica ningún cambio

#### Scenario: Cantidad que no divide exacto la base
- **WHEN** el comprobante no está contabilizado, el renglón tiene `CANTIDAD` 3 y la base sin impuestos recalculada (`NETO + NO_GRAVADO + EXENTO`) es 100
- **THEN** la previsualización muestra `IMPORTE` 33,333 y `CANTIDAD` 3, y el `TOTAL` es igual al del original

### Requirement: Confirmación del cambio
`BTNCONFIRMARCAMBIOART` SHALL validar el período contable con `getPeriodosCerrados` (mismo criterio que Guardar Cambios y la división) y llamar a `PROC_UPD_CAMBIO_ART_RENG_PROV`. Si este devuelve `RESULTADO` 1, el renglón original SHALL quedar reemplazado por uno nuevo con el artículo nuevo, `ORDEN` igual al máximo del comprobante + 1, la `CANTIDAD`, `CANTIDAD_REALIZADO` y `CANTIDAD_RECHAZADO` del original, el centro de costo de la previsualización y los importes de la previsualización, todo en una sola transacción. La suma de `TOTAL` del detalle y la cabecera y las cuotas SHALL quedar sin cambios; el asiento de módulo sigue "Borrado del asiento de módulo sin contabilizar" y las condicionales de centro de costo siguen "Condicionales de centro de costo en el cambio de artículo". Después se cierra el modal y se recarga `GRIDARTICULOS`.

#### Scenario: Cambio confirmado
- **WHEN** el usuario confirma con un artículo válido
- **THEN** el renglón original desaparece, aparece uno con el artículo nuevo al final de `GRIDARTICULOS`, la suma de `TOTAL` no varía y el staging del renglón queda vacío

#### Scenario: Cambio confirmado en un contabilizado
- **WHEN** el comprobante está contabilizado y el usuario confirma con un artículo de la misma cuenta y la misma alícuota
- **THEN** el renglón nuevo de `DET_COMPROBANTES_PROVEEDORES` tiene el artículo nuevo y los mismos `COD_CENTRO_COSTO`, `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA`, `PERCEPCION_IMPUESTO` y `TOTAL` que el original

#### Scenario: Confirmar sin artículo elegido
- **WHEN** el usuario presiona `BTNCONFIRMARCAMBIOART` sin haber elegido un artículo
- **THEN** se muestra un `BSAlert` indicando que debe elegir el artículo nuevo y no se llama a `PROC_UPD_CAMBIO_ART_RENG_PROV`

#### Scenario: Mes cerrado contablemente
- **WHEN** el mes del comprobante está cerrado según `getPeriodosCerrados`
- **THEN** se muestra el mismo mensaje que en Guardar Cambios y no se aplica el cambio

#### Scenario: Error del SP al grabar
- **WHEN** `PROC_UPD_CAMBIO_ART_RENG_PROV` devuelve `RESULTADO` 0
- **THEN** se muestra su `MENSAJE_ERROR`, el detalle queda como estaba y el modal sigue abierto

### Requirement: Centro de costo del renglón nuevo
`MODAL_CAMBIAR_ARTICULO` SHALL tener el selector `selCambioCentroCosto` (centros de costo de `CENTROS_COSTOS`), precargado al abrir con el `COD_CENTRO_COSTO` del renglón original. `PROC_SET_CAMBIO_ART_RENG_PROV` SHALL recibir el centro de costo elegido y la previsualización de `GRILLA_CAMBIO_ARTICULO` mostrarlo en `CENTRO_COSTO`. Elegir otro centro de costo con un artículo ya elegido SHALL recalcular la previsualización.

#### Scenario: Cambio con otro centro de costo
- **WHEN** en un comprobante no contabilizado el usuario elige un artículo nuevo y el centro de costo VENTAS, y confirma
- **THEN** el renglón nuevo de `DET_COMPROBANTES_PROVEEDORES` queda con el `COD_CENTRO_COSTO` de VENTAS

#### Scenario: Selector precargado
- **WHEN** el usuario abre el cambio de artículo de un renglón con centro de costo CENTRO
- **THEN** `selCambioCentroCosto` muestra CENTRO

#### Scenario: Cambiar el centro de costo después del artículo
- **WHEN** el usuario ya eligió el artículo nuevo y elige otro centro de costo en `selCambioCentroCosto`
- **THEN** `GRILLA_CAMBIO_ARTICULO` muestra una sola fila con el centro de costo nuevo en `CENTRO_COSTO`

#### Scenario: Sin centro de costo elegido
- **WHEN** el usuario vacía `selCambioCentroCosto` y confirma el cambio
- **THEN** el renglón nuevo queda con el `COD_CENTRO_COSTO` del renglón original

#### Scenario: Centro de costo inexistente
- **WHEN** `PROC_SET_CAMBIO_ART_RENG_PROV` recibe un `P_COD_CENTRO_COSTO` que no existe en `CENTROS_COSTOS`
- **THEN** devuelve `RESULTADO` 0 con un `MENSAJE_ERROR` que nombra el centro de costo y `GRILLA_CAMBIO_ARTICULO` queda vacía

### Requirement: Centro de costo fijo en un comprobante contabilizado
Un comprobante SHALL considerarse contabilizado cuando tiene alguna fila en `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` no nulo. En ese caso `selCambioCentroCosto` SHALL mostrarse deshabilitado con el centro de costo del original, y la base MUST ignorar el centro de costo recibido. Que esté contabilizado no impide cambiar el artículo.

#### Scenario: Selector deshabilitado
- **WHEN** el usuario abre el cambio de artículo de un renglón de un comprobante contabilizado
- **THEN** `selCambioCentroCosto` aparece deshabilitado con el centro de costo del renglón original y el modal permite elegir el artículo nuevo

#### Scenario: Centro de costo enviado igual
- **WHEN** en un comprobante contabilizado `PROC_SET_CAMBIO_ART_RENG_PROV` recibe un `P_COD_CENTRO_COSTO` distinto del original y se confirma
- **THEN** la previsualización y el renglón nuevo tienen el `COD_CENTRO_COSTO` del original

### Requirement: Condicionales de centro de costo en el cambio de artículo
Un renglón con filas en `DET_COMPRO_PROV_COND_CC` SHALL poder cambiarse de artículo, esté o no contabilizado el comprobante. Si no está contabilizado, esas filas del renglón original se borran con él (FK en cascada) y se regeneran con el asiento de módulo. Si está contabilizado, `PROC_UPD_CAMBIO_ART_RENG_PROV` SHALL pasarlas al renglón nuevo, sin cambiar su `COD_CONDICIONAL`, `IMPORTE_REFERENCIA` ni `ORIGEN`. La división de renglón no cambia: un contabilizado con condicionales sigue sin poder dividirse.

#### Scenario: Comprobante no contabilizado con condicionales
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo, el renglón tiene filas en `DET_COMPRO_PROV_COND_CC` y no tiene otra dependencia, y el usuario presiona `BTNCAMBIARARTICULO`
- **THEN** se abre `MODAL_CAMBIAR_ARTICULO` y, al confirmar el cambio, el comprobante queda sin las filas de `DET_COMPRO_PROV_COND_CC` del renglón original

#### Scenario: Comprobante contabilizado con condicionales
- **WHEN** el comprobante está contabilizado, el renglón tiene filas en `DET_COMPRO_PROV_COND_CC` y no tiene otra dependencia, y el usuario presiona `BTNCAMBIARARTICULO`
- **THEN** se abre `MODAL_CAMBIAR_ARTICULO` con `selCambioCentroCosto` deshabilitado en el centro de costo del original

#### Scenario: Condicionales trasladadas al confirmar en un contabilizado
- **WHEN** el comprobante está contabilizado, el renglón tiene filas en `DET_COMPRO_PROV_COND_CC` y el usuario confirma el cambio de artículo
- **THEN** esas filas quedan asociadas al `ORDEN` del renglón nuevo con el mismo `COD_CONDICIONAL`, `IMPORTE_REFERENCIA` y `ORIGEN`, y `ASIENTOS_MODULOS` e `IMPUTACIONES_DET_MOD` del comprobante quedan sin cambios

#### Scenario: División de un contabilizado con condicionales
- **WHEN** el comprobante está contabilizado, el renglón tiene filas en `DET_COMPRO_PROV_COND_CC` y el usuario presiona `BTNDIVIDIRRENGLON`
- **THEN** se muestra un `BSAlert` con el mensaje de dependencias que dice que el renglón no puede dividirse, y no se abre el modal

### Requirement: Borrado del asiento de módulo sin contabilizar
Al confirmar un cambio de artículo sobre un comprobante no contabilizado, `PROC_UPD_CAMBIO_ART_RENG_PROV` SHALL borrar en la misma transacción todas sus filas de `ASIENTOS_MODULOS`, con su detalle (`DET_ASIENTOS_MODULOS`, `DET_ASIENTOS_MOD_COND`) e imputaciones (`IMPUTACIONES_DET_MOD`). Se borran aunque no cambien la cuenta ni el centro de costo, y no se regenera ningún asiento. Un comprobante contabilizado conserva su asiento.

#### Scenario: Asiento de módulo sin contabilizar
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo y el usuario confirma un cambio de artículo
- **THEN** el comprobante queda sin `ASIENTOS_MODULOS` ni `IMPUTACIONES_DET_MOD`

#### Scenario: Comprobante contabilizado
- **WHEN** el comprobante está contabilizado y el usuario confirma un cambio de artículo
- **THEN** su `ASIENTOS_MODULOS` y sus `IMPUTACIONES_DET_MOD` quedan sin cambios

#### Scenario: Falla al grabar
- **WHEN** falla la inserción del renglón nuevo o el borrado del asiento de módulo
- **THEN** no queda ningún cambio aplicado (el renglón original y el asiento de módulo siguen existiendo) y se muestra el error con `BSAlert`
