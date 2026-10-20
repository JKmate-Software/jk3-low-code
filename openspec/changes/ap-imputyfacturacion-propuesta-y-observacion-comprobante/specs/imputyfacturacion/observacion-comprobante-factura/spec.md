# observacion-comprobante-factura Specification

## MODIFIED Requirements

### Requirement: Persistencia de la observación en el comprobante generado
El sistema SHALL grabar el texto completo de la observación cargada en `COMPROBANTES.OBSERVACIONES` del comprobante de factura (FC) recién generado, solo cuando el proceso de imputación y facturación efectivamente emite una factura. La grabación SHALL haberse completado antes de que el formulario recargue o le informe el éxito al operador, de modo que el resultado del guardado nunca dependa de cuán rápido el operador cierre el aviso de éxito.

#### Scenario: Se genera una factura y hay observación cargada
- **WHEN** `continuarMovimientoFondoGuardado()` recibe una respuesta exitosa (sin error) de `setProcesarPagosYF`, el proceso generó una factura (FC), y hay texto cargado en `OBSERVACION_COMPROBANTE`
- **THEN** se invoca el webservice `PROC_UPD_OBSERVACIONES_COMPROB` que actualiza `COMPROBANTES.OBSERVACIONES` para ese `COD_TALONARIO`/`NRO_COMPROBANTE`, con el texto completo (sin truncar a 100 caracteres)

#### Scenario: El operador cierra el aviso de éxito de inmediato
- **WHEN** se generó una factura con observación cargada y el operador acepta el `BSAlert` de "El proceso fue realizado con éxito" apenas aparece, disparando `location.reload(true)`
- **THEN** `COMPROBANTES.OBSERVACIONES` del comprobante emitido igual quedó con el texto completo, porque la actualización ya había terminado antes de que se mostrara ese aviso

#### Scenario: No se genera factura en la corrida
- **WHEN** `continuarMovimientoFondoGuardado()` recibe una respuesta exitosa de `setProcesarPagosYF` pero la corrida generó solo NC/ND o fue una imputación pura (sin FC)
- **THEN** el proceso termina normalmente, la observación no se graba en ningún comprobante, y no se muestra ningún mensaje de error

#### Scenario: Falla el guardado de la observación
- **WHEN** el webservice de actualización de `COMPROBANTES.OBSERVACIONES` responde con error después de que la factura ya fue emitida
- **THEN** se le informa el error al operador con `BSAlert` antes de que el formulario recargue, de manera que el mensaje sea efectivamente legible, pero la facturación ya realizada NO se revierte ni se aborta
