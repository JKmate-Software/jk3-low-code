# observacion-comprobante-factura Specification

## Purpose

Permite al operador del formulario `imputyfacturacion` cargar una observación de texto libre que, si el proceso de imputación y facturación genera una factura (FC), queda grabada en `COMPROBANTES.OBSERVACIONES` de ese comprobante.

## Requirements

### Requirement: Carga de la observación desde el modal reutilizado
El sistema SHALL permitir cargar y editar un texto libre de observación del comprobante desde el botón `btnObservacionComprobante` del panel Observaciones (`CONTROL_FORM_1117412099`), reutilizando el modal `MODAL_MENSAJE` sin insertar filas en `GRILLA_MENSAJES` ni en `GRILLA_PROPUESTA`.

#### Scenario: Abrir el modal para cargar por primera vez
- **WHEN** el operador hace clic en `btnObservacionComprobante` y no hay ninguna observación cargada aún
- **THEN** se abre `MODAL_MENSAJE` con el textarea `OBSERVACIONES` vacío

#### Scenario: Abrir el modal para editar una observación ya cargada
- **WHEN** el operador hace clic en `btnObservacionComprobante` habiendo ya guardado una observación en esta sesión de formulario
- **THEN** se abre `MODAL_MENSAJE` con el textarea `OBSERVACIONES` precargado con el texto previamente guardado

#### Scenario: Guardar la observación desde el modal
- **WHEN** el operador guarda el modal (`btnGuardarMensaje`) habiendo abierto el modal desde `btnObservacionComprobante`
- **THEN** el texto queda retenido en el control oculto `OBSERVACION_COMPROBANTE` del formulario, el `STATIC` `lblObservacionComprobante` muestra los primeros 100 caracteres (con elipsis si el texto es más largo), el modal se cierra, y no se ejecuta el webservice `PROC_AGREGAR_MENSAJE_JK3_FUT`

#### Scenario: Guardar mensaje de cliente o de propuesta sigue sin cambios
- **WHEN** el operador guarda el modal habiéndolo abierto desde `btnAgregarMensajeCli` o `btnAgregarMensajeProp`
- **THEN** el comportamiento es idéntico al actual: se ejecuta `PROC_AGREGAR_MENSAJE_JK3_FUT` con la fuente correspondiente y se actualiza la grilla de mensajes correspondiente

### Requirement: Persistencia de la observación en el comprobante generado
El sistema SHALL grabar el texto completo de la observación cargada en `COMPROBANTES.OBSERVACIONES` del comprobante de factura (FC) recién generado, solo cuando el proceso de imputación y facturación efectivamente emite una factura.

#### Scenario: Se genera una factura y hay observación cargada
- **WHEN** `continuarMovimientoFondoGuardado()` recibe una respuesta exitosa (sin error) de `setProcesarPagosYF`, el proceso generó una factura (FC), y hay texto cargado en `OBSERVACION_COMPROBANTE`
- **THEN** se invoca el webservice `PROC_UPD_OBSERVACIONES_COMPROB` que actualiza `COMPROBANTES.OBSERVACIONES` para ese `COD_TALONARIO`/`NRO_COMPROBANTE`, con el texto completo (sin truncar a 100 caracteres)

#### Scenario: No se genera factura en la corrida
- **WHEN** `continuarMovimientoFondoGuardado()` recibe una respuesta exitosa de `setProcesarPagosYF` pero la corrida generó solo NC/ND o fue una imputación pura (sin FC)
- **THEN** el proceso termina normalmente, la observación no se graba en ningún comprobante, y no se muestra ningún mensaje de error

#### Scenario: Falla el guardado de la observación
- **WHEN** el webservice de actualización de `COMPROBANTES.OBSERVACIONES` responde con error después de que la factura ya fue emitida
- **THEN** se informa el error al operador, pero la facturación ya realizada NO se revierte ni se aborta

### Requirement: Limpieza del texto retenido
El sistema SHALL vaciar el texto retenido en `OBSERVACION_COMPROBANTE` y su preview en `lblObservacionComprobante` al cambiar de cliente o al cancelar el formulario, para que no quede asociado por error a un cliente o comprobante distinto.

#### Scenario: Cambio de cliente
- **WHEN** se selecciona un cliente distinto en el formulario (función `getCliente()`)
- **THEN** `OBSERVACION_COMPROBANTE` y `lblObservacionComprobante` quedan vacíos

#### Scenario: Cancelar el formulario
- **WHEN** se dispara el evento `FORM_ONCANCEL`
- **THEN** `OBSERVACION_COMPROBANTE` y `lblObservacionComprobante` quedan vacíos
