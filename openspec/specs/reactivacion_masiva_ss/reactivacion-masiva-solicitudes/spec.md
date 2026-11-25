# reactivacion-masiva-solicitudes Specification

## Purpose

Permitir reactivar en bloque, desde un archivo plano y dentro de un contrato empresarial, solicitudes de servicio social
dadas de baja junto con los integrantes que salieron con ellas, validando cada fila antes de procesar y dejando un
historial de lo reactivado.

## Requirements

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

### Requirement: Validación de cada fila del archivo
`PRV_VAL_SEMI_REACT_MASIVA` SHALL completar `ERRORES` de cada fila de `SEMI_REACTIVACION_MASIVA` con todos los motivos
que apliquen, y dejarlo vacío solo si la fila se puede reactivar. Un estado es "de baja reactivable" si su código figura en
la macro `ESTREACORI`. Los motivos MUST ser:
- por número de solicitud: la solicitud no existe, o no pertenece al contrato elegido;
- por cédula: ningún titular del contrato tiene esa cédula; la cédula tiene más de una solicitud en estado de baja
  reactivable en el contrato ("hay N solicitudes, cargar por número de solicitud"); la cédula ya tiene una solicitud en un
  estado con `ESTADOS_DEUDAS.ACTIVA = 1` en el contrato;
- en ambos casos: la solicitud no está en un estado de baja reactivable; la solicitud no tiene integrantes cuya
  `FECHA_SALIDA` (fecha) coincida con su `FECHA_BAJA`; alguna cuota del período de baja (sin anular, sin pago ni
  rendición, con `FECHA_BAJA <= FECHA_CUOTA < fecha del día`) tiene factura, comprobante de emisión o de imputación, o
  movimiento de fondos o de traslado; la misma solicitud aparece en una fila anterior del archivo.

#### Scenario: Cédula con una sola solicitud en baja
- **WHEN** la cédula del archivo corresponde al titular de una única solicitud del contrato, en estado 5000, sin otra
  solicitud activa
- **THEN** la fila queda con esa `COD_CONFIGURACION` y `ERRORES` vacío

#### Scenario: Cédula con varias solicitudes en baja
- **WHEN** la cédula tiene 3 solicitudes del contrato en estados 2008 o 5000
- **THEN** la fila queda con `ERRORES` = "Hay 3 solicitudes en baja para esta cédula, cargar por número de solicitud" y
  sin `COD_CONFIGURACION`

#### Scenario: Cédula con una solicitud activa
- **WHEN** la cédula tiene una solicitud en baja y otra en estado 1 en el contrato
- **THEN** la fila queda con un error que indica que ya tiene una solicitud activa en el contrato

#### Scenario: Número de solicitud de otro contrato
- **WHEN** se carga por número de solicitud una `COD_CONFIGURACION` cuyo `COD_CONTRATO_SS` es distinto del elegido
- **THEN** la fila queda con un error que indica que la solicitud no pertenece al contrato

#### Scenario: Solicitud que no está en baja
- **WHEN** la solicitud está en estado 1 (o en un estado que no figura en `ESTREACORI`, p. ej. 2 ANULADO)
- **THEN** la fila queda con un error que indica que la solicitud no está en un estado de baja reactivable

#### Scenario: Solicitud sin integrantes para reactivar
- **WHEN** ningún integrante de la solicitud tiene `FECHA_SALIDA` igual a la `FECHA_BAJA` de la solicitud
- **THEN** la fila queda con un error que indica que no hay integrantes que hayan salido con la solicitud

#### Scenario: Cuota del período de baja con comprobante
- **WHEN** una cuota impaga de la solicitud con `FECHA_CUOTA` entre su `FECHA_BAJA` y la fecha del día tiene
  `NRO_COMPROBANTE_EMISION`
- **THEN** la fila queda con un error que indica que la solicitud tiene cuotas del período de baja con comprobantes y no
  se puede reactivar

#### Scenario: Fila repetida
- **WHEN** dos filas del archivo resuelven a la misma `COD_CONFIGURACION`
- **THEN** la segunda queda con un error de fila repetida y la primera se valida normalmente

### Requirement: Filas con error resaltadas y proceso solo de las válidas
La grilla `GRILLAREACTIVACION` SHALL mostrar con fondo rojo las filas con `ERRORES` no vacío. El botón `btnProcesar`
MUST pedir confirmación indicando cuántas filas se van a reactivar y cuántas se omiten por error, y MUST NOT llamar al
webservice si no hay ninguna fila válida.

#### Scenario: Todas las filas con error
- **WHEN** el usuario presiona `btnProcesar` y todas las filas tienen error
- **THEN** se muestra un aviso y no se llama a `PROC_SET_REACTIVACION_MASIVA`

#### Scenario: Confirmación del proceso
- **WHEN** hay 5 filas válidas y 2 con error y el usuario presiona `btnProcesar`
- **THEN** se pide confirmación indicando 5 a reactivar y 2 omitidas; si el usuario cancela, no se llama a ningún
  webservice

### Requirement: Reactivación de la solicitud y de sus integrantes
`PROC_SET_REACTIVACION_MASIVA` SHALL volver a validar las filas del `FILTRO` (con `PRV_VAL_SEMI_REACT_MASIVA`) y
reactivar, en una sola transacción, solo las que siguen sin error. Por cada solicitud reactivada:
- `CONFIG_CUOTAS_PERIODICAS.COD_ESTADO_DEUDA` MUST quedar con el valor de `ESTREACDES`; `FECHA_BAJA` y
  `COD_USUARIO_BAJA` MUST quedar nulos; `SUSPENDIDO_HASTA` MUST quedar con la fecha del día, salvo que ya tuviera una
  fecha posterior, que se conserva;
