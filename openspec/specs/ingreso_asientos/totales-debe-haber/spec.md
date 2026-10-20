# totales-debe-haber Specification

## Purpose

Garantiza que Total Debe, Total Haber y Diferencia del formulario `ingreso_asientos` se calculen
siempre desde las filas de `GRILLA_DET_ASIENTOS`, redondeados a 2 decimales y coherentes entre sí,
y que la validación de asiento balanceado use ese mismo cálculo. Los importes de la grilla se
interpretan, validan y muestran según el formato numérico de la empresa.

## Requirements

### Requirement: Totales calculados desde las filas de la grilla y redondeados a 2 decimales
El formulario SHALL calcular Total Debe y Total Haber como la suma de `DEBE` y `HABER` de todas las
filas no eliminadas de `GRILLA_DET_ASIENTOS` (salteando filas `undefined`), interpretando cada importe
según el formato de la empresa (`D_SEPARADOR_DECIMAL`, `D_SEPARADOR_MILES`). Un importe vacío o no
interpretable SHALL contar como 0. La suma SHALL redondearse a 2 decimales. Diferencia SHALL ser Total Debe − Total Haber, ya redondeados, redondeada
a 2 decimales. Los tres valores SHALL escribirse sin formato por código en `txtValorDebe`,
`txtValorHaber` y `txtDiferencia`, y esos controles SHALL tener `CLASE` `jk_Moneda`.

#### Scenario: Asiento balanceado muestra Diferencia 0
- **WHEN** se abre un asiento cuyas filas de `GRILLA_DET_ASIENTOS` suman 5.610.921,22 en `DEBE`
  (5.073.039,48 + 265.621,27 + 971,57 + 147.069,92 + 124.218,98) y 5.610.921,22 en `HABER`
- **THEN** `txtValorDebe` y `txtValorHaber` muestran 5.610.921,22 y `txtDiferencia` muestra 0,
  sin decimales de coma flotante (nunca `0.313225746154785` ni `9.3e-10`)

#### Scenario: Asiento desbalanceado muestra la diferencia real redondeada
- **WHEN** las filas suman 1.000,10 en `DEBE` y 1.000,00 en `HABER`
- **THEN** `txtDiferencia` muestra 0,10 (dos decimales) y coincide con `txtValorDebe` − `txtValorHaber`

#### Scenario: Alta sin filas
- **WHEN** se abre el alta de un asiento y `FuncionesGrillas.data("GRILLA_DET_ASIENTOS").filas` es
  `[undefined]`
- **THEN** no hay error de JS y los tres controles quedan en 0

### Requirement: Recalculo ante cada cambio de importe o de filas
Los totales SHALL recalcularse al cargar el asiento (`completarGrillaDetAsientos`), al cambiar un
importe en la columna DEBE (`CONTROL_GRID_100202295_4_CHANGE`) o HABER
(`CONTROL_GRID_100202295_5_CHANGE`), tomando el valor recién ingresado en la fila editada, y al
borrar una fila (`GRILLA_DET_ASIENTOS_DESPUESBORRARFILAFORM`). `GRILLA_DET_ASIENTOS_ONPINTARCELDA` NO
SHALL recalcular ni escribir los totales.

#### Scenario: Cambio de importe en Debe
- **WHEN** el usuario cambia el `DEBE` de una fila de 100 a 150,25 (con `HABER` en 0)
- **THEN** `txtValorDebe` aumenta en 50,25 y `txtDiferencia` refleja el nuevo Total Debe − Total
  Haber, sin esperar a guardar la fila

#### Scenario: Borrado de una fila
- **WHEN** el usuario borra una fila con `HABER` 200
- **THEN** `txtValorHaber` disminuye en 200 y `txtDiferencia` se actualiza

#### Scenario: Repintado de la grilla no altera los totales
- **WHEN** `GRILLA_DET_ASIENTOS` se repinta (por ejemplo, al agregar una fila)
- **THEN** `ONPINTARCELDA` devuelve el valor de cada celda (`return valor;`) y no escribe en
  `txtValorDebe`, `txtValorHaber` ni `txtDiferencia`

### Requirement: Validación de asiento balanceado con el mismo cálculo
`FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD` SHALL recalcular la diferencia desde las
filas de `GRILLA_DET_ASIENTOS` con el mismo cálculo redondeado a 2 decimales, sin parsear el texto
de `txtDiferencia`. Si la diferencia redondeada es distinta de 0, SHALL mostrar "El asiento no se
encuentra balanceado." con `BSAlert` y devolver `false`. Si es 0, la validación SHALL seguir con
`PROC_VALIDAR_FECHA_ASIENTO` igual que hoy.

