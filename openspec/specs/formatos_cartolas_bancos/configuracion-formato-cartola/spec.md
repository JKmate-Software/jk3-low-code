# formatos_cartolas_bancos/configuracion-formato-cartola Specification

## Purpose

Define cómo se configura un formato de cartola bancaria en `abm/formatos_cartolas_bancos`: el
vocabulario de destinos y del débito/crédito (en el idioma del banco), qué se completa solo y qué se
valida antes de guardar, para que un formato mal configurado no llegue a la importación.

## Requirements

### Requirement: Destinos de columna con descripción en el idioma del banco
El combo `CAMPO_REFERENCIA` de `GRILLA_DETALLE` SHALL mostrar cada destino con una descripción, tomada de `PROC_LIST_CAMPOS_REF_CARTOLA`. `DEBE` SHALL describirse como débito/cargo del banco (sale dinero de la cuenta) y `HABER` como crédito/abono del banco (entra dinero). En `DET_FORMATOS_CARTOLAS_BANCOS.CAMPO_REFERENCIA` se sigue guardando el código, sin cambios.

#### Scenario: El usuario elige el destino de la columna de débitos
- **WHEN** el usuario abre el combo `CAMPO_REFERENCIA` de una fila de `GRILLA_DETALLE`
- **THEN** ve la opción `DEBE` con una descripción que dice que es el débito o cargo del banco
- **AND** al elegirla se guarda `DEBE` en `CAMPO_REFERENCIA`

#### Scenario: La búsqueda encuentra por descripción
- **WHEN** el usuario escribe "operación" en el combo `CAMPO_REFERENCIA`
- **THEN** aparece `COD_MOVIMIENTO_BANCO`, cuya descripción indica que es el Nº de operación que se usa para conciliar

### Requirement: Solo se ofrecen destinos con efecto
`PROC_LIST_CAMPOS_REF_CARTOLA` SHALL dejar de listar `COD_CARTOLA_BANCO`, `COD_CARTOLA_IMPORTADA`, `COD_CONCILIACION_BANCARIA`, `ESTADO`, `COD_USUARIO`, `FECHA_CREACION`, `VALOR_DEBE`, `VALOR_HABER` y `NRO_CARTOLA`. Los formatos ya guardados con alguno de esos valores SHALL seguir abriéndose sin error.

#### Scenario: Campo técnico fuera de la lista
- **WHEN** el usuario busca `ESTADO` en el combo `CAMPO_REFERENCIA`
- **THEN** no aparece ninguna opción

#### Scenario: Formato existente con un destino retirado
- **WHEN** se abre un formato cuyo detalle tiene `CAMPO_REFERENCIA = 'NRO_CARTOLA'`
- **THEN** el formulario lo muestra sin error
- **AND** `PROC_VAL_FORMATO_CARTOLA` lo señala como destino inválido al intentar guardar

### Requirement: Tipo de dato completado según el destino
Al elegir un destino en `CAMPO_REFERENCIA`, el formulario SHALL completar `TIPO_DATO` de esa misma fila con el tipo que devuelve `PROC_LIST_CAMPOS_REF_CARTOLA`: `FECHA` → Fecha; `DEBE`, `HABER`, `SALDO` y `SALDO_INICIAL` → Numérico; `CODIGO_SUCURSAL` y `COD_INTERNO` → Entero; el resto → Caracter.

#### Scenario: Elegir FECHA completa el tipo
- **WHEN** el usuario elige `FECHA` en `CAMPO_REFERENCIA` de la fila 3
- **THEN** `TIPO_DATO` de la fila 3 queda en Fecha
- **AND** se habilitan Formato Fecha y Separador Fecha de esa fila, y se deshabilitan los separadores numéricos de esa misma fila

#### Scenario: Elegir HABER completa el tipo
- **WHEN** el usuario elige `HABER` en `CAMPO_REFERENCIA`
- **THEN** `TIPO_DATO` de esa fila queda en Numérico

### Requirement: Columnas sin efecto ocultas
`GRILLA_DETALLE` SHALL ocultar `DESDE_CARACTER`, `HASTA_CARACTER`, `USA_MULTIPLICADOR` y `MULTIPLICADOR`, que `PROC_IMPORT_CARTOLA` no usa. Sus valores guardados no se modifican.

#### Scenario: Grilla sin columnas inútiles
- **WHEN** el usuario abre un formato en `abm/formatos_cartolas_bancos`
- **THEN** `GRILLA_DETALLE` no muestra Desde Caracter, Hasta Caracter, Usa Multiplicador ni Multiplicador

### Requirement: Rótulos explícitos del débito y el crédito
El formulario SHALL rotular en el idioma del banco:
- `NUMERO_COLUMNA` como la columna del archivo (1 = primera).
- `CAMPO_REFERENCIA_NEGATIVO` como un desplegable que solo ofrece `DEBE` (débito) y `HABER` (crédito), con el rótulo "si el importe viene negativo, tratarlo como".
- `VALOR_HABER` como el código que usa el banco para los débitos y `VALOR_DEBE` como el código para los créditos.

#### Scenario: Importe con signo
- **WHEN** el usuario configura una sola columna de importe con `CAMPO_REFERENCIA = 'HABER'`
- **THEN** puede elegir `DEBE` en `CAMPO_REFERENCIA_NEGATIVO` desde un desplegable rotulado "si el importe viene negativo, tratarlo como"

#### Scenario: Códigos de tipo de movimiento
- **WHEN** el usuario carga la fila `TIPO_MOVIMIENTO`
- **THEN** ve `VALOR_HABER` rotulado como código de débito y `VALOR_DEBE` como código de crédito

