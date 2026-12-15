## 1. Layout de la plantilla compartida

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`, fijar `html, body { height: 100%;
      overflow: hidden; }` (o equivalente) para que el documento deje de generar su propio scroll
      vertical, y verificar releyendo el archivo que la regla quedó aplicada sin romper otras reglas
      existentes sobre `html`/`body` (líneas ~20-21, ~29-41, ~309-312, ~1534-1541, ~2047).
- [x] 1.2 Ajustar `.contenido` (línea ~2317) para que sea el contenedor de scroll vertical: alto
      explícito calculado a partir del alto real de `.top-bar` (76px, línea ~2205-2209, más cualquier
      borde/padding) y `overflow-y: auto`, reemplazando el actual `min-height: calc(100vh - 83px)` por
      el modelo de alto fijo + scroll interno descrito en `design.md` - Decisions.
- [x] 1.3 Confirmar que `#wrapper` y la columna flex que contiene `.top-bar` + `.contenido` (líneas
      ~10-108 de `plantilla.html`) no necesitan cambios de altura explícitos adicionales para que el
      nuevo esquema de scroll funcione (p.ej. que no queden con `height` implícito atado al body).
- [x] 1.4 Revisar que overlays con `position: fixed` referidos al viewport (`#spinner`,
      `#spinner-grilla`, modales Bootstrap) sigan funcionando igual tras los cambios de 1.1/1.2 (riesgo
      anotado en `design.md` - Risks / Trade-offs).

## 2. Verificación

- [x] 2.1 Confirmar con el desarrollador si la Plantilla "Portal de Tickets" requiere algún paso de
      publicación/compilación propio (análogo a `compilar_y_previsualizar` de un formulario) para que
      los cambios de `plantilla.css`/`plantilla.html` tomen efecto en los formularios que la usan, y
      ejecutarlo si corresponde antes de pasar a la verificación visual.
      Confirmado por el desarrollador (2026-10-15): no hace falta ningún paso, los cambios toman
      efecto directo.
- [x] 2.2 Verificación manual (con captura) en al menos 2-3 formularios distintos que usan la
      plantilla "Portal de Tickets" (por ejemplo `misTareas`, `misTicketsInterno`, `detalle_ticket`):
      confirmar que la scrollbar vertical nativa arranca debajo de `.top-bar` y no la atraviesa, en
      cualquier posición de scroll, y que no aparece una segunda scrollbar ni contenido recortado
      respecto del comportamiento previo. Requiere confirmación explícita del desarrollador.
      Confirmado por el desarrollador (2026-10-15): verificó y funciona correctamente.
- [x] 2.3 Testing automatizado (Playwright): agregar o actualizar un spec en `playwright/specs/`
      (ej. `playwright/specs/portal-scroll-topbar.spec.js`) que, sobre un formulario representativo de
      la plantilla "Portal de Tickets" con contenido suficiente para generar scroll, verifique que el
      elemento con scroll vertical real es `.contenido` (o el contenedor final elegido en 1.2) y no
      `html`/`body` (por ejemplo, comparando `scrollHeight` vs `clientHeight` de `document.body` vs
      `.contenido`), y que `.top-bar` permanece con su posición/alto esperados tras hacer scroll.
