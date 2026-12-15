## 1. Plantilla "Portal de Tickets": quitar bloqueo de scroll del overlay "caballo"

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, comentar (no borrar, ver
  design.md - Decisión 1) las líneas `addClass("spinner-carga-bloqueando-scroll")` en
  `mostrarSpinnerCarga` y `removeClass("spinner-carga-bloqueando-scroll")` en
  `ocultarSpinnerCarga`, agregando un comentario con fecha + desarrollador y referencia a la tarea
  (`// Tarea JKmate #6312 (2026-10-13, BAUTISTAR): ...`). Verificar releyendo el archivo que ambas
  líneas quedaron comentadas y el resto de cada función intacto.
- [x] 1.2 En el mismo archivo, comentar (misma convención) la línea de guard
  `if ($(this).find('.spinner-carga-bloqueando-scroll').length) return;` dentro del handler
  `$(document).on('mousedown', '.dataTables_wrapper', ...)`. Verificar releyendo el archivo que el
  resto del handler (búsqueda del elemento con overflow, lógica de `mousemove`) sigue intacto.
- [x] 1.3 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`, comentar (misma convención) la
  regla `.spinner-carga-bloqueando-scroll.spinner-carga-bloqueando-scroll.spinner-carga-bloqueando-scroll.spinner-carga-bloqueando-scroll
  { overflow-x: hidden !important; cursor: default !important; }` y su comentario explicativo
  asociado. Verificar releyendo el archivo.

## 2. Plantilla "Portal de Tickets": eliminar el z-index especial del header de grilla

- [x] 2.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`, eliminar el bloque
  `.dataTables_scrollHead, .datagrid thead { position: relative; z-index: 100001; }` junto con su
  comentario explicativo (ver design.md - Decisión 2, este bloque se borra directamente, no se
  comenta). Verificar releyendo el archivo que el bloque ya no existe y que las reglas vecinas
  (`.spinner-carga-grilla-altura-minima`, `.loader-carga-primary`) quedaron intactas.

## 3. Verificación visual

- [x] 3.1 Verificación manual: abrir la vista previa de al menos 2 formularios que usan el overlay
  "caballo" sobre una grilla (ej. `abm/misTicketsInterno` y `abm/dashboardTicketsInterno`, ver
  `proposal.md` - Impact para la lista completa) con `abrir_vista_previa_formulario`, forzar una
  carga de la grilla y confirmar: (a) la grilla scrollea con normalidad (vertical, horizontal y
  drag manual) mientras el overlay/caballo está visible, y (b) el header de la grilla
  (`.dataTables_scrollHead`/`thead` estático) sigue visible por encima del contenido tanto antes
  como después de que DataTables inicializa su propio wrapper de scroll (ver design.md - Risks).
  Pedir confirmación explícita del desarrollador (preferentemente con captura) antes de dar esta
  tarea por cerrada.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Revisar si ya existe cobertura de scroll/drag sobre la grilla en
  `playwright/specs/misTicketsInterno.spec.js` y/o `playwright/specs/dashboardTicketsInterno.spec.js`
  (ambos ya cubren el overlay "caballo" desde `20261008-ba-tickets-loading-component-performance`).
  Si no existe, agregar un caso que verifique que la grilla puede scrollearse (o que el wrapper no
  tiene `overflow-x: hidden` aplicado) mientras `mostrarSpinnerCarga` tiene el overlay visible
  sobre esa grilla. Correr solo estos specs puntuales (no la suite completa) con el toolchain
  externo de `playwright/README.md` y confirmar que pasan.
