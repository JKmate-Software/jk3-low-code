**Tarea JKmate:** #6918 -- Error al adjuntar archivo en ticket.

## Why

Al pegar (Ctrl+V) una imagen del portapapeles en el textarea de comentario de `misTareas`,
`detalleTicket` y `detalleTicketInterno`, el sistema abre automáticamente el modal de adjuntos
(`#modal-adjuntar-archivos-tarea` / `#modal-adjuntar-archivos`). Esto interrumpe el flujo: el
usuario solo quiere seguir escribiendo su comentario con la imagen ya precargada, no gestionar
adjuntos en un modal aparte. Además, hoy no hay ningún aviso si se pega dos veces una imagen con el
mismo nombre -- se agregan como adjuntos duplicados sin que el usuario se entere.

## What Changes

- Al pegar una imagen en el textarea de comentario, la imagen se sigue agregando como adjunto
  precargado (misma grilla, mismo mecanismo `agregarArchivoDesdeAdjunto`) pero **sin abrir** el
  modal de adjuntos -- el modal permanece cerrado salvo que el usuario lo abra manualmente.
- Antes de agregar la imagen pegada, se compara su nombre original contra los adjuntos ya
  precargados en la grilla. Si ya existe uno con el mismo nombre, se muestra un modal de
  confirmación ("Ya hay un archivo adjunto con el nombre `<nombre>`. ¿Desea subirla igualmente?")
  y solo se agrega si el usuario confirma.
- Alcance: los tres formularios que implementan pegado de imagen por portapapeles --
  `misTareas`, `detalleTicket` y `detalleTicketInterno` (en este último, ambos textareas: comentario
  público y nota interna).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/pegar-imagen-portapapeles-comentario`: pegar ya no abre el modal de adjuntos; se agrega
  confirmación ante nombre duplicado.
- `detalle_ticket/pegar-imagen-portapapeles-comentario`: pegar ya no abre el modal de adjuntos; se
  agrega confirmación ante nombre duplicado.
- `detalle_ticket_interno/pegar-imagen-portapapeles-comentario`: pegar ya no abre el modal de
  adjuntos (en ninguno de los dos textareas); se agrega confirmación ante nombre duplicado.

## Impact

- Código: `manejarPasteComentario` en
  `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`,
  `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` y el evento equivalente
  del formulario `170421176-detalleTicketInterno` (código JS de evento ya existente -- se edita
  directo el `.js`, sin tools MCP de estructura).
- Tools MCP: ninguna -- no se crean/modifican controles ni columnas de grilla, solo lógica de
  eventos ya existentes.
- Cambios de BD: sin cambios de esquema.
- Dependencias: sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
