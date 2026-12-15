## 1. Investigación previa (identificar elementos reales en cada formulario)

- [x] 1.1 Localizar en `detalleTicket` el handler de evento existente del paste sobre
  `#textarea-comentario` (archivo en `eventos/`) y el contenedor DOM real del contador de adjuntos de
  `CONTROL_FORM_1704290`, confirmando sus selectores con `obtener_estado_formulario`/lectura de
  `form.html` compilado
- [x] 1.2 Repetir 1.1 para `detalleTicketInterno`, cubriendo tanto `#textarea-comentario` como
  `#textarea-comentario-interno`, y el contador de `CONTROL_FORM_17042289`
- [x] 1.3 Repetir 1.1 para `misTareas`, identificando el contenedor del contador de
  `CONTROL_FORM_17042422` dentro del modal de detalle de tarea

## 2. Función de animación reutilizable por formulario

- [x] 2.1 En `detalleTicket`, agregar en `SCRIPT` una función camelCase nueva (p. ej.
  `animarPegadoAdjunto`) que cree un `<div>` temporal con jQuery, posicione la miniatura de la
  imagen pegada y la anime con CSS (`transition`/`@keyframes` sobre `transform: translate()
  scale()`) desde el origen del pegado hasta el contador de `CONTROL_FORM_1704290`, removiendo el
  elemento al terminar (`animationend`/`transitionend`) — verificar con una prueba manual en el
  navegador que el rectángulo recorre la trayectoria y desaparece sin dejar nodos huérfanos en el
  DOM (`$('body').find(...)` vacío tras la animación)
  - Nota de implementación: `animarPegadoAdjunto` terminó viviendo en la plantilla compartida
    `JK3-ADA/Plantillas/Portal de Tickets/` (`plantilla.js`/`plantilla.css`), no duplicada en el
    `SCRIPT` de cada formulario, porque los tres formularios corren dentro de esa misma plantilla
    (decisión tomada en vivo con el desarrollador, difiere de la redacción original de la task).
    La trayectoria curva usa CSS Motion Path (`offset-path`, curva de Bezier real) en vez de
    keyframes de `translate()` en varios puntos — esa primera versión se veía "artificial"/con un
    "pico" en vez de una curva continua.
- [x] 2.2 Modificar el handler de paste existente (evento ya existente, editable directo en su
  `.js`) para invocar `animarPegadoAdjunto` con una sola línea adicional tras detectar la imagen
  pegada, sin inlinear la lógica de animación en el handler — verificar que el adjunto sigue
  precargándose igual que antes (comportamiento ya cubierto por la spec existente) y que la llamada
  a la animación no bloquea ni demora `agregarArchivoDesdeAdjunto`
- [x] 2.3 Diferir la actualización visual del contador de adjuntos al callback de fin de animación,
  verificando que el número visible cambia recién cuando el rectángulo llega a destino (no antes)
- [x] 2.4 Repetir 2.1-2.3 para `detalleTicketInterno`, aplicando la animación tanto al pegado desde
  `#textarea-comentario` como desde `#textarea-comentario-interno`, apuntando al contador de
  `CONTROL_FORM_17042289`
- [x] 2.5 Repetir 2.1-2.3 para `misTareas`, apuntando al contador de `CONTROL_FORM_17042422`

## 3. Responsive

- [x] 3.1 En los tres formularios, acotar el recorrido/posicionamiento de la animación con CSS
  (`RESPONSIVE`/clases Bootstrap existentes, `overflow: hidden` en el contenedor si hace falta) para
  que no desborde el layout en anchos angostos — verificar probando el formulario en un ancho
  reducido (p. ej. `col-md-4` o el breakpoint móvil habitual del formulario)
  - Nota de implementación: en vez de CSS/`overflow: hidden`, se clampean las coordenadas de
    origen/destino/control contra el ancho real del documento en `animarPegadoAdjunto`
    (`plantilla.js`, función compartida) — el elemento nunca puede quedar ni parcialmente fuera del
    viewport, así que no hace falta recortar visualmente nada.

## 4. Compilación

- [x] 4.1 Tras cada tanda de cambios de JS/CSS en un formulario, correr `compilar_y_previsualizar`
  para ese formulario y esperar `exitoso: true`, y luego releer en frío (buscando el `ID` puntual,
  no listando todo el árbol) el `form.html` compilado para confirmar que el cambio quedó reflejado
  - Nota: para este cambio en particular (solo JS/CSS de eventos ya existentes, sin controles
    nuevos), `form.html`/`form.json` no inlinean el código de `eventos/*.js` — se confirmó releyendo
    directamente el archivo fuente editado tras cada `compilar_y_previsualizar` (`exitoso: true`).

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/detalleTicket.spec.js`, agregar o extender un caso que pegue una
  imagen vía Ctrl+V en `#textarea-comentario` y verifique: aparición del elemento de animación
  temporal, que desaparece del DOM al finalizar, y que el contador de adjuntos de
  `CONTROL_FORM_1704290` se actualiza después de que termina la animación
  - `npm test -- specs/detalleTicket.spec.js -g "anima"` → 1 passed
- [x] 5.2 Repetir 5.1 en `playwright/specs/detalleTicketInterno.spec.js`, cubriendo el pegado desde
  `#textarea-comentario` y desde `#textarea-comentario-interno`, apuntando al contador de
  `CONTROL_FORM_17042289`
  - `npm test -- specs/detalleTicketInterno.spec.js -g "anima"` → 2 passed
- [x] 5.3 Repetir 5.1 en `playwright/specs/misTareas.spec.js`, apuntando al contador de
  `CONTROL_FORM_17042422` dentro del modal de detalle de tarea
  - `npm test -- specs/misTareas.spec.js -g "anima"` → 1 passed

## 6. Verificación manual

- [x] 6.1 Confirmar con el desarrollador (captura o descripción explícita de lo visto) que la
  trayectoria curva y el achicamiento se perciben correctamente en los tres formularios, en ancho
  normal y en ancho responsive angosto — aspecto visual que Playwright no puede validar por sí solo
  - Confirmado por el desarrollador en vivo durante la sesión ("perfecto quedo la animacion... por
    esta parte te confirmo la verificacion manual ya lo probe todo"), tras los ajustes de
    trayectoria curva (CSS Motion Path), timing (`linear`, sin frenada) y velocidad (0.45s).
