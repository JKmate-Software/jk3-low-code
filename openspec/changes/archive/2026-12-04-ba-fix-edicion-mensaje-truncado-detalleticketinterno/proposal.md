**Tarea JKmate:** #6926 -- Fix edicion de mensaje en detalleTicketInterno incluye "Ver mas" y espacios truncados

## Why

En `abm/detalleTicketInterno`, al editar un mensaje del chat de hitos, el textarea de edición carga
el texto leído desde el DOM ya renderizado (Markdown + botón "Ver más") en lugar del texto original
guardado en base. Si el mensaje es largo (aparece colapsado con "Ver más"), el usuario puede guardar
sin notar que el contenido ahora incluye literalmente el texto "Ver más" y espacios de más,
corrompiendo el mensaje persistido.

## What Changes

- Al abrir el modal de edición de un mensaje (`abrirModalControlesMsj`, acción `"editar"`), el
  textarea `#textarea-editar-mensaje` se precarga desde el texto original en crudo ya disponible en
  `window.datosMensajesChat[codMensaje].texto` (poblado en `construirMensaje` a partir de
  `hito.TEXTO_HITO`), en vez de leer `$('#mensaje-{id} .mb-0.small').text()` del DOM renderizado.
- Sin cambios en el mecanismo de truncado/"Ver más" en modo lectura (`verMas`, `evaluarBotonesVerMas`).

## Capabilities

### New Capabilities
- `detalle_ticket_interno/edicion-mensaje-texto-original`: al editar un mensaje del chat de hitos, el
  campo editable debe cargar el texto original completo del mensaje, nunca el texto/HTML renderizado
  (con Markdown, truncado visual o el botón "Ver más").

### Modified Capabilities
_(ninguna — no hay spec existente que ya cubra el contenido inicial del textarea de edición)_

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`,
  función `abrirModalControlesMsj` (línea ~2630-2647, rama `accion === "editar"`).
- **Tools MCP**: ninguna — es edición directa de un evento `.js` ya existente (`FORM_SCRIPTS`), no
  requiere `crear_evento_*` ni cambios de estructura del formulario. Igual se debe correr
  `compilar_y_previsualizar` después de editar, por protocolo del repo.
- **Cambios de BD**: sin cambios de esquema (no hay DDL ni INSERT involucrados).
- **Dependencias nuevas**: ninguna — no se usa ningún webservice/browser/reporte nuevo.
