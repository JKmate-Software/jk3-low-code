# misTareas/cierre-automatico-modal-adjuntos Specification

## Purpose

Cierra automáticamente el modal de adjuntar archivo de una tarea apenas el archivo se agrega
correctamente a la grilla de adjuntos staged, para que el usuario no tenga que cerrarlo manualmente
en cada adjunto que sube.

## Requirements

### Requirement: Cierre automático del modal de adjuntar archivo de tarea
Cuando `agregarArchivoDesdeAdjunto()` agrega correctamente al menos un archivo a la grilla de
adjuntos staged (`CONTROL_FORM_17042422`), el sistema SHALL ocultar el modal
`#modal-adjuntar-archivos-tarea` automáticamente, sin requerir que el usuario lo cierre a mano. El
cierre ocurre al confirmarse el agregado a la grilla, no al confirmarse la subida/guardado real
posterior (`cargarArchivo()` / `SET_ARCHIVO_ASIGNACION`, disparado recién al enviar el mensaje).

#### Scenario: Agregar un adjunto de tarea válido
- **WHEN** el usuario selecciona o suelta un archivo con extensión permitida en
  `#modal-adjuntar-archivos-tarea` y `agregarArchivoDesdeAdjunto()` lo agrega a la grilla de staging
- **THEN** el sistema oculta `#modal-adjuntar-archivos-tarea` automáticamente

#### Scenario: Ningún archivo del lote pasa la validación de extensión
- **WHEN** el usuario selecciona uno o más archivos y todos caen en `erroresExtension` (ninguno se
  agrega a la grilla)
- **THEN** el sistema muestra el `BSAlert` de formato incompatible existente y
  `#modal-adjuntar-archivos-tarea` permanece visible, sin cerrarse
