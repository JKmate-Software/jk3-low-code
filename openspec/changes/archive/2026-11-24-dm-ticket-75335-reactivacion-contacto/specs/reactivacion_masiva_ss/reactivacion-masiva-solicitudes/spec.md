## MODIFIED Requirements

### Requirement: Carga del archivo por contrato y tipo de identificación
El formulario `abm/reactivacion_masiva_ss` SHALL pedir el contrato (`COD_CONTRATO_SS`, SELECT AJAX con el dataset
`PROC_GET_CONTRATOS_MASIVO_IMP(@COD_USUARIO)`), el tipo de identificación (`TIPO_IDENTIFICACION`: "Cédula" o "Número de
solicitud") y un archivo CSV (`FILECSV`). El CSV MUST tener una sola columna útil: la cédula del titular
(`CLIENTES.NRO_DOCUMENTO`) o el número de solicitud (`CONFIG_CUOTAS_PERIODICAS.COD_CONFIGURACION`); la primera fila es
encabezado y se ignora, igual que en `ImportacionMasivaSS`. El título de `FILECSV` MUST indicar el tamaño máximo
("Archivo CSV (máx. 4 MB)"). Seleccionar el archivo solo limpia el resultado anterior; el análisis se dispara con el
botón `btnImportar` ("Importar archivo"), que MUST llamar a `PROC_IMP_CSV_SEMI_REACT_MASIVA` y mostrar el resultado en
la grilla `GRILLAREACTIVACION`. El análisis MUST NOT ejecutarse si falta configurar alguna de las macros de la
reactivación: `ESTREACORI`, `ESTREACDES` o `CATM_REACM` (categoría de mensaje del contacto, que además MUST existir en
`CAT_MENSAJE`).

#### Scenario: Seleccionar el archivo no lo analiza
- **WHEN** el usuario selecciona un archivo en `FILECSV`
- **THEN** se limpia la grilla y no se llama a ningún webservice hasta presionar `btnImportar`

#### Scenario: Importar sin archivo
- **WHEN** el usuario presiona `btnImportar` sin haber seleccionado un archivo
- **THEN** se muestra un aviso con `BSAlert` y no se llama a ningún webservice

#### Scenario: Falta el contrato o el tipo de identificación
- **WHEN** el usuario presiona `btnImportar` sin haber elegido contrato o tipo de identificación
- **THEN** se muestra un aviso con `BSAlert` y no se llama a ningún webservice

#### Scenario: Archivo de más de 4 MB
- **WHEN** el usuario presiona `btnImportar` con un archivo de más de 4 MB
- **THEN** se muestra un aviso, se vacía `FILECSV` y no se analiza

#### Scenario: Análisis correcto
- **WHEN** el usuario elige contrato, "Cédula", un CSV con encabezado y 3 cédulas, y presiona `btnImportar`
- **THEN** `PROC_IMP_CSV_SEMI_REACT_MASIVA` devuelve `RESULTADO = 1` y un `FILTRO`, y la grilla `GRILLAREACTIVACION`
  muestra 3 filas con el valor cargado, la solicitud encontrada, el titular, el estado actual, la fecha de baja, la
  cantidad de integrantes a reactivar, la cantidad de cuotas a anular y los errores

#### Scenario: Macros sin configurar
- **WHEN** `ESTREACORI` o `ESTREACDES` no tienen valor en `CONFIGURACION_GENERAL`
- **THEN** `PROC_IMP_CSV_SEMI_REACT_MASIVA` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra la macro
  faltante, y el formulario lo muestra sin llenar la grilla

#### Scenario: Categoría de contacto sin configurar al analizar
- **WHEN** `CATM_REACM` no tiene valor en `CONFIGURACION_GENERAL.VALOR_ENTERO`, o su valor no existe en
  `CAT_MENSAJE.COD_CATEGORIA_MENSAJE`
- **THEN** `PROC_IMP_CSV_SEMI_REACT_MASIVA` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra `CATM_REACM`,
  no genera `FILTRO` y el formulario lo muestra sin llenar la grilla

## ADDED Requirements

### Requirement: Registro de cada reactivación como contacto del titular
`PROC_SET_REACTIVACION_MASIVA` SHALL insertar en `MENSAJES_CLIENTES`, dentro de la misma transacción que la
reactivación, una fila por cada solicitud reactivada del lote, con:
- `COD_CLIENTE` = titular de la solicitud (`CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE`);
- `COD_CONFIGURACION` = la solicitud;
- `COD_CATEGORIA_MENSAJE` = valor de la macro `CATM_REACM` (en Plenitud, 2177 "REACTIVACION MASIVA DE CONTRATOS");
- `COD_USUARIO` = el usuario que procesa (`P_COD_USUARIO`);
- `FECHA_HORA` = la fecha y hora del lote (`REACTIVACIONES_SOLICITUDES.FECHA_HORA`);
- `MENSAJE` = `SOLICITUD REACTIVADA DESDE REACTIVACION MASIVA - Lote <COD_REACTIVACION_SOLICITUD> - Contrato
  <COD_CONTRATO_SS> - Archivo <nombre del archivo>`.

Las solicitudes no reactivadas (filas con error) MUST NOT generar contacto. `CAT_MENSAJE` MUST NOT modificarse. Si
`CATM_REACM` está vacía o no existe en `CAT_MENSAJE`, el SP MUST devolver `RESULTADO = 0` con un `MENSAJE_ERROR` que
nombra la macro, sin crear lote ni modificar ninguna solicitud. Si falla el registro de un contacto, el lote entero MUST
volver atrás.

#### Scenario: Lote con solicitudes válidas y con error
- **WHEN** se procesa un lote con 2 solicitudes válidas y 1 fila con error, con `CATM_REACM` = 2177
- **THEN** quedan 2 filas nuevas en `MENSAJES_CLIENTES`, una por solicitud reactivada, a nombre de su titular, con
  `COD_CATEGORIA_MENSAJE = 2177`, el usuario que procesó, la fecha y hora del lote y el mensaje con el lote, el contrato
  y el archivo; la fila con error no genera contacto

#### Scenario: Contacto visible en Contactos del titular
- **WHEN** se reactiva la solicitud 652201 cuyo titular es el cliente X
- **THEN** en Consulta Mostrador Servicios Sociales, solapa Contactos del titular, aparece el contacto con la categoría
  de `CATM_REACM`, el usuario y la fecha y hora de la reactivación

#### Scenario: Categoría de contacto sin configurar al procesar
- **WHEN** se presiona "Procesar" y `CATM_REACM` quedó vacía (o apunta a una categoría inexistente) después del análisis
- **THEN** `PROC_SET_REACTIVACION_MASIVA` devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra `CATM_REACM`, no
  se crea lote en `REACTIVACIONES_SOLICITUDES`, ninguna solicitud cambia y el formulario muestra el mensaje

#### Scenario: Reproceso del mismo filtro
- **WHEN** se vuelve a llamar `PROC_SET_REACTIVACION_MASIVA` con un `FILTRO` ya procesado
- **THEN** devuelve "No hay filas válidas para reactivar" y no se inserta ningún contacto nuevo
