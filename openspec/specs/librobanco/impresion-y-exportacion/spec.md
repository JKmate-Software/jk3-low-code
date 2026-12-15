# impresion-y-exportacion Specification

## Purpose

Define cómo el formulario `abm/LibroBanco` identifica el registro sobre el que actúa una impresión,
cómo resuelve qué reporte corresponde a un movimiento de fondo, y con qué nombre se presentan las
salidas que el operador recibe (reporte y archivo exportado).

## Requirements

### Requirement: Las acciones sobre un registro operan sobre la fila realmente seleccionada

Toda acción del formulario que dependa de un registro puntual de la grilla `GRID_LIBRO_BANCO`
(`10080811`) SHALL obtener los datos de la fila seleccionada de manera que las columnas de esa fila
queden efectivamente disponibles. Alcanza a las cuatro acciones existentes: imprimir el movimiento
de fondo ("Ver Mov. Fondo", `10080823`), ver el cheque ("Ver Cheque", `10080865`), abrir el asiento
contable ("Asiento Contable", `10080862`) y armar los parámetros del reporte de movimiento.

Ninguna de esas acciones SHALL fallar por no poder resolver la fila cuando hay una fila
seleccionada.

Los campos que esas acciones necesitan —`COD_MOVIMIENTO_FONDO`, `COD_CHEQUE` y
`COD_ASIENTO_CONTABLE`— SHALL leerse de los datos de la fila tal como los devuelve el webservice de
consulta, con independencia de que la grilla exponga o no una columna para cada uno. La presencia de
una columna visible NO SHALL ser condición para que la acción resuelva su dato (ver
`librobanco/presentacion-de-importes`).

#### Scenario: Hay una fila seleccionada

- **WHEN** el operador selecciona una fila de `GRID_LIBRO_BANCO` y presiona "Ver Mov. Fondo"
- **THEN** la acción lee de esa fila el `COD_MOVIMIENTO_FONDO` correspondiente
- **AND** la impresión se ejecuta con ese código, sin error de resolución de la fila

#### Scenario: No hay ninguna fila seleccionada

- **WHEN** el operador presiona "Ver Mov. Fondo", "Ver Cheque" o "Asiento Contable" sin haber
  seleccionado una fila
- **THEN** el formulario muestra "Debe seleccionar un registro en la grilla." y no ejecuta la acción

#### Scenario: La fila seleccionada no tiene cheque

- **WHEN** el operador selecciona una fila cuyo `COD_CHEQUE` está vacío y presiona "Ver Cheque"
- **THEN** el formulario muestra "La fila seleccionada no cuenta con un Cód. Cheque." y no abre el
  reporte `CR_DatosCheques`

#### Scenario: La fila seleccionada no tiene asiento contable

- **WHEN** el operador selecciona una fila cuyo `COD_ASIENTO_CONTABLE` está vacío y presiona
  "Asiento Contable"
- **THEN** el formulario muestra "La fila seleccionada no cuenta con un asiento contable." y no abre
  el modal `modal_Asiento_Contable`

### Requirement: El reporte del movimiento de fondo se resuelve por el formato del comprobante

Al imprimir el movimiento de fondo de la fila seleccionada, el formulario SHALL resolver qué reporte
corresponde consultando el webservice `PROC_GET_FORMATO_COMPROBANTE` con el `COD_MOVIMIENTO_FONDO`
de esa fila, y SHALL imprimir el reporte indicado en `REPORTE_JK3` con los parámetros que devuelve
`JSON_PARAMETROS`. El formulario NO SHALL asumir un nombre de reporte fijo.

Cuando la respuesta trae `RESULTADO` = `0`, el formulario SHALL mostrar el texto de `MENSAJE_ERROR`
con `BSAlert` y NO SHALL abrir ningún visor de reporte.

#### Scenario: El movimiento tiene un formato configurado

- **WHEN** el operador selecciona un movimiento y presiona "Ver Mov. Fondo"
- **THEN** el formulario consulta `PROC_GET_FORMATO_COMPROBANTE` con ese `COD_MOVIMIENTO_FONDO`
- **AND** abre el reporte cuyo nombre vino en `REPORTE_JK3`, con los parámetros de `JSON_PARAMETROS`

#### Scenario: Dos movimientos con formatos distintos

- **WHEN** el operador imprime un movimiento y después otro cuyo comprobante tiene configurado un
  formato de reporte diferente
- **THEN** cada impresión abre el reporte que le corresponde a su propio movimiento

#### Scenario: El movimiento no tiene formato configurado

- **WHEN** `PROC_GET_FORMATO_COMPROBANTE` responde con `RESULTADO` = `0`
- **THEN** el formulario muestra el `MENSAJE_ERROR` recibido y no abre ningún visor

### Requirement: Las salidas se identifican con el nombre del formulario

El reporte del listado (`CR_LibroBanco`) y el archivo CSV exportado desde "Exportar" (`10080887`)
SHALL identificarse como `Libro Banco`. Ninguna salida SHALL conservar un nombre heredado de otro
formulario.

El CSV se arma a partir de las columnas de `GRID_LIBRO_BANCO`, así que SHALL contener exactamente las
columnas que el operador ve en pantalla — ni más ni menos.

#### Scenario: El operador imprime el listado

- **WHEN** el operador presiona "Imprimir"
- **THEN** el visor del reporte `CR_LibroBanco` se titula "Libro Banco"

#### Scenario: El operador exporta la grilla

- **WHEN** el operador presiona "Exportar"
- **THEN** el archivo CSV generado a partir de `GRID_LIBRO_BANCO` se identifica como "Libro Banco"

#### Scenario: El CSV no trae los códigos internos

- **WHEN** el operador exporta la grilla después de la baja de las nueve columnas de códigos
- **THEN** el archivo CSV no incluye `COD_CUENTA`, `COD_USUARIO`, `COD_MOVIMIENTO_FONDO`,
  `COD_CHEQUE`, `COD_TALONARIO`, `CODIGO_CUENTA_FONDO`, `FECHA_MOV`, `COD_MOVIMIENTO_REVIRTIO` ni
  `COD_ASIENTO_CONTABLE`
- **AND** sí incluye las columnas de negocio que quedaron en pantalla
