## Purpose

Corrige el flujo de envío del chat del modal de detalle de tarea para permitir adjuntar un archivo
sin exigir texto, validando solo el caso de envío realmente vacío.

## ADDED Requirements

### Requirement: Adjuntar sin texto obligatorio

Al presionar `#BUTTON_ENVIAR` con un adjunto ya seleccionado y `#textarea-comentario` vacío, el
sistema SHALL completar el envío (adjunto vía `SET_ARCHIVO_ASIGNACION`, o el mecanismo que
reemplace al flujo inline de adjuntos) sin mostrar ningún error de validación de texto.

#### Scenario: Enviar solo un adjunto
- **WHEN** el usuario selecciona un archivo para adjuntar y `#textarea-comentario` está vacío, y
  presiona `#BUTTON_ENVIAR`
- **THEN** el adjunto se envía correctamente y no aparece ningún mensaje de error pidiendo texto

### Requirement: Validación de envío vacío

Al presionar `#BUTTON_ENVIAR` sin texto en `#textarea-comentario` y sin ningún adjunto
seleccionado, el sistema SHALL mostrar un `BSNotify()` pidiendo completar texto o adjunto, y no
SHALL ejecutar ningún webservice de inserción.

#### Scenario: Intentar enviar sin texto ni adjunto
- **WHEN** el usuario presiona `#BUTTON_ENVIAR` sin haber escrito texto ni seleccionado un adjunto
- **THEN** se muestra un `BSNotify()` de validación y no se llama a
  `PROC_INSERT_MENSAJES_ASIGNACION` ni a ningún webservice de adjuntos
