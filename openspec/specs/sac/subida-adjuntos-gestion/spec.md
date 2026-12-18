# subida-adjuntos-gestion Specification

## Purpose

Subir archivos adjuntos a una gestión desde las solapas Nuevo ingreso y Actualizar Gestión del SAC
(`100384960-sac`), avisando al asistente si un archivo no se pudo subir o grabar, para que ningún
adjunto se pierda sin aviso.

## Requirements

### Requirement: Subida del archivo elegido
Al elegir un archivo en `inputFileToLoad` (Nuevo ingreso) o `inputFileToLoadAct` (Actualizar
Gestión), el formulario SHALL enviarlo al método `recibirarchivobase64` del controlador `archivos` de
la Web API con `WebapiJKMT.llamada`, a la carpeta `jkmtweb3`, y SHALL agregar una fila a la grilla
`GRIDADJINI` o `GRIDADJACT` con `RUTA` (la URL devuelta), `RUTAREAL` (la ruta devuelta) y la
observación cargada en `txtObsAdjIni`/`txtObsAdjAct`.

#### Scenario: Subida correcta
- **WHEN** el asistente elige un archivo en `inputFileToLoadAct` y la Web API responde con la URL y
  la ruta del archivo
- **THEN** el archivo aparece en `GRIDADJACT` con su observación y el selector de archivo queda vacío

#### Scenario: La subida falla
- **WHEN** la llamada a `recibirarchivobase64` devuelve error o una respuesta sin URL
- **THEN** el asistente ve un `BSAlert` que dice que el archivo no se pudo subir, con el detalle del
  error, y el archivo no se agrega a la grilla

#### Scenario: Selector sin archivo
- **WHEN** el evento de cambio de `inputFileToLoad`/`inputFileToLoadAct` se dispara sin archivo
  elegido
- **THEN** no se llama a la Web API ni se muestra ningún error

### Requirement: No grabar mientras se sube un archivo
Mientras una subida está en curso, el formulario SHALL mostrar la pantalla de cargando (`spinner`) y
SHALL impedir grabar la gestión con `btnGrabarIni` o `btnActualizarAct`.

#### Scenario: Grabar con una subida en curso
- **WHEN** el asistente hace clic en `btnActualizarAct` antes de que termine la subida de un archivo
- **THEN** ve un `BSAlert` que le pide esperar a que termine la subida y la gestión no se graba

### Requirement: Grabación de los adjuntos de una actualización
Al grabarse OK una actualización con `GuardarTicketSac` en `CONTROL_FORM_10008120_CLICK`, el
formulario SHALL grabar cada fila de `GRIDADJACT` en `ARCHIVOS_ADJUNTOS_SAC` con
`Insertar_Archivo_SAC_Recl` y el `COD_MENSAJE_CLIENTE` devuelto, y SHALL encolar las notificaciones
de inicio y de cierre recién cuando terminaron todas esas grabaciones, con o sin error.

#### Scenario: Actualización con adjuntos
- **WHEN** el asistente graba una actualización con dos archivos en `GRIDADJACT`
- **THEN** quedan dos filas en `ARCHIVOS_ADJUNTOS_SAC` con el `COD_MENSAJE_CLIENTE` de la
  actualización, ambas con `RUTA` y `RUTA_REAL` cargadas
- **AND** `PROC_PROGRAMAR_NOTIF_CIERRE_REC` y `PROC_PROGRAMAR_NOTIF_INICIO_REC` se llaman después de
  esas dos grabaciones

#### Scenario: Falla la grabación de un adjunto
- **WHEN** `Insertar_Archivo_SAC_Recl` falla o devuelve `RESULTADO` distinto de 1 para un archivo
- **THEN** el asistente ve un `BSAlert` con el archivo que no se grabó, la actualización queda
  grabada y las notificaciones se encolan igual con los adjuntos que sí se grabaron

#### Scenario: Actualización sin adjuntos
- **WHEN** `GRIDADJACT` está vacía
- **THEN** la actualización se graba y las notificaciones se encolan como hasta ahora
