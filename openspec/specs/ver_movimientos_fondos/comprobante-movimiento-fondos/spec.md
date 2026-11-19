# comprobante-movimiento-fondos Specification

## Purpose

Define qué muestra el comprobante impreso de un movimiento de fondos (cabecera, beneficiario, líneas
con su código contable, leyenda y totales), para que respalde el movimiento tal como quedó registrado.

## Requirements

### Requirement: Código contable por línea
El comprobante SHALL mostrar, en la columna Código de cada línea, el código de la cuenta contable
(`CUENTAS.CODIGO`) asociada a la cuenta de fondos de **esa** línea, como número entero sin decimales.

#### Scenario: Líneas con cuentas contables distintas
- **WHEN** se imprime un movimiento con dos líneas cuyas cuentas de fondos tienen las cuentas
  contables 13050501 y 13050502
- **THEN** la primera línea muestra 13050501 y la segunda 13050502

#### Scenario: Líneas con la misma cuenta contable
- **WHEN** dos cuentas de fondos distintas del movimiento tienen asociada la misma cuenta contable
- **THEN** ambas líneas muestran ese mismo código, cada una con la descripción de su cuenta de fondos

#### Scenario: Cuenta de fondos sin cuenta contable
- **WHEN** una línea usa una cuenta de fondos sin cuenta contable asociada
- **THEN** la línea aparece en el comprobante con su descripción e importes, y la columna Código
  vacía

### Requirement: Cabecera para movimientos sin cheque
El comprobante SHALL mostrar la cabecera (empresa, tipo, número, fecha, concepto, beneficiario) de
cualquier movimiento de fondos, tenga o no cheques asociados, y una sola vez por movimiento.

#### Scenario: Ajuste sin cheque
- **WHEN** se imprime un ajuste de fondos que no tiene cheques
- **THEN** la cabecera muestra los datos del movimiento

#### Scenario: Movimiento con varios cheques
- **WHEN** se imprime un movimiento con más de un cheque asociado
- **THEN** la cabecera y las líneas aparecen una sola vez, sin duplicarse por cheque

### Requirement: Beneficiario sin repetidos
Cuando el movimiento no tiene cliente ni proveedor en la cabecera, el comprobante SHALL mostrar como
Razón Social / NIT la lista de terceros de las líneas: cada tercero una sola vez, separados por
`", "` y sin separador al final.

#### Scenario: Mismo tercero en todas las líneas
- **WHEN** las dos líneas del movimiento tienen el mismo tercero (documento 24835227)
- **THEN** el NIT muestra `24835227` y la Razón Social muestra el nombre una sola vez

#### Scenario: Terceros distintos
- **WHEN** las líneas tienen dos terceros distintos
- **THEN** el NIT muestra los dos documentos separados por `", "`, sin coma al final

### Requirement: Leyenda de la línea
Los datos del comprobante SHALL incluir la leyenda de cada línea (`DET_MOVIMIENTOS_FONDOS.LEYENDA`),
para los formatos que la muestran en la columna LEYENDA.

#### Scenario: Empresa con columna LEYENDA
- **WHEN** se imprime un movimiento de una empresa cuyo formato muestra la columna LEYENDA en lugar de
  BENEFICIARIO
- **THEN** cada línea muestra su leyenda

### Requirement: Total del debe en letras y formateado
Los datos del detalle SHALL informar en todas sus filas el total del debe del movimiento, formateado y
en letras, incluidas las líneas imputadas a centros de costo.

#### Scenario: Movimiento con centros de costo
- **WHEN** un movimiento tiene líneas repartidas en centros de costo
- **THEN** el total formateado y en letras es la suma del debe de todo el movimiento y sale igual en
  todas las filas

#### Scenario: Pagaré
- **WHEN** se imprime `reportePagare` para un movimiento
- **THEN** el importe del pagaré es el total del debe del movimiento, no un acumulado parcial
