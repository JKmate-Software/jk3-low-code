# Spec Delta

## ADDED Requirements

### Requirement: Líneas sin fecha ignoradas
En un formato con columna `FECHA`, una línea leída sin fecha (fila de totales, nota al pie) SHALL no
grabarse en `SEMI_CARTOLAS_BANCOS` / `CARTOLAS_BANCOS` ni sumar en los totales, y SHALL contarse en
`LINEAS_SIN_FECHA` de `PROC_IMPORT_CARTOLA` y de `PROC_LIST_VISTA_PREVIA_CARTOLA`. En un formato sin
columna `FECHA` las líneas se leen como antes.

#### Scenario: Totales al pie del archivo
- **WHEN** se importa un archivo cuyas dos últimas líneas solo tienen importes (sin fecha) con un
  formato que tiene columna `FECHA`
- **THEN** `PROC_IMPORT_CARTOLA` devuelve `RESULTADO = 1`, `LINEAS` sin contar esas dos líneas,
  `LINEAS_SIN_FECHA = 2`, y los totales no incluyen sus importes

#### Scenario: Formato sin columna de fecha
- **WHEN** se importa con un formato que no tiene columna `FECHA`
- **THEN** todas las líneas se graban como antes y `LINEAS_SIN_FECHA = 0`

### Requirement: Líneas sin fecha informadas
La vista previa y el mensaje de importación SHALL informar cuántas líneas sin fecha se ignoraron; si
ninguna línea tiene fecha, la vista previa SHALL devolver `RESULTADO = 0` con un mensaje que pida
revisar la columna de la fecha y las líneas de encabezado del formato.

#### Scenario: Aviso en la vista previa
- **WHEN** la vista previa (`btnVistaPrevia`) lee un archivo con 2 líneas sin fecha
- **THEN** `GRILLA_VISTA_PREVIA` no las muestra y el resumen `resumenCartolaTexto` dice que se
  ignorarán 2 líneas sin fecha (totales o notas)

#### Scenario: Ninguna línea con fecha
- **WHEN** el formato apunta la fecha a una columna vacía en todo el archivo
- **THEN** `PROC_LIST_VISTA_PREVIA_CARTOLA` devuelve `RESULTADO = 0` con "Con este formato ninguna
  línea del archivo tiene fecha (...)" y la pantalla lo muestra con `BSAlert`

#### Scenario: Mensaje final
- **WHEN** termina la importación con `LINEAS_SIN_FECHA > 0`
- **THEN** el mensaje de `ejecutarImportacion` agrega cuántas líneas sin fecha no se importaron
