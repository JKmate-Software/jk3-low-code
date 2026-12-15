# Spec Delta

## Purpose

Define cómo `abm/ImportarCartola` lee la cartola de un banco con un formato configurado, la muestra
en una vista previa y la graba en el período elegido, para que los movimientos lleguen completos y en
la columna correcta a la conciliación.

## ADDED Requirements

### Requirement: Cada celda ocupa su columna aunque esté vacía
`PRV_LEER_LINEAS_CARTOLA` SHALL contar una celda vacía como una columna más del archivo, de modo que
las celdas siguientes de la línea se lean con el `NUMERO_COLUMNA` que les corresponde en
`DET_FORMATOS_CARTOLAS_BANCOS`.

#### Scenario: Cargo vacío y abono cargado
- **WHEN** el formato tiene `DEBE` en la columna 4 y `HABER` en la 5, y la línea es
  `05/01/2026;Transf.;123;;150000;1150000`
- **THEN** el movimiento se lee con crédito (abono) 150.000 y débito 0
- **AND** 1.150.000 no se toma como importe

### Requirement: Códigos de tipo de movimiento desde su fila
`PRV_LEER_LINEAS_CARTOLA` SHALL tomar los códigos de débito (`VALOR_HABER`) y crédito (`VALOR_DEBE`)
de la fila del formato con `CAMPO_REFERENCIA = 'TIPO_MOVIMIENTO'`. Si esa fila no los tiene, SHALL
tomarlos de cualquier otra fila del formato (formatos configurados antes de este cambio).

#### Scenario: Códigos solo en la fila de tipo
- **WHEN** el formato tiene una columna de importe `HABER`, una `TIPO_MOVIMIENTO` con código de débito
  `C` y crédito `A`, y la línea trae el tipo `C`
- **THEN** el movimiento se lee como débito (cargo) del banco

### Requirement: Datos de cada línea independientes
`PRV_LEER_LINEAS_CARTOLA` SHALL empezar cada línea sin valores de la anterior, incluida la fecha, y
SHALL ignorar los destinos técnicos retirados de `PROC_LIST_CAMPOS_REF_CARTOLA` (`COD_CARTOLA_BANCO`,
`COD_CARTOLA_IMPORTADA`, `COD_CONCILIACION_BANCARIA`, `ESTADO`, `COD_USUARIO`, `FECHA_CREACION`,
`VALOR_DEBE`, `VALOR_HABER`, `NRO_CARTOLA`).

#### Scenario: Formato viejo con un destino técnico
- **WHEN** un formato tiene una columna mapeada a `COD_CARTOLA_IMPORTADA`
- **THEN** esa columna se ignora y todas las líneas de la importación quedan con el mismo número de
  importación

### Requirement: Importación con resultado informado
`PROC_IMPORT_CARTOLA` SHALL mantener sus parámetros de entrada, grabar las líneas leídas por
`PRV_LEER_LINEAS_CARTOLA` en `SEMI_CARTOLAS_BANCOS` y `CARTOLAS_BANCOS` del período, reemplazando la
cartola anterior, y devolver `RESULTADO = 1` con `LINEAS`, `TOTAL_DEBE` y `TOTAL_HABER` grabados.

#### Scenario: Importación correcta
- **WHEN** el usuario importa un archivo de 40 movimientos en un período abierto sin conciliaciones
- **THEN** `PROC_IMPORT_CARTOLA` devuelve `RESULTADO = 1` y `LINEAS = 40`
- **AND** la pantalla informa los 40 movimientos y los totales de débitos y créditos

### Requirement: Período conciliado o cerrado
`PROC_IMPORT_CARTOLA` SHALL devolver `RESULTADO = 0` con un `MENSAJE_ERROR` que lo explique, sin
borrar ni grabar nada, si el período tiene movimientos de la cartola ya conciliados
(`CARTOLAS_BANCOS_DET_CONCILIA`) o si está cerrado (`FECHA_CIERRE` cargada).

#### Scenario: Reimportar en un período ya conciliado
- **WHEN** el usuario importa en un período que tiene movimientos conciliados
- **THEN** no se graba nada y `BSAlert` muestra que el período ya tiene una cartola conciliada

