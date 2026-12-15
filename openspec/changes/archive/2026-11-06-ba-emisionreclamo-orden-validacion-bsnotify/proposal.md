**Tarea JKmate:** #6672 -- Emisión reclamo: orden de validación al guardar + reemplazo de bsalert por bsnotify

## Why

Al presionar "Guardar" en el formulario de emisión de reclamo, el modal de adjunto pendiente se dispara antes de validar los campos obligatorios, generando un flujo confuso (el usuario confirma el adjunto y recién después se entera de que falta un campo). Además, todos los mensajes de error/confirmación usan `BSAlert` (modal bloqueante, intrusivo) en vez de `BSNotify` (notificación no bloqueante), y el mensaje grabado del reclamo concatena título y descripción en una sola línea sin separador, dificultando su lectura posterior.

## What Changes

- Invertir el orden de `validarparamentrada()`: validar primero todos los campos obligatorios (título, descripción, categoría, cliente, usuario, tipo de sistema) de arriba hacia abajo; solo si el formulario está completo, evaluar `hayAdjuntoPendiente()` y abrir el modal de confirmación de adjunto.
- Reemplazar todas las llamadas a `BSAlert(...)` en `eventos/170421171-FORM_SCRIPTS.js` por `BSNotify(mensaje, "warning")`, preservando la navegación post-guardado (`window.location.href`) que hoy depende del callback `onClose` de `BSAlert` en `guardarProcesoTicketCliente`.
- En `obtenerparametrada(codResultadoReclamo)`, etiquetar la línea de descripción como `Descripcion: ` (análogo a `Titulo: `) para que título y descripción queden en líneas separadas en el mensaje grabado.

## Capabilities

### New Capabilities
- `emisionreclamo/orden-validacion-guardado`: orden de validación de campos obligatorios antes de evaluar el adjunto pendiente al guardar.
- `emisionreclamo/notificaciones-no-bloqueantes`: reemplazo de BSAlert por BSNotify amarillo en todos los mensajes del formulario, preservando la navegación post-guardado.
- `emisionreclamo/mensaje-titulo-descripcion-separado`: formato del mensaje grabado del reclamo, con título y descripción en líneas separadas y etiquetadas.

### Modified Capabilities
(ninguna -- `emisionreclamo` no tiene specs previas archivadas)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421171-emisionreclamo/eventos/170421171-FORM_SCRIPTS.js` (ruta `/abm/emisionreclamo`), evento ya existente -- se edita el `.js` directamente, sin tools MCP de estructura.
- **Tools MCP**: ninguna (no hay cambio de controles/columnas/estructura, solo lógica dentro de un evento ya existente). Igualmente requiere correr `compilar_y_previsualizar` después de editar el `.js`, según protocolo del repo.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- `BSNotify` y `BSAlert` ya son utilidades disponibles en el proyecto, no se agrega ningún webservice/browser/reporte nuevo a `dependencias/dependencias.json`.
