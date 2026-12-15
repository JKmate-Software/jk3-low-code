## ADDED Requirements

### Requirement: Subir un archivo de muestra para proponer el formato
`abm/formatos_cartolas_bancos` SHALL permitir elegir un archivo de muestra del banco en formato Excel
(`.xls` o `.xlsx`), CSV o TXT y analizarlo en el servidor. El tipo de archivo SHALL decidirse por su
contenido, no por la extensión. Un archivo que no es soportado, está vacío o está dañado SHALL
informarse con `BSAlert` y no modificar la pantalla.

#### Scenario: Excel del banco
- **WHEN** el usuario elige un `.xls` de movimientos y pulsa "Analizar archivo"
- **THEN** ve una vista previa con las primeras filas del archivo y el dato asignado a cada columna

#### Scenario: Archivo con extensión engañosa
- **WHEN** el usuario sube un `.csv` que en realidad es una planilla `.xlsx`
- **THEN** el archivo se analiza como Excel

#### Scenario: Archivo no soportado
- **WHEN** el usuario sube un PDF
- **THEN** se muestra un mensaje que indica que el archivo no es Excel ni texto separado
- **AND** la cabecera y la grilla quedan como estaban

### Requirement: Detección de la estructura del archivo
El análisis SHALL detectar el carácter separador de columnas (`;`, `,`, tabulación o `|`) eligiendo el
que da una cantidad constante de columnas por línea, respetando las comillas
(`DELIMITADOR_CADENA`); en un Excel el separador SHALL ser `;`. SHALL detectar cuántas líneas de
encabezado (títulos, datos de la cuenta, nombres de columna) hay que saltar (`CANT_FILAS_EXCLUIR`).

#### Scenario: CSV con comillas y coma
- **WHEN** el archivo tiene columnas separadas por `,` con los textos entre comillas
- **THEN** se propone `CARACTER_SEPARADOR = ,` y las comillas como `DELIMITADOR_CADENA`

#### Scenario: Planilla con títulos antes de la tabla
- **WHEN** el archivo tiene 12 filas de título y datos de cuenta antes de los nombres de columna
- **THEN** se propone `CANT_FILAS_EXCLUIR` de modo que la primera línea leída sea un movimiento

### Requirement: Tipo y formato de cada columna
Para cada columna el análisis SHALL determinar si contiene fechas, números, enteros o texto, mirando
los valores y no solo el encabezado. En fechas SHALL proponer el orden (`DMA`, `MDA`, `AMD`, etc.) y
el `SEPARADOR_FECHA`; cuando un día mayor a 12 lo decide, no hay ambigüedad; si todas las fechas son
ambiguas SHALL proponer `DMA` y avisarlo. En números SHALL proponer `SEPARADOR_DECIMAL` y
`SEPARADOR_MILES` y, si hay importes negativos, `USAR_VALOR_ABSOLUTO` y `CAMPO_REFERENCIA_NEGATIVO`.

#### Scenario: Fecha sin ambigüedad
- **WHEN** una columna tiene valores como 25/01/2026 y 03/02/2026
- **THEN** se propone orden `DMA` y separador `/`, sin aviso

#### Scenario: Fecha ambigua
- **WHEN** todas las fechas de la columna tienen día y mes menores o iguales a 12
- **THEN** se propone `DMA` y se avisa que el orden de la fecha debe verificarse

#### Scenario: Importe con formato argentino
- **WHEN** una columna tiene valores como 1.234,56
- **THEN** se propone `SEPARADOR_DECIMAL = ,` y `SEPARADOR_MILES = .`

