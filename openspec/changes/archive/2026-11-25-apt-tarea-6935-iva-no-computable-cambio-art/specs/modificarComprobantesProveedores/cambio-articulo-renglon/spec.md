# Spec Delta

## MODIFIED Requirements

### Requirement: Validaciones del artículo nuevo
`PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV` MUST rechazar el cambio, con `RESULTADO` 0 y un `MENSAJE_ERROR` que nombra el artículo, cuando: el artículo no existe; el comprobante está contabilizado (alguna fila de `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` no nulo) y el artículo nuevo tiene otra `COD_CUENTA_COMPRA`; el comprobante está contabilizado, su tipo no tiene `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE = 1`, el original tiene base gravable, el cambio no es el par Exento ↔ IVA 0% y el artículo nuevo, con su alícuota para el proveedor a la fecha del comprobante, no da sobre esa base el mismo `IVA` e `IMPUESTO` grabados en el renglón original (diferencia mayor a 0,01) o la da como exenta o no gravada; el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1` y se cumple alguno de los rechazos de "Cambio de artículo en un contabilizado de tipo IVA no computable"; el original tiene base gravable y el artículo nuevo no tiene alícuota de compra para el proveedor ni es exento o no gravado.

#### Scenario: Comprobante con asiento y cuenta distinta
- **WHEN** el comprobante tiene asiento contabilizado (`ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` no nulo) y el usuario elige un artículo con otra `COD_CUENTA_COMPRA`
- **THEN** se muestra el mensaje que nombra el artículo y la cuenta distinta, y no se aplica ningún cambio

#### Scenario: Contabilizado y otra alícuota
- **WHEN** el comprobante está contabilizado, su tipo no tiene `IVA_NO_COMPUTABLE = 1`, el original tiene base gravable, el cambio no es el par Exento ↔ IVA 0% y el usuario elige un artículo con la misma `COD_CUENTA_COMPRA` cuya alícuota para el proveedor no da el `IVA` grabado en el renglón (o lo da como exento o no gravado)
- **THEN** se muestra un mensaje que nombra el artículo nuevo y el original e indica que no tienen la misma alícuota, `GRILLA_CAMBIO_ARTICULO` queda vacía y no se aplica ningún cambio

#### Scenario: Contabilizado, IVA 0% a una alícuota con IVA
- **WHEN** el comprobante está contabilizado, su tipo no tiene `IVA_NO_COMPUTABLE = 1`, el renglón es 0% puro y el usuario elige un artículo de la misma `COD_CUENTA_COMPRA` con alícuota de compra 77 (16%)
- **THEN** se muestra el mensaje de que no tienen la misma alícuota y no se aplica ningún cambio

#### Scenario: Contabilizado, par Exento ↔ IVA 0% con cuenta distinta
- **WHEN** el comprobante está contabilizado, el renglón es 0% puro y el usuario elige un artículo 'Exento' de otra `COD_CUENTA_COMPRA`
- **THEN** se muestra el mensaje que nombra el artículo y la cuenta distinta, y no se aplica ningún cambio

#### Scenario: Configuración del original distinta de lo grabado
- **WHEN** el comprobante está contabilizado, su tipo no tiene `IVA_NO_COMPUTABLE = 1`, el artículo original hoy está configurado como exento pero su renglón tiene `IVA` grabado, y el usuario elige un artículo de la misma cuenta cuya alícuota da ese `IVA` sobre la base gravable del renglón
- **THEN** la previsualización se muestra con los importes del original

#### Scenario: Contabilizado sin base gravable
- **WHEN** el comprobante está contabilizado, su tipo no tiene `IVA_NO_COMPUTABLE = 1`, el renglón original es todo no gravado, exento o percepción, y el usuario elige un artículo con la misma `COD_CUENTA_COMPRA` que no es de IVA 0% (alícuota de compra 102) o el renglón no es exento puro
- **THEN** la previsualización se muestra con los importes del original, sin exigir la misma alícuota

#### Scenario: Contabilizado de tipo IVA no computable con otra alícuota
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1`, el renglón tiene `IVA` 16% y el usuario elige un artículo 'Exento' de la misma `COD_CUENTA_COMPRA`
- **THEN** `PROC_SET_CAMBIO_ART_RENG_PROV` devuelve `RESULTADO` 1 con la previsualización recalculada, sin el mensaje de alícuota

