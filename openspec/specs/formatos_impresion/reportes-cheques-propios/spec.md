# reportes-cheques-propios Specification

## Purpose

Provee dos formatos de impresión de cheque propio (con número y sin número) como Reportes Web
JK3, dados de alta en `FORMATOS_IMPRESION`, para que puedan asignarse a una chequera y usarse en
el circuito de impresión de cheques de fondos.

## Requirements

### Requirement: Reporte de cheque propio con número
El sistema SHALL exponer un Reporte Web `imprimirChequePropioConNumero` que, dado un
`COD_CHEQUE`, imprime el cheque con el mismo layout que el reporte Delphi
`ReporteFormatoChequesCortes`: beneficiario entre asteriscos, importe protegido con asteriscos (en
cifras y en letras), fecha de emisión en letras, y el talón inferior con concepto e imputación
contable (cuenta, descripción, debe/haber por cada línea de `DET_MOVIMIENTOS_FONDOS` del
movimiento asociado). El número de cheque SHALL imprimirse tanto en el cuerpo superior del cheque
como en el talón inferior.

#### Scenario: Impresión de un cheque con formato "con número"
- **WHEN** se imprime un cheque cuya chequera tiene asignado `COD_FORMATO_IMPRESION` apuntando al
  reporte `imprimirChequePropioConNumero`
- **THEN** el PDF generado muestra el número de cheque en el cuerpo superior y en el talón,
  el beneficiario entre asteriscos, el importe protegido con asteriscos en cifras y en letras, y
  el detalle contable del movimiento asociado en el talón

### Requirement: Reporte de cheque propio sin número
El sistema SHALL exponer un Reporte Web `imprimirChequePropioSinNumero` con el mismo layout que
`imprimirChequePropioConNumero`, salvo que el número de cheque NO SHALL imprimirse en el cuerpo
superior del cheque (por venir preimpreso en el formulario del banco).

#### Scenario: Impresión de un cheque con formato "sin número"
- **WHEN** se imprime un cheque cuya chequera tiene asignado `COD_FORMATO_IMPRESION` apuntando al
  reporte `imprimirChequePropioSinNumero`
- **THEN** el PDF generado no muestra el número de cheque en el cuerpo superior del cheque, pero sí
  reproduce el resto del layout (beneficiario, importe protegido, detalle contable) igual que la
  variante "con número"

### Requirement: Disponibilidad como formato de impresión de chequera
Los dos reportes SHALL estar dados de alta en `FORMATOS_IMPRESION` con `ES_FORMATO_CHEQUE = 1` y
`MODULO_FONDOS = 1`, de forma que `PROC_GET_FORMATOS_IMPRESION` los devuelva junto al resto de los
formatos de cheque disponibles, sin alterar el comportamiento de los formatos ya existentes
(`imprimirChequeVista`, `imprimirChequeDiferido`).

#### Scenario: Los formatos nuevos aparecen en el combo de la chequera
- **WHEN** el ABM de chequeras consulta `PROC_GET_FORMATOS_IMPRESION` para poblar el combo de
  formato de impresión
- **THEN** la lista incluye las dos filas nuevas (`imprimirChequePropioConNumero` e
  `imprimirChequePropioSinNumero`) además de los formatos ya existentes, sin que estos últimos
  cambien de posición, descripción ni comportamiento

#### Scenario: Asignar el formato nuevo a una chequera resuelve al reporte correcto
- **WHEN** una chequera tiene `COD_FORMATO_IMPRESION` apuntando a una de las dos filas nuevas de
  `FORMATOS_IMPRESION`
- **THEN** `PROC_GET_FORMATO_IMP_X_CHEQUERA` devuelve el `NOMBRE_REPORTE_WEB` correspondiente
  (`imprimirChequePropioConNumero` o `imprimirChequePropioSinNumero`) para esa chequera
