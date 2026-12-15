**Tarea JKmate:** #6924 -- Animación de "traga" al pegar adjunto (Ctrl+V) en detalleTicket/detalleTicketInterno/misTareas

## Why

Hoy, al pegar un adjunto con Ctrl+V en `detalleTicket`, `detalleTicketInterno` y `misTareas`, el
sistema lo precarga silenciosamente: el único indicio de que el pegado funcionó es que el contador
de adjuntos cambia, sin ninguna confirmación visual inmediata. El pedido es puramente de UX: dar
feedback claro y notorio de que el Ctrl+V surtió efecto, con una animación que "trague" la imagen
pegada hacia el contador de adjuntos.

## What Changes

- En los tres formularios, al detectarse un pegado (Ctrl+V) que agrega una imagen como adjunto
  precargado, mostrar un rectángulo temporal con una miniatura de la imagen pegada.
- Animar ese rectángulo desde su posición de aparición hasta la posición del contador de adjuntos,
  siguiendo una trayectoria curva (no una línea recta), achicándose progresivamente hasta
  desaparecer al llegar.
- Sincronizar la animación con la actualización real del contador: el contador debe reflejar el
  nuevo adjunto recién al finalizar (o casi finalizar) la animación, no antes.
- La animación es un efecto puramente visual: no debe introducir esperas artificiales ni demorar el
  guardado/procesamiento real del adjunto.
- Mismo comportamiento en los tres formularios, reutilizando el mecanismo de pegado ya existente
  (`pegar-imagen-portapapeles-comentario`) en cada uno — no se modifica la lógica de detección ni de
  carga del adjunto, solo se le agrega la capa visual.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `detalle_ticket/pegar-imagen-portapapeles-comentario`: agrega el requirement de animación visual
  ("traga") al completar el pegado de una imagen.
- `detalle_ticket_interno/pegar-imagen-portapapeles-comentario`: ídem, para este formulario.
- `misTareas/pegar-imagen-portapapeles-comentario`: ídem, para este formulario.

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/` — JS del evento de paste sobre
    `#textarea-comentario` y su CSS asociado.
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/` — ídem.
  - `JK3-ADA/Forms/170421183-misTareas/eventos/` — JS del evento de paste sobre
    `#textarea-comentario` (modal de detalle de tarea) y su CSS asociado.
- **Tools MCP para el cambio estructural**: ninguna prevista — es una animación agregada dentro del
  JS/CSS del evento de paste ya existente en cada formulario (no agrega controles nuevos). Si al
  implementar resulta necesario un contenedor DOM adicional fijo en el layout, se evaluará con
  `crear_control`/`modificar_control` en ese momento.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — no se usa ningún webservice/browser/reporte adicional, el efecto
  es puramente de UI/DOM (CSS transitions/keyframes), sin llamadas a backend.