#### Scenario: Contabilizado de tipo IVA no computable con cuenta distinta
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1` y el usuario elige un artículo con otra `COD_CUENTA_COMPRA`
- **THEN** se muestra el mensaje que nombra el artículo y la cuenta distinta, y no se aplica ningún cambio

#### Scenario: Asiento de módulo sin contabilizar y cuenta distinta
- **WHEN** el comprobante tiene `ASIENTOS_MODULOS` con `COD_ASIENTO_CONTABLE` nulo y el usuario elige un artículo con otra `COD_CUENTA_COMPRA`
- **THEN** la previsualización se muestra y el cambio puede confirmarse

#### Scenario: Artículo sin alícuota de compra
- **WHEN** el original tiene base gravable y el artículo nuevo no tiene alícuota de compra para el proveedor
- **THEN** se muestra el mensaje que nombra el artículo y no se aplica ningún cambio

#### Scenario: Cantidad que no divide exacto la base
- **WHEN** el comprobante no está contabilizado, el renglón tiene `CANTIDAD` 3 y la base sin impuestos recalculada (`NETO + NO_GRAVADO + EXENTO`) es 100
- **THEN** la previsualización muestra `IMPORTE` 33,333 y `CANTIDAD` 3, y el `TOTAL` es igual al del original

### Requirement: Filas de alícuota del renglón en un comprobante contabilizado
Al confirmar un cambio de artículo en un comprobante contabilizado, `PROC_UPD_CAMBIO_ART_RENG_PROV` SHALL dejar en `DET_COMPROBANTES_PROV_ALICUOTAS`, en la misma transacción, las filas del renglón vinculadas al renglón nuevo (`ORDEN_DETALLE`): si el tipo tiene `IVA_NO_COMPUTABLE = 1`, las filas con `ES_IVA = 1` del artículo nuevo en lugar de las del original y las filas con `ES_IVA = 0` del original sin cambios; si no, con destino IVA 0%, una fila alícuota 102, tipo 55, `IMPORTE` 0 y `ES_IVA` 1; con destino exento, sin filas de alícuota 102; en otro caso, las del original con sus `DET_COMPRO_PROV_ALI_COND_CC`.

#### Scenario: Fila de IVA 0% al pasar de exento a 0%
- **WHEN** el comprobante está contabilizado y se confirma el par de exento puro a IVA 0%
- **THEN** existe una fila de `DET_COMPROBANTES_PROV_ALICUOTAS` con `ORDEN_DETALLE` igual al `ORDEN` del renglón nuevo, `COD_ALICUOTA` 102, `COD_TIPO_ALICUOTA` 55, `IMPORTE` 0, `ES_IVA` 1 y `ES_PERCEPCION` 0

#### Scenario: Sin fila de IVA 0% al pasar de 0% a exento
- **WHEN** el comprobante está contabilizado y se confirma el par de 0% puro a exento
- **THEN** no queda ninguna fila de `DET_COMPROBANTES_PROV_ALICUOTAS` con `COD_ALICUOTA` 102 vinculada al renglón original ni al nuevo

#### Scenario: Alícuotas trasladadas en un cambio con la misma alícuota
- **WHEN** el comprobante está contabilizado, el renglón tiene filas en `DET_COMPROBANTES_PROV_ALICUOTAS` (con o sin `DET_COMPRO_PROV_ALI_COND_CC`) y se confirma un cambio con la misma alícuota
- **THEN** esas filas quedan con `ORDEN_DETALLE` igual al `ORDEN` del renglón nuevo, con el mismo `COD_ALICUOTA`, `IMPORTE` y condicionales, y ninguna queda vinculada al `ORDEN` borrado

#### Scenario: Filas de IVA regeneradas en un tipo IVA no computable
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1`, el renglón tiene una fila de alícuota 16% con `ES_IVA` 1 y una retención con `ES_IVA` 0, y se confirma el cambio a un artículo 'Exento' de la misma cuenta
- **THEN** no queda ninguna fila con `ES_IVA` 1 vinculada al renglón original ni al nuevo, y la retención queda con `ORDEN_DETALLE` igual al `ORDEN` del renglón nuevo, con el mismo `COD_ALICUOTA` e `IMPORTE`

