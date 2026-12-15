# importes-formato-empresa Specification

## Purpose

Garantiza que los importes DEBE/HABER del detalle de `abm/asientos_modulos` se interpreten, validen y
muestren según el formato numérico configurado para la empresa, y que lleguen a `DET_ASIENTOS_MODULOS`
como valores numéricos válidos.

## Requirements

### Requirement: Importes del detalle se envían en formato numérico al guardar
Al guardar el asiento (`FORM_ONBEFOREUPDATERECORD` en modificación, `FORM_ONBEFOREINSERTRECORD` en
alta), el sistema SHALL convertir DEBE y HABER de cada fila no eliminada de la grilla
`CONTROL_FORM_5541` a formato numérico de máquina (punto decimal, sin separador de miles, 2 decimales),
interpretándolos según `D_SEPARADOR_DECIMAL` y `D_SEPARADOR_MILES` de la empresa, de modo que
`SIS_INSORUPDJK3_REGISTRO` reciba valores convertibles a `NUMERIC(18,2)`.

#### Scenario: Importe tipeado con el formato de una empresa con coma decimal
- **WHEN** en una empresa con `D_SEPARADOR_DECIMAL = ","` y `D_SEPARADOR_MILES = "."` el usuario carga
  `1.234,50` en DEBE de un ítem y guarda
- **THEN** la fila de `DET_ASIENTOS_MODULOS` queda grabada con `DEBE = 1234.50`

#### Scenario: Importe tipeado con el formato de una empresa con punto decimal
- **WHEN** en una empresa con `D_SEPARADOR_DECIMAL = "."` y `D_SEPARADOR_MILES = ","` (Tepic) el usuario
  carga `1,234.50` en HABER de un ítem y guarda
- **THEN** la fila de `DET_ASIENTOS_MODULOS` queda grabada con `HABER = 1234.50`

#### Scenario: Filas cargadas desde la base sin modificar
- **WHEN** el asiento se abre con filas cuyos importes vienen de la base en formato de máquina (por
  ejemplo `"184.5000"`) y se guarda sin tocarlos
- **THEN** esos importes se graban con el mismo valor numérico que tenían

### Requirement: Importe no interpretable bloquea el guardado
Si un DEBE o HABER de una fila no eliminada no es interpretable según el formato de la empresa, el
sistema SHALL cancelar el guardado (el evento `FORM_ONBEFOREUPDATERECORD` / `FORM_ONBEFOREINSERTRECORD`
devuelve `false`) sin invocar `PROC_IMPUTAC_DET_MOD_ASEMI` ni el guardado del ABM, y SHALL mostrar con
`BSAlert` un mensaje que indique el ítem, la columna, el valor ingresado y un ejemplo del formato
esperado. Un importe vacío se interpreta como `0`.

#### Scenario: Coma decimal en empresa con punto decimal
- **WHEN** en Tepic (`D_SEPARADOR_DECIMAL = "."`, `D_SEPARADOR_MILES = ","`) el usuario carga `18,20` en
  DEBE del ítem 1 y guarda
- **THEN** el guardado se cancela, no se modifica `DET_ASIENTOS_MODULOS` y se muestra un mensaje que
  nombra el ítem 1, la columna DEBE, el valor `18,20` y el formato esperado (por ejemplo `1,234.56`)

#### Scenario: Texto no numérico
- **WHEN** el usuario carga `abc` en HABER de un ítem y guarda
- **THEN** el guardado se cancela con el mensaje de importe inválido para ese ítem y columna

### Requirement: Grilla muestra los importes con el formato de la empresa
El sistema SHALL mostrar los valores de las columnas DEBE y HABER de la grilla `CONTROL_FORM_5541`
(evento `CONTROL_FORM_5541_ONPINTARCELDA`) con el separador decimal, el separador de miles y la cantidad
de decimales (`D_CANT_DECIMALES`) de la empresa.

#### Scenario: Visualización en empresa con punto decimal
- **WHEN** en Tepic se abre un asiento con un ítem cuyo DEBE en base es `184.5`
- **THEN** la celda DEBE de ese ítem muestra `184.50`

#### Scenario: Visualización en empresa con coma decimal
- **WHEN** en DESARROLLO se abre un asiento con un ítem cuyo DEBE en base es `123200`
- **THEN** la celda DEBE de ese ítem muestra `123.200,00`

### Requirement: Totales del detalle coherentes con el formato de la empresa
Los campos `stDebe`, `stHaber` y `stDiferencia` SHALL mostrar la suma de DEBE, la suma de HABER y su
diferencia calculadas solo sobre las filas no eliminadas (`_ESTADO_ != 3`) de `CONTROL_FORM_5541`,
interpretando cada importe con el mismo criterio que el guardado y mostrándolos con el formato de la
empresa. Un importe no interpretable SHALL contarse como `0` en los totales (el guardado lo bloquea por
separado), nunca producir `NaN`.

#### Scenario: Totales sin NaN ante importe inválido
- **WHEN** en Tepic una fila tiene DEBE `18,20` (no interpretable) y las demás importes válidos
- **THEN** Total Debe y Diferencia muestran números con el formato de la empresa, no `NaN`

#### Scenario: Fila eliminada no suma
- **WHEN** el usuario elimina en la grilla una fila con DEBE `100` antes de guardar
- **THEN** Total Debe deja de incluir esos `100`
