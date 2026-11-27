# Spec Delta

## MODIFIED Requirements

### Requirement: Líneas sin fecha ignoradas
En un formato con columna `FECHA`, una línea leída sin fecha válida (fila de totales, nota al pie)
SHALL no grabarse en `SEMI_CARTOLAS_BANCOS` / `CARTOLAS_BANCOS` ni sumar en los totales, y SHALL
contarse en `LINEAS_SIN_FECHA` de `PROC_IMPORT_CARTOLA` y de `PROC_LIST_VISTA_PREVIA_CARTOLA`. Toda
línea posterior a la última con fecha válida SHALL ignorarse sin leer sus demás celdas, tenga texto,
importes o ambos. En un formato sin columna `FECHA` las líneas se leen como antes.

#### Scenario: Totales al pie del archivo
- **WHEN** se importa un archivo cuyas dos últimas líneas solo tienen importes (sin fecha) con un
  formato que tiene columna `FECHA`
- **THEN** `PROC_IMPORT_CARTOLA` devuelve `RESULTADO = 1`, `LINEAS` sin contar esas dos líneas,
  `LINEAS_SIN_FECHA = 2`, y los totales no incluyen sus importes

#### Scenario: Pie con texto en la celda de fecha y en una celda de importe
- **WHEN** después de la última línea con fecha el archivo trae "Total de movimientos:" en la celda de
  la fecha y la palabra "Total" en una celda de importe
- **THEN** la vista previa y la importación no fallan, esas líneas no se graban y se cuentan en
  `LINEAS_SIN_FECHA`

#### Scenario: Formato sin columna de fecha
- **WHEN** se importa con un formato que no tiene columna `FECHA`
- **THEN** todas las líneas se graban como antes y `LINEAS_SIN_FECHA = 0`

## ADDED Requirements

### Requirement: Fecha con hora
La celda de fecha SHALL leerse usando solo la parte anterior al primer espacio, de modo que una fecha
con hora ("02/11/2026 00:00:00") se interprete como la fecha, sin error de longitud.

#### Scenario: Fecha con hora
- **WHEN** la columna de fecha trae "02/11/2026 00:00:00" y el formato es `DMA` con separador `/`
- **THEN** la línea se lee con fecha 02/11/2026 y se graba normalmente

### Requirement: Fecha inválida entre datos
Una celda de fecha no vacía e inválida SHALL cortar la lectura cuando hay líneas con fecha válida
después de ella, con un mensaje que indique el número de línea y el valor, sin grabar nada. Una celda
de fecha vacía SHALL seguir ignorándose.

#### Scenario: Fecha inválida en medio del detalle
- **WHEN** la línea 57 tiene "xx/yy" en la celda de fecha y las líneas 58 en adelante tienen fechas
  válidas
- **THEN** la vista previa y la importación informan "Línea 57: la fecha "xx/yy" no tiene el formato
  del archivo" y no se graba ninguna línea

#### Scenario: Celda de fecha vacía en medio del detalle
- **WHEN** una línea entre datos válidos tiene la celda de fecha vacía
- **THEN** se ignora y se cuenta en `LINEAS_SIN_FECHA`, sin error