### Requirement: Descripciones largas
`PROC_IMPORT_CARTOLA` SHALL grabar en `CARTOLAS_BANCOS.GLOSA` los primeros 20 caracteres de la glosa
del archivo o, si no viene, de la descripción, sin abortar la importación por descripciones largas.

#### Scenario: Descripción de 60 caracteres
- **WHEN** una línea trae la descripción "Transferencia recibida de cliente por pago de factura 1234"
- **THEN** la importación termina bien, `CONCEPTO` guarda el texto completo y `GLOSA` sus primeros
  20 caracteres

### Requirement: Datos completos en la cartola
`PROC_IMPORT_CARTOLA` SHALL copiar a `CARTOLAS_BANCOS` todos los datos leídos que la tabla admite,
además de los que ya copiaba: `NRO_COMPROBANTE`, `NRO_CHEQUE`, `NRO_CUPON`, `COD_INTERNO`,
`FOLIO_CARTOLA`, `CODIGO_OFICINA`, `FILLER`, `MARCA_DOCUMENTO`, `NUMERO_DOCUMENTO`,
`NOMBRE_SUCURSAL`, `CODIGO_GLOSA`, `SALDO_INICIAL`, `CIUDAD` y `SALDO`.

#### Scenario: Número de documento hasta la conciliación
- **WHEN** el formato mapea una columna a `NUMERO_DOCUMENTO`
- **THEN** ese valor queda en `CARTOLAS_BANCOS.NUMERO_DOCUMENTO`

### Requirement: Vista previa sin grabar
`PROC_LIST_VISTA_PREVIA_CARTOLA` SHALL leer el archivo con el formato, sin grabar nada, y devolver
las primeras 20 líneas (número de línea, fecha, descripción, débito, crédito, Nº de operación y si
está fuera del período) y, en cada fila, el total de líneas, de débitos y de créditos, la cantidad de
líneas fuera del período y si el banco del formato es distinto del de la cuenta del período.

#### Scenario: Probar un formato
- **WHEN** el usuario elige cuenta, período, formato y archivo y pulsa "Vista previa"
- **THEN** la grilla `GRILLA_VISTA_PREVIA` muestra las primeras líneas con fecha, descripción,
  débito y crédito
- **AND** el resumen muestra el total de líneas y de débitos y créditos

#### Scenario: Archivo que el formato no puede leer
- **WHEN** una celda de importe no se puede convertir a número con el formato elegido
- **THEN** la vista previa no graba nada y `BSAlert` muestra el error de lectura

### Requirement: Avisos antes de importar
Al pulsar "Importar", el formulario SHALL pedir confirmación si hay líneas con fecha fuera del período
del extracto o si el banco del formato no es el de la cuenta, indicando cuántas líneas o la diferencia
de banco. Sin confirmación, no SHALL importar.

#### Scenario: Movimientos fuera del período
- **WHEN** 3 líneas del archivo tienen fecha fuera del extracto del período
- **THEN** antes de importar se pregunta si continuar indicando las 3 líneas
- **AND** al confirmar se importan todas

### Requirement: Archivo leído con su codificación
El formulario SHALL leer el archivo como UTF-8 si es válido y, si no, como Windows-1252, sin BOM, y
SHALL reescribir las fechas `AAAA-MM-DD[ hh:mm:ss]` y `DD/MM/AAAA` a `D/M/AAAA` (comportamiento
actual) separando las celdas con el `CARACTER_SEPARADOR` del formato.

#### Scenario: Archivo UTF-8 con acentos
- **WHEN** el archivo está en UTF-8 y trae la descripción "Depósito"
- **THEN** se graba "Depósito" sin caracteres deformados

### Requirement: Importar exige formato
Si no hay formato elegido y el cliente no usa los lectores antiguos por banco (sin `PRJ_PROMED` ni
`PRJ_AMSA`), "Importar" SHALL pedir que se elija el formato del banco en vez de no hacer nada.

#### Scenario: Importar sin formato
- **WHEN** el usuario pulsa "Importar" sin elegir formato
- **THEN** `BSAlert` pide elegir el formato del banco