#### Scenario: Asiento balanceado con importes que en coma flotante no restan exactamente 0
- **WHEN** se guarda un asiento cuyas filas suman lo mismo en `DEBE` y `HABER` a 2 decimales, pero la
  resta en coma flotante da un residuo (por ejemplo, `9.3e-10`)
- **THEN** la validación de balance pasa y el guardado sigue con `PROC_VALIDAR_FECHA_ASIENTO`

#### Scenario: Asiento desbalanceado no se guarda
- **WHEN** se guarda un asiento con Total Debe 1.000,10 y Total Haber 1.000,00
- **THEN** se muestra "El asiento no se encuentra balanceado." y `FORM_ONBEFOREINSERTRECORD` (o
  `FORM_ONBEFOREUPDATERECORD`) devuelve `false`

### Requirement: Importes de la grilla se envían en formato numérico al guardar
Al guardar el asiento (`FORM_ONBEFOREINSERTRECORD` en alta, `FORM_ONBEFOREUPDATERECORD` en
modificación), antes de validar el balance, el formulario SHALL convertir `DEBE` y `HABER` de cada
fila no eliminada de `GRILLA_DET_ASIENTOS` a formato numérico de máquina (punto decimal, sin
separador de miles, 2 decimales), interpretándolos según `D_SEPARADOR_DECIMAL` y
`D_SEPARADOR_MILES` de la empresa, de modo que `DET_ASIENTOS` reciba valores convertibles a
`NUMERIC(18,2)`.

#### Scenario: Importe tipeado con el formato de una empresa con coma decimal
- **WHEN** en una empresa con `D_SEPARADOR_DECIMAL = ","` y `D_SEPARADOR_MILES = "."` el usuario
  carga `5.073.039,48` en DEBE de un ítem y guarda
- **THEN** la fila de `DET_ASIENTOS` queda grabada con `DEBE = 5073039.48`

#### Scenario: Filas cargadas desde la base sin modificar
- **WHEN** el asiento se abre con filas cuyos importes vienen de la base en formato de máquina (por
  ejemplo `"124218.98"`) y se guarda sin tocarlos
- **THEN** esos importes se graban con el mismo valor numérico que tenían

### Requirement: Importe no interpretable bloquea el guardado
Si un `DEBE` o `HABER` de una fila no eliminada no es interpretable según el formato de la empresa,
`FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` SHALL devolver `false` sin llamar a
`PROC_VALIDAR_FECHA_ASIENTO` ni guardar, y SHALL mostrar con `BSAlert` un mensaje que indique el
ítem, la columna, el valor ingresado y un ejemplo del formato esperado. Un importe vacío se
interpreta como 0.

#### Scenario: Separador equivocado para la empresa
- **WHEN** en una empresa con `D_SEPARADOR_DECIMAL = "."` y `D_SEPARADOR_MILES = ","` el usuario
  carga `18,20` en DEBE del ítem 1 y guarda
- **THEN** el guardado se cancela, no se modifica `DET_ASIENTOS` y el mensaje nombra el ítem 1, la
  columna DEBE, el valor `18,20` y el formato esperado (por ejemplo `1,234.56`)

#### Scenario: Texto no numérico
- **WHEN** el usuario carga `abc` en HABER de un ítem y guarda
- **THEN** el guardado se cancela con el mensaje de importe inválido para ese ítem y columna

### Requirement: Grilla muestra los importes con el formato de la empresa
`GRILLA_DET_ASIENTOS_ONPINTARCELDA` SHALL mostrar las columnas `DEBE` y `HABER` con el separador
decimal, el separador de miles y la cantidad de decimales (`D_CANT_DECIMALES`) de la empresa. Un
valor no interpretable SHALL mostrarse tal como se tipeó.

#### Scenario: Visualización en empresa con coma decimal
- **WHEN** en DESARROLLO se abre un asiento con un ítem cuyo `DEBE` en base es `5073039.48`
- **THEN** la celda DEBE de ese ítem muestra `5.073.039,48`

#### Scenario: Visualización en empresa con punto decimal
- **WHEN** en una empresa con `D_SEPARADOR_DECIMAL = "."` se abre un asiento con un ítem cuyo `HABER`
  en base es `184.5`
- **THEN** la celda HABER de ese ítem muestra `184.50`
