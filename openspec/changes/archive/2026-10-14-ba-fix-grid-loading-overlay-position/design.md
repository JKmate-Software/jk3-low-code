## Context

`resolverContenedorGrilla($contenedor)` (`plantilla.js:1131`) hoy resuelve `$scroll.closest(".row")`
desde `.dataTables_scroll`. En el markup real de DataTables + Bootstrap4
(`.dataTables_wrapper.dt-bootstrap4 > .row:nth-child(1)` header/controles,
`> .row:nth-child(2)` body con scroll, `> .row:nth-child(3)` paginación), `.dataTables_scroll` vive
dentro de `.row:nth-child(2)` -- por lo tanto `closest(".row")` resuelve a ese mismo `.row` de body,
sin subir hasta el `.dataTables_wrapper` que agrupa header + body + paginación. Visualmente es
indistinguible de no resolver nada: el overlay sigue sin cubrir el header.

`mostrarSpinnerCarga` clona el markup de `#spinner-grilla` (`plantilla.html:98`), que trae inline
`position:fixed; width:100%; height:100%; top:0; left:0; z-index:100000`, y le pisa solo
`position`/`display` vía `.css(...)` al clonar -- `width`/`height`/`top`/`left`/`z-index` quedan tal
cual del markup original (gracias a `.spinner-carga-overlay { position: absolute !important; }`). El
centrado del ícono ocurre adentro, con un `div.d-flex.align-items-center.justify-content-center` a
`width:100%; height:100%` -- centrado respecto al contenedor completo, no respecto a la porción
visible cuando ese contenedor es más ancho que el viewport de scroll (grilla con scroll horizontal).

**Ampliación de alcance detectada durante la implementación:** ese `z-index:100000` heredado (ambas
variantes, `#spinner` y `#spinner-grilla`) no tiene ningún override en `plantilla.css` para el
overlay clonado, y es muy superior al z-index de un modal de Bootstrap (`.modal` ~1050) o su
`.modal-backdrop` (~1040, ninguno de los dos tiene override propio en esta plantilla). Si un modal
está abierto sobre el mismo formulario y se dispara el overlay sobre un componente detrás de él,
queda dibujado por encima del modal -- afecta a cualquier uso del overlay compartido, no solo a la
variante "caballo" sobre grillas.

Ver `proposal.md` para la motivación completa y `specs/portal_de_tickets/componente-loading-reutilizable/spec.md`
para el contrato de comportamiento esperado.

## Goals / Non-Goals

**Goals:**
- Cambiar el contenedor que `resolverContenedorGrilla` devuelve para que el overlay cubra
  `.dataTables_wrapper` entero en vez de un `.row` interno.
- Mantener el ícono "caballo" centrado respecto al viewport visible (`.dataTables_scrollBody`/
  `.dataTables_scroll`) incluso cuando el contenedor cubierto es más ancho que ese viewport y el
  usuario scrollea horizontalmente.
- Que el overlay compartido (puntos y "caballo") nunca quede por encima de un modal/backdrop
  abierto.

**Non-Goals:**
- No tocar el bloqueo/desbloqueo de scroll ni el z-index del header de grilla ya resuelto por
  `ba-fix-grid-loading-scroll-zindex` (código ya comentado en `plantilla.js`/`plantilla.css` -- no
  reactivarlo ni volver a tocarlo). Distinto del z-index del overlay respecto a modales, que sí
  entra en este change (ver Decision 3).
- No rediseñar la animación/estética del loader "caballo" en sí (`.loader-caballo`).
- No modificar el overlay de puntos (`#spinner`, variante no-grilla) ni su centrado -- ese caso ya
  cubre contenedores sin scroll horizontal propio.

## Decisions

### 1. `resolverContenedorGrilla` resuelve directo a `.dataTables_wrapper`, sin gatear en `.dataTables_scroll`

**Corregido durante la implementación** (primera versión de esta decisión seguía gateando en
`.dataTables_scroll`, ver más abajo): `resolverContenedorGrilla` pasa a hacer
`$contenedor.find(".dataTables_wrapper")` directo, con fallback a `$contenedor` si no existe
(DataTables aún no inicializó). `.dataTables_wrapper` es la clase que DataTables siempre agrega
como contenedor raíz de header + body + paginación apenas inicializa, sin depender de ninguna
opción de configuración particular.

