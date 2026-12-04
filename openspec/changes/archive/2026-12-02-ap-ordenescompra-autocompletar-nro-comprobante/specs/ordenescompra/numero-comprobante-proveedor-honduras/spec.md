# Spec Delta

## MODIFIED Requirements

### Requirement: Autorrelleno con ceros al perder el foco

En las mismas condiciones, cuando una caja de `NROTALONARIO` pierde el foco y su valor contiene
únicamente dígitos sin superar el largo destino, el formulario SHALL completarla con ceros a la izquierda:
`NRO_COMPROBANTE_EMPRESA_NROTALONARIO` y `NRO_COMPROBANTE_PUNTO_NROTALONARIO` a 3,
`NRO_COMPROBANTE_VALOR_NROTALONARIO` a 8. Una caja vacía o con un valor inválido MUST quedar sin cambios.

#### Scenario: Cajas completadas
- **WHEN** en Honduras, con modalidad `FACTURACIONPROVEEDORES`, el operador carga `1`, `1` y `2106054` y
  sale de cada caja
- **THEN** las cajas muestran `001`, `001` y `02106054`

#### Scenario: Vacío o inválido sin cambios
- **WHEN** en Honduras la caja del establecimiento queda vacía o con `P`, o el correlativo tiene 9 dígitos,
  y el operador sale de la caja
- **THEN** la caja conserva lo que cargó el operador y la validación muestra su mensaje al validar o grabar

#### Scenario: Fuera de FC/NC/ND de Honduras
- **WHEN** la modalidad es `ORDENCOMPRA` o `NOTAPEDIDO`, o la base no tiene `PRJ_HONDURAS`
- **THEN** las cajas se completan con los largos de `ordenescompra/autocompletar-numero-comprobante` (en
  Honduras, `ORDENCOMPRA`/`NOTAPEDIDO` usan 1-4-8, que conserva el formato `'P-0011-NNNNNNNN'`)