### Requirement: Formato de fecha con ejemplo
El combo `FORMATO_FECHA` SHALL listar cada orden (`DMA`, `DAM`, `MDA`, `MAD`, `ADM`, `AMD`) con un ejemplo de fecha, tomado de `PROC_LIST_FMT_FECHA_CARTOLA`, y SHALL seguir guardando el código de tres letras.

#### Scenario: Elegir el orden de la fecha
- **WHEN** el usuario abre el combo `FORMATO_FECHA`
- **THEN** ve, por ejemplo, `DMA` con el ejemplo 05/01/2026
- **AND** al elegirlo se guarda `DMA`

### Requirement: Validación del formato antes de guardar
`FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD` SHALL enviar la cabecera y todas las filas de `GRILLA_DETALLE` en una sola llamada a `PROC_VAL_FORMATO_CARTOLA` y SHALL cancelar el guardado si devuelve `RESULTADO = 0`. En ese caso SHALL mostrar con `BSAlert` todos los problemas juntos, indicando la fila de cada uno.

#### Scenario: Formato válido
- **WHEN** el usuario guarda un formato con banco, separador, una fila `FECHA` con separador de fecha y una fila `DEBE` y otra `HABER` con separador decimal, en columnas distintas
- **THEN** `PROC_VAL_FORMATO_CARTOLA` devuelve `RESULTADO = 1` y el formato se guarda

#### Scenario: Varios errores a la vez
- **WHEN** el usuario guarda un formato sin banco, con dos filas en la columna 4 y con la fila `FECHA` sin separador de fecha
- **THEN** el guardado se cancela
- **AND** un solo `BSAlert` lista los tres problemas, indicando la fila de cada uno

#### Scenario: Falla la llamada de validación
- **WHEN** el webservice `PROC_VAL_FORMATO_CARTOLA` falla
- **THEN** el guardado se cancela y se muestra el error con `BSAlert`

### Requirement: Reglas de cabecera
`PROC_VAL_FORMATO_CARTOLA` SHALL rechazar un formato sin `COD_BANCO` o sin `CARACTER_SEPARADOR`. En el formulario, Banco y Carácter Separador SHALL estar marcados como obligatorios.

#### Scenario: Sin separador
- **WHEN** el usuario guarda un formato con `CARACTER_SEPARADOR` vacío
- **THEN** el guardado se cancela con un mensaje que pide el separador de columnas

### Requirement: Reglas de columnas
`PROC_VAL_FORMATO_CARTOLA` SHALL exigir al menos una fila; en cada una, `NUMERO_COLUMNA` (entero ≥ 1 y sin repetir) y un `CAMPO_REFERENCIA` de la lista vigente, una sola vez por formato. SHALL exigir una fila `FECHA` con `SEPARADOR_FECHA`, y al menos una fila `DEBE` o `HABER`, cada una con `SEPARADOR_DECIMAL`.

#### Scenario: Columna repetida
- **WHEN** dos filas tienen `NUMERO_COLUMNA = 4`
- **THEN** el guardado se cancela indicando que la columna 4 está repetida

#### Scenario: Sin fecha
- **WHEN** ninguna fila tiene `CAMPO_REFERENCIA = 'FECHA'`
- **THEN** el guardado se cancela indicando que falta la columna de fecha

#### Scenario: Importe sin separador decimal
- **WHEN** la fila `DEBE` tiene `SEPARADOR_DECIMAL` vacío
- **THEN** el guardado se cancela indicando que esa fila necesita el separador decimal

### Requirement: Reglas del importe con signo y del importe con columna de tipo
`PROC_VAL_FORMATO_CARTOLA` SHALL aceptar `CAMPO_REFERENCIA_NEGATIVO` solo en una fila `DEBE` o `HABER`, con el valor opuesto al de esa fila. Si hay una fila `TIPO_MOVIMIENTO`, SHALL exigir que el importe esté en una única fila `HABER` (sin fila `DEBE`) y que `TIPO_MOVIMIENTO` tenga `VALOR_HABER` (código de débito) y `VALOR_DEBE` (código de crédito) cargados y distintos.

#### Scenario: Importe más tipo mal configurado
- **WHEN** el formato tiene una fila `TIPO_MOVIMIENTO` y la columna de importe configurada como `DEBE`
- **THEN** el guardado se cancela indicando que en ese caso el importe se configura como crédito (`HABER`) y la columna de tipo marca cuáles son débitos

#### Scenario: Negativo en una fila que no es importe
- **WHEN** la fila `CONCEPTO` tiene `CAMPO_REFERENCIA_NEGATIVO = 'DEBE'`
- **THEN** el guardado se cancela indicando que esa opción solo aplica a la columna de importe

### Requirement: Columna del archivo propuesta al agregar fila
Al agregar una fila a `GRILLA_DETALLE`, `GRILLA_DETALLE_ANTESAGREGARFILAFORM` SHALL proponer `NUMERO_COLUMNA` igual al número de la nueva fila. El usuario lo puede cambiar.

#### Scenario: Nueva fila
- **WHEN** el formato tiene 3 filas y el usuario agrega otra
- **THEN** la nueva fila trae `ORDEN = 4` y `NUMERO_COLUMNA = 4`

### Requirement: Ayuda en pantalla de los casos de importe
El formulario SHALL mostrar una ayuda con los 3 casos de importe y un ejemplo de configuración de cada uno:
- Dos columnas: débito y crédito.
- Una columna con signo.
- Importe más columna de tipo.

#### Scenario: Consultar la ayuda
- **WHEN** el usuario abre `abm/formatos_cartolas_bancos`
- **THEN** ve la ayuda con los 3 casos y qué destino corresponde a cada columna del archivo