- cada integrante de `CONFIG_CUOTA_PER_CLIENTES` cuya `FECHA_SALIDA` (fecha) sea igual a la `FECHA_BAJA` anterior de la
  solicitud MUST quedar con `FECHA_SALIDA`, `COD_MOTIVO_SALIDA`, `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA` nulos;
- los integrantes que salieron en otra fecha MUST NOT modificarse.

El SP devuelve `RESULTADO`, `MENSAJE_ERROR`, el código del lote (`COD_REACTIVACION_SOLICITUD`), la cantidad de
solicitudes y de integrantes reactivados y la cantidad de cuotas anuladas (`CANT_CUOTAS_ANULADAS`), que el formulario
incluye en el aviso final. Las filas reactivadas quedan marcadas como procesadas en la grilla.

#### Scenario: Reactivación de una solicitud con integrantes que salieron en distintas fechas
- **WHEN** se procesa una solicitud en estado 5000 con `FECHA_BAJA` 10/03/2026, un titular con `FECHA_SALIDA`
  10/03/2026 y un hijo con `FECHA_SALIDA` 01/01/2025
- **THEN** la solicitud queda en estado 1, sin `FECHA_BAJA` ni `COD_USUARIO_BAJA`, con `SUSPENDIDO_HASTA` = fecha del día;
  el titular queda sin `FECHA_SALIDA` ni `COD_MOTIVO_SALIDA`; el hijo no cambia

#### Scenario: La solicitud cambió entre el análisis y el proceso
- **WHEN** una fila estaba válida al analizar, pero antes de procesar otra persona reactivó esa solicitud
- **THEN** la fila queda con error al revalidar, no se modifica, y el resto del lote se procesa

#### Scenario: Error durante el proceso
- **WHEN** falla cualquier actualización dentro de `PROC_SET_REACTIVACION_MASIVA`
- **THEN** no queda ninguna solicitud ni integrante modificado del lote y el formulario muestra el `MENSAJE_ERROR`

### Requirement: El período de baja no se cobra
Al reactivar, `PROC_SET_REACTIVACION_MASIVA` SHALL anular con `PROC_ANULAR_CUOTA_PER` (`ANULADO = 1`) cada cuota de la
solicitud sin anular, sin `FECHA_PAGO` ni `FECHA_RENDICION`, con `FECHA_BAJA <= FECHA_CUOTA < fecha de reactivación`.
Las cuotas con `FECHA_CUOTA` igual o posterior a la fecha de reactivación, las pagadas o rendidas y las anteriores a la
baja MUST NOT modificarse. Además, la generación de cuotas (`GENERAR_CUOTAS_PERIODICAS` / `CUOTAS_PERIODICAS_HASTA`)
MUST NOT generar cuotas nuevas por los períodos en que la solicitud estuvo en baja: la primera cuota nueva SHALL ser la del
primer período que empieza en la fecha de reactivación o después.

#### Scenario: Cuotas impagas generadas antes de la baja
- **WHEN** se reactiva el 13/11/2026 una solicitud mensual con `FECHA_BAJA` 01/01/2026 y cuotas impagas generadas de
  enero a diciembre de 2026
- **THEN** las cuotas de enero a noviembre quedan con `ANULADO = 1` y la de diciembre sigue vigente

#### Scenario: Reactivación de una solicitud mensual con dos años de baja sin cuotas generadas
- **WHEN** se reactiva hoy una solicitud mensual cuya última cuota cubría hasta hace dos años
- **THEN** no se anula ninguna cuota y la próxima generación no incluye cuotas de esos dos años; la primera cuota nueva
  corresponde al primer período que empieza en la fecha de hoy o después

### Requirement: Historial de cada reactivación
Cada ejecución de `PROC_SET_REACTIVACION_MASIVA` que reactiva al menos una solicitud SHALL registrar:
- una fila en `REACTIVACIONES_SOLICITUDES` con usuario, fecha-hora del servidor, contrato, tipo de identificación, nombre
  del archivo y cantidades reactivadas;
- una fila por solicitud en `REACTIVACIONES_SOL_DETALLES` con la fecha de reactivación (fecha del día) y los valores
  anteriores de `COD_ESTADO_DEUDA`, `FECHA_BAJA`, `COD_USUARIO_BAJA` y `SUSPENDIDO_HASTA`;
- una fila por integrante en `REACTIVACIONES_SOL_INTEGRANTES` con los valores anteriores de `FECHA_SALIDA`,
  `COD_MOTIVO_SALIDA`, `COD_USUARIO_BAJA` y `FECHA_HORA_BAJA`;
- una fila por cuota anulada en `REACTIVACIONES_SOL_CUOTAS` con `COD_CONFIGURACION`, `CUOTA`, `PAGO` y `FECHA_CUOTA`.

#### Scenario: Consulta de lo reactivado
- **WHEN** se procesa un lote con 2 solicitudes y 5 integrantes
- **THEN** existe 1 fila en `REACTIVACIONES_SOLICITUDES`, 2 en `REACTIVACIONES_SOL_DETALLES` y 5 en
  `REACTIVACIONES_SOL_INTEGRANTES` con el mismo `COD_REACTIVACION_SOLICITUD`, y los valores anteriores permiten volver
  cada registro a su estado previo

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