### Requirement: Destino de cada columna en el idioma del banco
El análisis SHALL proponer `CAMPO_REFERENCIA` solo con códigos vigentes de
`PROC_LIST_CAMPOS_REF_CARTOLA`, combinando el encabezado (sinónimos en español y portugués) con el
contenido, y respetando la convención del idioma del banco: `DEBE` = débito/cargo, `HABER` =
crédito/abono. SHALL reconocer: una columna de fecha como `FECHA`; la descripción más larga como
`CONCEPTO`; dos columnas de importe excluyentes (una vacía o en cero cuando la otra tiene valor) como
`DEBE` y `HABER`; una sola columna de importe con signo como `HABER` con `CAMPO_REFERENCIA_NEGATIVO`
`DEBE`; una columna con dos códigos cortos (por ejemplo D/C) como `TIPO_MOVIMIENTO` con `VALOR_HABER`
(código de débito) y `VALOR_DEBE` (código de crédito); un saldo corrido como `SALDO`; un número de
operación como `COD_MOVIMIENTO_BANCO`. Una columna que no se reconoce con seguridad SHALL quedar sin
destino y listarse en los avisos; nunca se asigna un destino con baja confianza sin marcarlo.

#### Scenario: Dos columnas de importe
- **WHEN** el archivo tiene columnas "Débito" y "Crédito" que nunca tienen valor a la vez
- **THEN** "Débito" se propone como `DEBE` y "Crédito" como `HABER`

#### Scenario: Importe con signo
- **WHEN** el archivo tiene una sola columna "Importe" con valores positivos y negativos
- **THEN** se propone `HABER` con `CAMPO_REFERENCIA_NEGATIVO = DEBE` y `USAR_VALOR_ABSOLUTO`

#### Scenario: Columna de tipo
- **WHEN** el archivo tiene "Importe" y una columna con los valores D y C
- **THEN** se propone el importe como `HABER` y la otra como `TIPO_MOVIMIENTO` con `VALOR_HABER = D` y `VALOR_DEBE = C`

#### Scenario: Columna dudosa
- **WHEN** una columna de texto corto no se parece a ningún destino
- **THEN** queda sin destino y los avisos la nombran con su número de columna

### Requirement: Vista previa y nivel de seguridad
Antes de aplicar nada, la pantalla SHALL mostrar las primeras filas de datos del archivo, el dato
propuesto para cada columna y un nivel de seguridad (alta, media o baja) con el motivo breve de cada
propuesta, junto con los avisos del análisis.

#### Scenario: Revisión antes de aplicar
- **WHEN** termina el análisis
- **THEN** el usuario ve la tabla de muestra con el destino de cada columna, su nivel de seguridad y los avisos
- **AND** la cabecera y `GRILLA_DETALLE` no cambian hasta que confirme

### Requirement: Aplicar la propuesta sin guardar
Al confirmar, la pantalla SHALL completar `CARACTER_SEPARADOR`, `CANT_FILAS_EXCLUIR`,
`DELIMITADOR_CADENA` y `TIPO_ARCHIVO` y agregar a `GRILLA_DETALLE` una fila por columna con destino,
con `NUMERO_COLUMNA` y los demás campos propuestos. Si `GRILLA_DETALLE` ya tiene filas, SHALL pedir
confirmación para reemplazarlas; si el usuario cancela, no cambia nada. Aplicar NO SHALL guardar el
formato: `FORM_ONBEFOREINSERTRECORD`/`FORM_ONBEFOREUPDATERECORD` siguen validando con
`PROC_VAL_FORMATO_CARTOLA`. El banco y el nombre del formato no se completan.

#### Scenario: Grilla vacía
- **WHEN** el usuario confirma la propuesta con la grilla vacía
- **THEN** la cabecera queda completa y la grilla tiene una fila por cada columna reconocida
- **AND** el usuario puede editar cualquier valor antes de guardar

#### Scenario: Grilla con filas
- **WHEN** el usuario confirma y la grilla ya tiene filas
- **THEN** se pide confirmar el reemplazo de la configuración actual
- **AND** si cancela, la cabecera y la grilla quedan como estaban

#### Scenario: Guardado con la propuesta
- **WHEN** el usuario aplica una propuesta incompleta (sin columna de fecha) e intenta guardar
- **THEN** `PROC_VAL_FORMATO_CARTOLA` cancela el guardado indicando qué falta
