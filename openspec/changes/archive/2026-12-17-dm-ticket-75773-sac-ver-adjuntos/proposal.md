**Tarea JKmate:** #7340 -- SAC: corregir y mejorar el boton "Ver" de los archivos adjuntos (Campos de Paz)
**Ticket JKmate:** #75773 -- AUTOGESTION y SAC no permiten ver los archivos adjuntos

## Why

En el SAC (`100384960-sac`) de Campos de Paz, el link "Ver" de las grillas de archivos adjuntos no hace
nada. El adjunto se sube y se graba bien (la captura del ticket muestra la fila con
`Files/attachments/jkmtweb3/72C2…B92E.jpeg`), pero el modal de vista previa `#modAdj` no se abre.

`verAdj` lo abre con `$("#modAdj").modal(true)`. Con Bootstrap 4.3.1 (DESARROLLO) eso muestra el modal,
porque la opción `show` vale `true` por defecto; con Bootstrap 5.3.3 (servidor del cliente,
`jakemate.camposdepaz.com.co:7000`), `Modal.jQueryInterface` crea la instancia y sale sin mostrar nada
cuando el argumento no es un texto. El resto del formulario usa `.modal('show')`
(`finPendientes`, `#MODFINTRA`), que funciona en las dos versiones.

## What Changes

- `verAdj` abre el modal con `.modal('show')`.
- Si la fila no tiene ruta (`""`, `null`, `"null"`, `"undefined"`: hay adjuntos de Autogestión con
  `RUTA` NULL y el `onclick` los convierte en texto), muestra un `BSAlert` y no abre el modal.
- Se comenta la primera declaración de `verAdj` (vacía), que nunca se ejecuta porque la segunda la
  pisa, para que nadie vuelva a leerla como la vigente.
- **Vista previa en el modal** (sumado a pedido del desarrollador): además de imágenes, PDF y TXT se
  previsualizan dentro de `#modAdj` con un `<iframe>`; para otros tipos el modal muestra "Este tipo de
  archivo no tiene vista previa."
- **Botón nuevo "Ver en pestaña nueva"** (`btnVerPes`) en `#modAdj`: abre el archivo en otra pestaña
  (lo que hacía "Descargar").
- **"Descargar" (`btnDesc`) descarga el archivo** con un enlace `download` en lugar de abrirlo.
- Aplica a las cuatro grillas que usan `verAdj`: `gridAdjPen` (Pendientes del cliente), `gridAdjHis`
  (Historial), `gridAdjMisPen` (Mis Pendientes) y `gridAdjMisIng` (Mis Ingresados).

**Fuera de alcance** (relevado en la exploración del ticket, se trata aparte):
- Que el cliente vea en Autogestión las respuestas y adjuntos del SAC: hoy ningún formulario de
  Autogestión lee `ARCHIVOS_ADJUNTOS_SAC` (falta funcionalidad, no es un error).
- `PROC_INSERT_MENSAJE_RECLAMO` pisa `COD_MENSAJE_CLIENTE` en su `FOR ... INTO`, de modo que un
  adjunto de "Actualizar gestión" puede quedar asociado a otro mensaje del mismo reclamo.
- La subida de adjuntos del SAC (`obtenerimagen`) usa `$.ajax` directo y no avisa si falla.
- Las filas de `ARCHIVOS_ADJUNTOS_SAC` con `RUTA` NULL que genera Autogestión y que cuentan en
  "Documentos (n)".
- Revisar otros `.modal(true)` o marcas de Bootstrap 4 en otros formularios del cliente.

## Capabilities

### New Capabilities
- `sac/ver-adjuntos-gestion`: abrir desde el SAC los archivos adjuntos de una gestión con el link
  "Ver" de sus grillas de adjuntos.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/100384960-sac/` (`abm/sac`, "Sistema Atención al Cliente (SAC)"),
  solo el evento de funciones a nivel formulario (`eventos/100384960-FORM_SCRIPTS.js`, `verAdj`).
  Tomado por este change.
- **Controles**: `modificar_control` sobre el HTMLBOX `CONTROL_FORM_10008235` (hijo de `modAdj`) para
  sumar `<iframe id="ifrPrev">` y `<p id="lblSinPrev">`; `crear_control` del BUTTON `btnVerPes` dentro
  de `modAdj` (10038233). Edición del `.js` existente y `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema; no hay scripts.
- **Dependencias**: ninguna nueva.
- **Otros formularios**: `abm/admin_sac` (100384976) también lista adjuntos SAC; no se toca.
