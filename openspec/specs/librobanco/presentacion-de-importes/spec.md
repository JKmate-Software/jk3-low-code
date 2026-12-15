# presentacion-de-importes Specification

## Purpose

Define cómo se presenta la grilla del formulario `abm/LibroBanco`: qué columnas expone al operador, y
cómo se muestran los valores monetarios —los importes de la grilla y el saldo inicial— para que el
operador lea cifras completas y con un formato consistente con el resto del sistema.

## Requirements

### Requirement: La grilla no expone códigos internos

La grilla `GRID_LIBRO_BANCO` (`10080811`) NO SHALL exponer como columna los códigos que el formulario
usa internamente para resolver sus acciones. Las nueve columnas que ocupaban las posiciones 18 a 26
SHALL dejar de existir en la definición de la grilla: `COD_CUENTA`, `COD_USUARIO`,
`COD_MOVIMIENTO_FONDO`, `COD_CHEQUE`, `COD_TALONARIO`, `CODIGO_CUENTA_FONDO`, `FECHA_MOV`,
`COD_MOVIMIENTO_REVIRTIO` y `COD_ASIENTO_CONTABLE`.

Esas columnas SHALL eliminarse, no ocultarse: el formulario NO SHALL conservarlas declaradas con
`OCULTA` = `1`.

La baja de esas columnas NO SHALL afectar ninguna acción del formulario. Los campos correspondientes
SHALL seguir disponibles en los datos de la fila seleccionada, porque llegan del webservice de
consulta y no de la definición de columnas.

#### Scenario: El operador mira la grilla

- **WHEN** el operador ejecuta una consulta y mira `GRID_LIBRO_BANCO`
- **THEN** la grilla muestra las columnas de negocio (`FECHA`, `CONCEPTO_FONDOS`,
  `NRO_COMPROBANTE`, `DEBE`, `HABER`, `SALDO`, `LEYENDA`, `CONCEPTO`, `NRO_CHEQUE`, `CUENTA_FONDO`,
  `TALONARIO`, `USUARIO`, `TIPO_CUENTA`, `COD_CUENTA_CHEQUES`)
- **AND** no muestra ninguna de las nueve columnas de códigos internos dadas de baja

#### Scenario: Las acciones siguen resolviendo la fila

- **WHEN** el operador selecciona una fila y presiona "Ver Mov. Fondo", "Ver Cheque" o
  "Asiento Contable"
- **THEN** la acción lee de esa fila el `COD_MOVIMIENTO_FONDO`, `COD_CHEQUE` o
  `COD_ASIENTO_CONTABLE` que necesita, aunque esos campos ya no tengan columna visible
- **AND** se comporta igual que antes de la baja de las columnas

### Requirement: Los importes de la grilla se muestran con formato numérico completo

Las columnas de importe de la grilla `GRID_LIBRO_BANCO` (`10080811`) —`DEBE`
(`CONTROL_GRID_10080811_6`), `HABER` (`CONTROL_GRID_10080811_7`) y `SALDO`
(`CONTROL_GRID_10080811_8`)— SHALL presentarse con el formato numérico estándar de la plataforma,
aplicado mediante la clase `jk_Numero`, que incluye separador de miles y los decimales del valor.

Esas columnas NO SHALL truncar la parte decimal del importe, y el formulario NO SHALL formatearlas
por su cuenta en el evento `GRID_LIBRO_BANCO_ONPINTARCELDA`.

#### Scenario: Importe con decimales

- **WHEN** la consulta devuelve un movimiento cuyo `DEBE` es `1234,56`
- **THEN** la celda muestra el importe con su separador de miles y sus decimales, sin truncarlos a
  `1.234`

#### Scenario: Las tres columnas se comportan igual

- **WHEN** se cargan movimientos en `GRID_LIBRO_BANCO`
- **THEN** `DEBE`, `HABER` y `SALDO` se presentan con el mismo formato numérico

#### Scenario: Celda sin valor

- **WHEN** un movimiento no tiene valor en `HABER`
- **THEN** la celda queda vacía, sin mostrar texto de error ni un cero espurio

#### Scenario: Las columnas no numéricas no cambian

- **WHEN** se cargan movimientos en `GRID_LIBRO_BANCO`
- **THEN** las columnas no numéricas que siguen en la grilla (`FECHA`, `CONCEPTO_FONDOS`,
  `NRO_COMPROBANTE`, `LEYENDA`, `NRO_CHEQUE`, entre otras) se muestran tal como vienen, sin formato
  numérico

### Requirement: El saldo inicial se muestra con formato monetario completo

El control `txtsaldoinicial` ("Saldo Inicial", `10080806`) SHALL presentar su valor con el formato
monetario estándar de la plataforma, aplicado mediante la clase `jk_Moneda`, y NO SHALL truncar los
decimales. El formulario NO SHALL aplicarle un formateo propio al asignarle el valor.

#### Scenario: Saldo inicial con decimales

- **WHEN** la consulta devuelve un `SALDOINICIAL` con parte decimal
- **THEN** `txtsaldoinicial` muestra el valor completo, con separador de miles y decimales

#### Scenario: Consulta sin resultados

- **WHEN** el operador ejecuta una consulta que no devuelve movimientos
- **THEN** `txtsaldoinicial` queda en `0` y la grilla queda vacía

#### Scenario: El saldo inicial sigue siendo de solo lectura

- **WHEN** el operador intenta editar `txtsaldoinicial`
- **THEN** el control no admite edición