#### Scenario: Fila de IVA nueva en un tipo IVA no computable
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1` y se confirma el cambio de un renglón exento a un artículo con alícuota de compra 16% para el proveedor
- **THEN** existe una fila de `DET_COMPROBANTES_PROV_ALICUOTAS` con `ORDEN_DETALLE` igual al `ORDEN` del renglón nuevo, la alícuota del artículo nuevo, `ES_IVA` 1 e `IMPORTE` igual al `IVA` del renglón nuevo

#### Scenario: Comprobante no contabilizado
- **WHEN** el comprobante no está contabilizado y se confirma un cambio de artículo
- **THEN** las filas de `DET_COMPROBANTES_PROV_ALICUOTAS` del comprobante quedan como estaban (se regeneran al grabar el comprobante)

## ADDED Requirements

### Requirement: Cambio de artículo en un contabilizado de tipo IVA no computable
Si el comprobante está contabilizado y su tipo tiene `IVA_NO_COMPUTABLE = 1`, el cambio SHALL admitir cualquier artículo con la misma `COD_CUENTA_COMPRA` y recalcular el renglón: conserva `TOTAL`, `CANTIDAD` y percepciones, y reparte `TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO` en `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO` con la alícuota del artículo nuevo. La cabecera ajusta esas columnas por la diferencia. MUST rechazarse si el original o el nuevo dan `IMPUESTO` o el nuevo da percepciones.

#### Scenario: De 16% a exento
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1`, el renglón tiene `NETO` 200, `IVA` 32 y `TOTAL` 232, y se confirma el cambio a un artículo 'Exento' de la misma cuenta
- **THEN** el renglón nuevo tiene `EXENTO` 232, `NETO` 0, `IVA` 0 y `TOTAL` 232; la cabecera baja `NETO` en 200 e `IVA` en 32 y sube `EXENTO` en 232; su `TOTAL`, sus cuotas, `ASIENTOS_MODULOS`, `IMPUTACIONES_DET_MOD` y el asiento contable quedan sin cambios

#### Scenario: De exento a 16%
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1`, el renglón tiene `EXENTO` 116 y se previsualiza el cambio a un artículo con alícuota de compra 16% de la misma cuenta
- **THEN** la previsualización muestra `NETO` 100, `IVA` 16, `EXENTO` 0, `TOTAL` 116 e `IMPORTE` igual a 100 dividido la `CANTIDAD`

#### Scenario: Renglón con retención
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1`, el renglón tiene `PERCEPCION_IMPUESTO` distinto de 0 por una retención y se confirma el cambio a un artículo de otra alícuota de la misma cuenta
- **THEN** el renglón nuevo tiene el mismo `TOTAL`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO` que el original, y `NETO + IVA + EXENTO + NO_GRAVADO` igual a la del original

#### Scenario: Artículo nuevo con impuesto o percepciones
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1` y el artículo nuevo, con su configuración para el proveedor, da `IMPUESTO` o percepciones distintos de 0
- **THEN** se muestra un mensaje que nombra el artículo e indica que tiene impuestos o percepciones que cambiarían el asiento, y no se aplica ningún cambio

#### Scenario: Artículo nuevo sin alícuota de compra
- **WHEN** el comprobante está contabilizado, su tipo tiene `IVA_NO_COMPUTABLE = 1`, el renglón es todo exento y el artículo nuevo no tiene alícuota de compra para el proveedor ni es exento o no gravado
- **THEN** se muestra el mensaje que nombra el artículo y no se aplica ningún cambio

#### Scenario: Tipo sin la marca
- **WHEN** el comprobante está contabilizado y su tipo tiene `IVA_NO_COMPUTABLE` en 0 o nulo
- **THEN** el cambio sigue la regla de misma alícuota y el par Exento ↔ IVA 0%, igual que antes del change
