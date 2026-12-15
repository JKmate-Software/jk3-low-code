# asiento-rei-redondeo Specification

## Purpose

Garantiza que el asiento R.E.I. (ajuste por inflación) que genera `PROC_INDEXAR_MES` tenga todos sus
importes en 2 decimales y balancee exacto, para que no arrastre diferencias al asiento de cierre.

## Requirements

### Requirement: Renglones del asiento R.E.I. redondeados a 2 decimales
`PROC_INDEXAR_MES` SHALL calcular el ajuste de cada cuenta como `SALDO_CUENTA * INDICE` redondeado a 2
decimales, y SHALL usar ese valor redondeado tanto para grabar `DET_ASIENTOS.DEBE`/`HABER` (con
`GRABA = 1`) como para devolverlo en la columna `AJUSTE` (con `GRABA = 0`). Ningún renglón del asiento
SHALL tener importes con más de 2 decimales significativos.

#### Scenario: Asiento grabado sin terceros decimales
- **WHEN** se ejecuta `PROC_INDEXAR_MES` con `GRABA = 1` para un mes con cuentas a ajustar y se genera
  el asiento `COD_ASIENTO = <nuevo>`
- **THEN** `SELECT COUNT(*) FROM DET_ASIENTOS WHERE COD_ASIENTO = <nuevo> AND (DEBE <> ROUND(DEBE, 2) OR HABER <> ROUND(HABER, 2))` devuelve 0

#### Scenario: Diferencia con el cálculo anterior acotada al redondeo
- **WHEN** se genera el R.E.I. sobre los mismos datos que con la versión anterior del procedure
- **THEN** cada renglón de cuenta ajustada difiere del importe sin redondear `SALDO_CUENTA * INDICE` en
  a lo sumo 0,005, y las cuentas, leyendas (`COEF. R.E.I. ...`), fecha y descripción
  (`R.E.I. MES: m/aaaa`) del asiento no cambian

#### Scenario: Ajuste que redondea a cero
- **WHEN** el ajuste de una cuenta, redondeado a 2 decimales, da 0
- **THEN** no se graba ni se devuelve un renglón para esa cuenta y el `ITEM` no se incrementa

### Requirement: Contrapartida igual a la suma de los renglones redondeados
`PROC_INDEXAR_MES` SHALL calcular `SALDO_CUENTA_TOTAL`, el importe de la contrapartida en
`INDICES.COD_CUENTA_IMPUTA`, como la suma de los ajustes ya redondeados a 2 decimales, de modo que el
asiento generado balancee exacto.

#### Scenario: Asiento balanceado exacto
- **WHEN** se ejecuta `PROC_INDEXAR_MES` con `GRABA = 1` y se genera el asiento `COD_ASIENTO = <nuevo>`
- **THEN** `SELECT SUM(DEBE) - SUM(HABER) FROM DET_ASIENTOS WHERE COD_ASIENTO = <nuevo>` devuelve 0

#### Scenario: Contrapartida en 2 decimales
- **WHEN** se graba el renglón de contrapartida en `COD_CUENTA_IMPUTA`
- **THEN** su `DEBE` o `HABER` es igual a la suma, con signo, de los renglones de cuentas ajustadas del
  mismo asiento y no tiene más de 2 decimales

### Requirement: Vista previa coincidente con lo grabado
Con `GRABA = 0`, `PROC_INDEXAR_MES` SHALL devolver en `AJUSTE` y `SALDO_CUENTA_TOTAL` los mismos importes
redondeados que grabaría con `GRABA = 1` para los mismos parámetros, sin insertar en `ASIENTOS` ni en
`DET_ASIENTOS`.

#### Scenario: Vista previa redondeada
- **WHEN** se ejecuta `PROC_INDEXAR_MES` con `GRABA = 0` para un mes con cuentas a ajustar
- **THEN** cada fila devuelta tiene `AJUSTE` y `SALDO_CUENTA_TOTAL` con a lo sumo 2 decimales, coinciden
  con los `DEBE`/`HABER` que se grabarían, y no se inserta ningún registro

### Requirement: Firma y validaciones sin cambios
`PROC_INDEXAR_MES` SHALL conservar sus parámetros de entrada (`FECHA`, `COD_DATO_EJERCICIO`,
`COD_EMPRESA`, `GRABA`), sus columnas de salida con sus tipos, y los mensajes de `ERROR` existentes, para
que los webservices `Indexar_Mes` e `Insertar_Indexar_Mes` sigan funcionando sin cambios.

#### Scenario: Validación de asiento existente intacta
- **WHEN** se ejecuta `PROC_INDEXAR_MES` para un mes que ya tiene un asiento con `ES_AJUSTE = 1`
- **THEN** devuelve `ERROR = 'EL ASIENTO DEL MES YA EXISTE'` y no inserta nada, igual que antes

#### Scenario: Consumidores sin cambios
- **WHEN** `abm/correcion_monetaria` o `abm/no_usar_ajustes_monetarios` invocan `Indexar_Mes` /
  `Insertar_Indexar_Mes`
- **THEN** reciben las mismas columnas que antes (incluidas `ERROR` y `COD_ASIENTO`) sin errores de
  ejecución
