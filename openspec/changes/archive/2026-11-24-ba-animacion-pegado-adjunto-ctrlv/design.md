## Context

Los tres formularios (`detalleTicket`, `detalleTicketInterno`, `misTareas`) ya implementan el
mismo mecanismo de pegado de imagen vía Ctrl+V sobre `#textarea-comentario` (y, en
`detalleTicketInterno`, también sobre `#textarea-comentario-interno`)
(capability `pegar-imagen-portapapeles-comentario`), que llama a `agregarArchivoDesdeAdjunto` para
precargar la imagen en su grilla de adjuntos respectiva (`CONTROL_FORM_1704290` en `detalleTicket`,
`CONTROL_FORM_17042289` en `detalleTicketInterno`, `CONTROL_FORM_17042422` en `misTareas`). Este
change solo agrega una capa visual
sobre ese flujo ya existente — ver `proposal.md` para la motivación. El JS de eventos de JK3 exige
jQuery para DOM (prohibido `document.getElementById`/`querySelector`), funciones camelCase
declaradas en `SCRIPT` (los eventos solo las invocan) y prohíbe CDNs externos — la animación debe
resolverse con CSS/jQuery nativo del formulario.

## Goals / Non-Goals

**Goals:**
- Una única función de animación reutilizable por formulario (no triplicar lógica pegada al evento
  de paste existente).
- Reutilizar el contenedor del contador de adjuntos ya presente en cada formulario como punto de
  destino de la animación.
- Mantener el guardado/procesamiento real del adjunto desacoplado del tiempo de la animación (la
  animación nunca bloquea ni retrasa `agregarArchivoDesdeAdjunto`).

**Non-Goals:**
- No se extiende el efecto a drag&drop ni al selector manual de archivos (fuera de alcance según
  `proposal.md`).
- No se cambia el límite de tamaño/tipo de adjuntos permitido.
- No se introduce ninguna librería de animación externa (CDN prohibido) — todo con
  CSS transitions/keyframes + jQuery.

## Decisions

- **Mecanismo de animación**: un `<div>` temporal absolutamente posicionado, creado con jQuery
  (`$('<div>')`), con la miniatura de la imagen pegada como `background-image` o `<img>` interno.
  Se anima con una clase CSS que define `transition`/`@keyframes` sobre `transform: translate(...)
  scale(...)` a lo largo de un path con puntos intermedios (curva aproximada vía keyframes con 2-3
  pasos, no requiere SVG `path`/bezier real) y se remueve del DOM (`$(...).remove()`) al terminar
  (`transitionend`/`animationend`).
  - *Alternativa descartada*: usar una librería JS de animación (GSAP, anime.js) vía CDN — prohibido
    por convención (`jk3-javascript-conventions`, "CDN/librerías externas" prohibido).
- **Encapsulado en función propia**: cada formulario agrega una función camelCase nueva en su
  `SCRIPT` (p. ej. `animarPegadoAdjunto(imgSrc, origenSelector, destinoSelector)`), invocada con una
  sola línea adicional desde el handler de paste ya existente, sin inlinear la lógica de animación
  dentro del handler (consistente con la convención del repo de encapsular lógica nueva en función
  propia).
- **Sincronización con el contador**: la actualización visual del contador de adjuntos se dispara
  en el callback de fin de animación (`animationend`/`transitionend`) en vez de inmediatamente tras
  `agregarArchivoDesdeAdjunto`, para que el contador "salte" justo cuando el rectángulo llega. La
  carga real del adjunto (llamada a grilla/backend) sigue ejecutándose en paralelo sin esperar a la
  animación — solo se difiere el refresco visual del número mostrado.
- **Destino de la animación**: se apunta al contenedor visual existente del contador de adjuntos de
  cada formulario (a identificar exactamente en `tasks.md`/implementación, vía
  `obtener_estado_formulario` o inspección del `form.html` compilado), no se crea un control nuevo
  para esto.

## Risks / Trade-offs

- [Riesgo: la posición del contador de adjuntos varía entre los tres formularios (uno es ticket
  completo, otro es un modal de tarea) y una trayectoria curva fija podría no verse bien en los
  tres] → Mitigación: la curva se define en términos relativos (offset desde el punto de origen al
  punto de destino, calculado en runtime con `.offset()`/`.position()` de jQuery), no con
  coordenadas fijas en píxeles.
- [Riesgo: múltiples pegados rápidos sucesivos podrían superponer animaciones o generar elementos
  `<div>` temporales huérfanos] → Mitigación: cada animación crea y remueve su propio elemento
  independiente (sin estado compartido), y el requirement ya definido en la spec existente
  ("Solo la primera imagen del portapapeles se precarga") limita a una imagen por evento de pegado.
- [Riesgo: en un layout responsive angosto el punto de origen o destino puede quedar fuera de
  viewport] → Mitigación: cubierto explícitamente por el escenario "La animación no desborda el
  layout en anchos responsive" en cada spec modificada; usar `overflow: hidden` en el contenedor
  padre si hiciera falta acotar el recorrido visual.
