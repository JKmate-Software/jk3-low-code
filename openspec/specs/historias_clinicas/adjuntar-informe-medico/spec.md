# historias_clinicas/adjuntar-informe-medico Specification

## Purpose

Permitir adjuntar un archivo de estudio o informe médico al paciente desde el modal "Agregar Informe Médico" de `abm/historias_clinicas`, garantizando que el usuario siempre reciba un resultado (éxito o motivo de la falla) y que el indicador de carga nunca quede colgado.

## Requirements

### Requirement: Feedback ante rechazo del archivo por el servidor
Cuando el controlador `archivos/recibirarchivobase64` responde con error o sin `URL`, el formulario SHALL ocultar `#spinnerArchivos`, mostrar con `BSAlert` el mensaje de error devuelto por el servidor (o uno genérico si no viene mensaje) y NO SHALL invocar el webservice `setinsertarchivoinformeshc`.

#### Scenario: Servidor rechaza el tipo de archivo
- **WHEN** el usuario presiona "Agregar Informe Médico" (`CONTROL_FORM_11160718`) y `recibirarchivobase64` responde `codError -999` "Este tipo de archivo no esta soportado..."
- **THEN** `#spinnerArchivos` se oculta, se muestra un `BSAlert` con ese mensaje y no se inserta registro en `ARCHIVOS_INFORMES_H_C`

#### Scenario: Falla de red o del servidor
- **WHEN** la llamada a `recibirarchivobase64` falla (timeout, HTTP 4xx/5xx, request demasiado grande)
- **THEN** `#spinnerArchivos` se oculta y se muestra un `BSAlert` indicando que no se pudo subir el archivo

#### Scenario: Subida exitosa
- **WHEN** `recibirarchivobase64` devuelve `URL` y `RUTA`
- **THEN** se invoca `setinsertarchivoinformeshc` con esos valores como `IN_RUTA` / `IN_RUTA_REAL`, como hasta ahora

### Requirement: Feedback ante rechazo del alta del informe
Cuando `setinsertarchivoinformeshc` devuelve `SALIDA = 1`, el formulario SHALL mostrar `MENSAJE_SALIDA` y ocultar `#spinnerArchivos`.

#### Scenario: SP rechaza el alta
- **WHEN** `setinsertarchivoinformeshc` responde `SALIDA = 1` con un `MENSAJE_SALIDA`
- **THEN** se muestra un `BSAlert` con `MENSAJE_SALIDA` y `#spinnerArchivos` queda oculto

### Requirement: No enviar antes de terminar la lectura del archivo
El formulario SHALL impedir el envío mientras la lectura local del archivo seleccionado en `ARCHIVOINFORME` no haya terminado, avisando al usuario que espere y sin dejar `#spinnerArchivos` visible.

#### Scenario: Click antes de que termine la lectura
- **WHEN** el usuario selecciona un archivo en `ARCHIVOINFORME` y presiona "Agregar Informe Médico" antes de que finalice su lectura
- **THEN** no se llama a `recibirarchivobase64`, se muestra un `BSAlert` pidiendo esperar a que termine de cargarse el archivo y `#spinnerArchivos` queda oculto

#### Scenario: Cambio de archivo
- **WHEN** el usuario reemplaza el archivo seleccionado en `ARCHIVOINFORME` por otro
- **THEN** el contenido del archivo anterior no se envía; solo se envía el nuevo una vez leído completo