**Versión descartada en el primer intento:** gatear la resolución en la existencia de
`.dataTables_scroll` (`if (!$contenedor.find(".dataTables_scroll").length) return $contenedor;`,
subiendo desde ahí con `.closest(".dataTables_wrapper")`) -- parecía más seguro por ser el mismo
gate que ya usaba el código anterior a este change, pero resultó ser el bug real: `.dataTables_scroll`
solo lo crea DataTables cuando su opción nativa `scrollX`/`scrollY` está habilitada, y el scroll
horizontal de esta plantilla lo da en realidad el hack de CSS genérico
`.dataTables_wrapper.dt-bootstrap4 > .row:nth-child(2) { overflow-x: auto }` (no depende de
`scrollX`). Para las grillas reales de "Portal de Tickets" (confirmado con el test Playwright de
`misTicketsInterno`, que falló con esta versión), `.dataTables_scroll` nunca existe, así que el
fallback `return $contenedor` se ejecutaba siempre y la función terminaba siendo un no-op --
exactamente el mismo bug que ya tenía el código original con `closest(".row")` (ver más abajo),
solo que manifestado en el gate en vez de en el `closest()`. Resolver directo contra
`.dataTables_wrapper` (sin depender de `.dataTables_scroll`) evita este modo de falla.

### 2. Centrado del "caballo" durante scroll horizontal: consecuencia directa de la Decision 1, sin JS adicional

El elemento con `overflow-x:auto` real (`.dataTables_scrollBody`/`.row:nth-child(2)`, según la
variante de tabla) es siempre un **descendiente** de `.dataTables_wrapper`, nunca el wrapper en sí.
Un hijo `position: absolute` de un ancestro no-scrolleable no se desplaza cuando un descendiente de
ese ancestro scrollea -- solo el elemento que efectivamente tiene el overflow mueve su propio
contenido. Antes de este change, `resolverContenedorGrilla` devolvía ese mismo `.row` scrolleable
(ver Decision 1), así que el overlay quedaba como hijo del contenedor que scrollea y se desplazaba
junto con el contenido. Al resolver ahora hasta `.dataTables_wrapper`, el overlay queda fuera de esa
caja: su posición `absolute` es relativa a un ancestro estático, así que permanece fijo visualmente
durante el scroll horizontal sin necesidad de recalcular ninguna coordenada por JS.

Alternativas descartadas, ambas innecesarias dado lo anterior:
- Recalcular `left` del ícono en función de `scrollLeft` desde el handler de scroll/drag-to-scroll
  existente (`plantilla.js`, línea ~549) -- se evaluó inicialmente asumiendo que el overlay seguía
  siendo hijo del contenedor scrolleable, pero la Decision 1 ya saca al overlay de esa caja, haciendo
  el recálculo redundante.
- `position: sticky` sobre el ícono dentro de `.dataTables_scrollBody` -- descartada por el mismo
  motivo original (forzaría volver a anidar el overlay dentro del contenedor con overflow, perdiendo
  la cobertura del header), y de todos modos ya no hace falta.

### 3. Bajar el z-index del overlay por debajo de `.modal`/`.modal-backdrop`, vía CSS con `!important`

Se agrega `z-index: 1000 !important;` a la regla `.spinner-carga-overlay` en `plantilla.css` (mismo
mecanismo ya usado ahí para pisar `position:fixed` inline con `!important`), en vez de tocar el
`z-index:100000` inline de `#spinner`/`#spinner-grilla` en `plantilla.html` -- ese markup original
sigue sirviendo de base para el overlay fullscreen legado (anterior a
`ba-tickets-loading-component-performance`) en algún lugar no relevado, y cambiarlo ahí arriesga un
efecto más amplio que el de esta regla acotada a la clase `.spinner-carga-overlay`. `1000` queda por
debajo de `.modal`/`.modal-backdrop` (~1050/1040, sin override propio en esta plantilla) y de
`#sidebar`/`#sidebar-overlay` (1050/1040), y muy por encima de los z-index normales de controles de
formulario -- suficiente margen sin acoplarse a un valor exacto de Bootstrap que podría cambiar de
versión.

## Risks / Trade-offs

- [`.dataTables_wrapper` puede no existir todavía en la primera carga de una grilla recién montada
  (DataTables aún no inicializada)] → mismo caso ya contemplado hoy en `resolverContenedorGrilla`
  (`if (!$scroll.length) return $contenedor;`): se preserva el fallback de usar `$contenedor` tal
  cual cuando no hay `.dataTables_scroll` todavía.
- [Formularios no listados en `proposal.md - Impact` que también usan grillas con el loader
  "caballo"] → el fix es en la Plantilla compartida, no por formulario, así que cualquier
  formulario que invoque `mostrarSpinnerCarga` sobre una grilla se beneficia automáticamente sin
  cambios propios; igual se valida visualmente solo en los formularios listados en los criterios de
  aceptación de la tarea (`misTicketsInterno`, `dashboardTicketsInterno`).
- [Un componente propio de algún formulario usa un z-index mayor a 1000 para algo que necesita
  quedar por encima del overlay mientras carga] → no se detectó ningún caso así en esta plantilla
  (los z-index más altos fuera de modal/sidebar son 9999/1080 para toasts y notificaciones
  puntuales, que no comparten contenedor con el overlay de carga); si aparece, es un ajuste de
  z-index puntual de ese componente, no motivo para subir el z-index general del overlay.
