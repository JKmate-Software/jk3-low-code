# formatos_cartolas_bancos/seleccion-campo-referencia Specification

## Purpose

Que en cada columna de un formato de cartola bancaria solo se pueda elegir un campo de referencia que `PROC_IMPORT_CARTOLA` reconozca, así un formato mal configurado no hace que la importación descarte columnas sin avisar.

## Requirements

### Requirement: Lista cerrada de campos de referencia
La columna `CAMPO_REFERENCIA` de `GRILLA_DETALLE` en `abm/formatos_cartolas_bancos` SHALL ser un desplegable que ofrezca exactamente los nombres de campo que devuelve `PROC_LIST_CAMPOS_REF_CARTOLA`. Son estos 35, los mismos que compara `PROC_IMPORT_CARTOLA`: `COD_CARTOLA_BANCO`, `COD_CARTOLA_IMPORTADA`, `COD_CONCILIACION_BANCARIA`, `FECHA`, `DEBE`, `HABER`, `CONCEPTO`, `NRO_COMPROBANTE`, `NRO_CHEQUE`, `NRO_CUPON`, `COD_INTERNO`, `ESTADO`, `COD_USUARIO`, `FECHA_CREACION`, `CODIGO_BANCO`, `CUENTA_CORRIENTE`, `FOLIO_CARTOLA`, `CODIGO_OFICINA`, `FILLER`, `TIPO_MOVIMIENTO`, `VALOR_DEBE`, `VALOR_HABER`, `SERIAL`, `CODIGO_SUCURSAL`, `NUMERO_FOLIO`, `GLOSA`, `MARCA_DOCUMENTO`, `NUMERO_DOCUMENTO`, `NOMBRE_SUCURSAL`, `CODIGO_GLOSA`, `COD_MOVIMIENTO_BANCO`, `SALDO_INICIAL`, `NRO_CARTOLA`, `CIUDAD`, `SALDO`. No SHALL permitir escribir un valor libre. Sin texto de búsqueda, el desplegable SHALL mostrar los 35 en una lista con scroll, sin quedar limitado a las 12 opciones que devuelve la búsqueda de la grilla de la plataforma. Si se escribe, SHALL filtrar los que contienen ese texto.

#### Scenario: El desplegable muestra los 35 campos con scroll
- **WHEN** el usuario agrega o edita una fila de `GRILLA_DETALLE` y abre el desplegable `CAMPO_REFERENCIA` con la flecha, sin escribir
- **THEN** la lista tiene exactamente los 35 nombres de campo, escritos igual que en `PROC_IMPORT_CARTOLA`, y se puede bajar con scroll hasta `SALDO` y elegir cualquiera (p. ej. `SERIAL`) con un clic

#### Scenario: Escribir filtra la lista
- **WHEN** el usuario escribe `SALDO` en el desplegable `CAMPO_REFERENCIA`
- **THEN** la lista muestra solo `SALDO_INICIAL` y `SALDO`

#### Scenario: No se puede cargar texto libre
- **WHEN** el usuario intenta poner en `CAMPO_REFERENCIA` un valor que no está en la lista (p. ej. `prueba`)
- **THEN** el control no lo acepta: solo deja elegir una opción de la lista o dejarlo vacío

### Requirement: Valor grabado igual al que compara la importación
Al guardar el formato, `DET_FORMATOS_CARTOLAS_BANCOS.CAMPO_REFERENCIA` SHALL quedar con el nombre exacto del campo elegido: en mayúsculas, sin espacios y de 30 caracteres como máximo. Es el mismo literal que compara `PROC_IMPORT_CARTOLA`. Dejar el campo vacío SHALL seguir permitido, como hoy (la columna no es obligatoria), y graba `NULL`.

#### Scenario: Se graba el nombre del campo
- **WHEN** el usuario elige `NRO_COMPROBANTE` en `CAMPO_REFERENCIA` de una fila y guarda el formato
- **THEN** la fila de `DET_FORMATOS_CARTOLAS_BANCOS` queda con `CAMPO_REFERENCIA = 'NRO_COMPROBANTE'`

#### Scenario: Campo vacío
- **WHEN** el usuario deja `CAMPO_REFERENCIA` sin elegir y guarda el formato
- **THEN** la fila queda con `CAMPO_REFERENCIA` en `NULL` y `PROC_IMPORT_CARTOLA` ignora esa columna, igual que hoy

### Requirement: Edición de filas existentes
Al editar un formato ya grabado, el desplegable `CAMPO_REFERENCIA` de cada fila SHALL mostrar seleccionado el valor grabado, siempre que esté en la lista.

#### Scenario: Fila con un valor válido
- **WHEN** el usuario abre un formato cuya fila tiene `CAMPO_REFERENCIA = 'GLOSA'` y edita esa fila
- **THEN** el desplegable muestra `GLOSA` seleccionado

### Requirement: Importación con un formato configurado desde el desplegable
Un formato con todas sus columnas configuradas desde el desplegable `CAMPO_REFERENCIA` SHALL hacer que `PROC_IMPORT_CARTOLA` cargue en la cartola importada cada columna que tenga un campo de referencia asignado.

#### Scenario: La cartola carga las columnas configuradas
- **WHEN** se importa una cartola con un formato cuyas filas tienen `CAMPO_REFERENCIA` elegido desde el desplegable (p. ej. `FECHA`, `CONCEPTO`, `DEBE`, `HABER`)
- **THEN** los movimientos importados en `CARTOLAS_BANCOS` traen cargados los datos de esas columnas, sin ninguna descartada por nombre de campo inválido
