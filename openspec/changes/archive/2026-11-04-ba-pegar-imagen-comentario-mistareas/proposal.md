**Tarea JKmate:** #6621 -- Pegar imagen en comentario de misTareas y precargarla como adjunto

## Why

Hoy, para adjuntar una captura de pantalla a un comentario de una tarea en `misTareas`, el usuario
tiene que guardarla como archivo aparte y después subirla manualmente abriendo el modal de adjuntos
(`#modal-adjuntar-archivos-tarea`) y seleccionando el archivo. Es un flujo lento para un caso muy
común (pegar una captura reciente desde el portapapeles).

## What Changes

- Al pegar (Ctrl+V) contenido en `#textarea-comentario` que incluya una imagen desde el
  portapapeles, se detecta el evento `paste`, se abre automáticamente `#modal-adjuntar-archivos-tarea`
  y la imagen se agrega a la grilla de adjuntos "precargados" (`CONTROL_FORM_17042422`), reutilizando
  el mismo mecanismo que ya usa la carga manual (`agregarArchivoDesdeAdjunto`).
- Si lo pegado es texto normal (sin imagen), el comportamiento de `#textarea-comentario` no cambia.
- No se modifica el flujo de carga manual existente (`#INPUT_ADJ`/`#BTN_AGREGAR_AD`).

## Capabilities

### New Capabilities
- `misTareas/pegar-imagen-portapapeles-comentario`: detectar una imagen pegada en el textarea de
  comentario de una tarea y precargarla como adjunto igual que la carga manual.

### Modified Capabilities
(ninguna — no cambia el comportamiento ya especificado de `misTareas/modal-adjuntos-detalle-tarea`
ni de `misTareas/adjuntar-sin-texto-chat-detalle`, solo se agrega un disparador adicional que
reutiliza ese mismo flujo)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (nueva función de manejo de `paste` + registro del listener sobre `#textarea-comentario`, llamando
  a la función existente `agregarArchivoDesdeAdjunto`). El registro del listener va en un evento ya
  existente del formulario (`FORM_ONLOAD` o `FORM_SCRIPTS`, a definir en design.md) — se edita
  directamente el `.js`, sin tools MCP de estructura, porque no se crea ningún control ni evento
  nuevo.
- **Tools MCP**: ninguna (no se crean/modifican controles ni eventos nuevos, solo se edita el código
  de eventos ya existentes).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — no se usa ningún webservice/browser/reporte adicional al ya
  declarado (`GET_ARCHIVO_ASIGNACION`/`SET_ARCHIVO_ASIGNACION` no se tocan; el adjunto pegado sigue
  el mismo camino de staging en memoria que ya usa la carga manual, sin llamar a ningún webservice
  nuevo hasta el envío con `BUTTON_ENVIAR`).
- Tras los cambios, corresponde `compilar_y_previsualizar` por protocolo del formulario aunque sean
  solo ediciones de `.js` de eventos existentes.
