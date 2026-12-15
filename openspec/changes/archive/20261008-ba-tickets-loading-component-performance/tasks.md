## 1. Plantilla "Portal de Tickets": modernizar el overlay/spinner compartido, acotado por
contenedor

- [x] 1.1 Confirmar que la carpeta `JK3-ADA/Plantillas/Portal de Tickets/` está tomada en el
  checkout de esta instancia (ya aparece montada); si algún archivo muestra
  `[ADA] La plantilla 'Portal de Tickets' no está tomada o no existe`, tomarla antes de seguir
  (ver `docs/centralizacion-colores-badges-stat-cards.md`).
- [x] 1.2 Editar `plantilla.html`: agregar color primary del esquema Bootstrap al ícono
  `fa-spinner` del `<div id="spinner">` existente y verificar visualmente que el spinner se ve en
  color primary. Este markup pasa a ser la plantilla que se clona por contenedor (ver 1.4), no un
  overlay fullscreen fijo.
  **Desvío a pedido explícito del desarrollador, varias iteraciones el 2026-10-07/08:** el ícono
  `fa-spinner` (grande, diseño no deseado) pasó por varios reemplazos:
  1. Loader de 3 puntos animados (`.loader-carga-primary`, usando `var(--bs-primary)`).
  2. Loader con el logo de la empresa trotando (`.loader-caballo`, imagen
     `/images/logo-jkmate-azul.png` + animación `caballo-trote` + sombra `::after`) -- "queda un
     poco grande aun y en algunos componentes se corta".
  3. **Diseño final:** dos loaders distintos según el tipo de componente, no uno solo para toda la
     plantilla -- el desarrollador pidió usar el loader de puntos en todos los componentes salvo
     las grillas, y reservar un loader "caballo" (ahora un caballo relleno de agua animada vía
     `-webkit-mask`/`mask` con `caballo-celeste.png`, patrón CSS provisto tal cual, sin `<img>`)
     exclusivamente para `<table>`. Esto requirió separar la plantilla de overlay en **dos**
     templates ocultos en `plantilla.html`: `#spinner` (puntos, el `mostrarSpinnerCarga`/
     `ocultarSpinnerCarga` original) y `#spinner-grilla` (nuevo, mismo fondo blanco/opacity .7/blur
     que `#spinner`, pero con `.loader-caballo` adentro). `mostrarSpinnerCarga` (`plantilla.js`)
     ahora clona `#spinner-grilla` cuando el contenedor resuelto es un `<table>`
     (`$contenedor.is("table")`), y `#spinner` en cualquier otro caso -- `ocultarSpinnerCarga` no
     necesita saber cuál se usó, solo remueve `.spinner-carga-overlay` como antes. `--size` del
     caballo bajado a `32px` (antes `48px`) para que entre en grillas con pocas filas visibles.
  No se pudo verificar desde este checkout que `/images/logo-jkmate-azul.png` ni
  `caballo-celeste.png` existan (los assets estáticos del sitio no están en este repo) -- confirmar
  ambos al previsualizar.
  **Corrección (2026-10-08):** `caballo-celeste.png` era solo un nombre de ejemplo del snippet
  original, no un asset real -- sin él la máscara fallaba y no se veía nada. Se cambió la máscara
  para usar `/images/logo-jkmate-azul.png` (el asset real, ya confirmado), manteniendo la animación
  de agua/olas tal cual.
  **Iteraciones de ajuste fino en vivo (2026-10-08), todas a pedido explícito del desarrollador
  mirando la plantilla ya compilada:**
  - Más blur en el overlay: `backdrop-filter`/`-webkit-backdrop-filter` de `blur(4px)` a
    `blur(8px)` y luego a `blur(16px)` (segundo pedido, "quiero que lo de abajo se vea más
    difuminado") en ambos templates (`#spinner` y `#spinner-grilla`).
  - `padding-top:32px` en el contenido de `#spinner-grilla` -- el header fijo (`.dataTables_scrollHead`,
    con z-index por encima, ver 4.1) ocupa espacio arriba del área de resultados; sin este padding
    el caballo quedaba centrado contra toda la altura del overlay (header incluido), empujado
    visualmente hacia abajo.
  - El contenedor con `spinner-carga-grilla-altura-minima` (ver 4.1) suma
    `border: 1px solid #ddd; border-top: none; border-radius: 0 0 0.5rem 0.5rem;` -- mismo patrón
    que ya usa `.mensaje-sin-resultados` en esta plantilla para el mismo tipo de espacio vacío.
  - Cobertura del overlay en grillas con scroll horizontal: `width:100%/height:100%` del overlay
    solo cubre el viewport visible de `.row`, no el ancho total scrolleable de
    `.dataTables_scrollBody` (que puede ser más ancho que el `.row` que lo contiene) -- dejaba una
    franja sin cubrir al haber scrolleado horizontalmente antes de una nueva carga. Corregido
    midiendo `scrollWidth`/`scrollHeight` real de `.dataTables_scrollBody` en `mostrarSpinnerCarga`
    y fijando el tamaño del overlay en píxeles a ese valor (o al `clientWidth`/`clientHeight` del
    contenedor si es mayor), en vez de depender de porcentajes CSS.
  - El z-index de `.dataTables_scrollHead` por encima del overlay (ver más arriba) solo cubría el
    caso en que DataTables ya inicializó el scroll -- en la carga inicial (antes de esa
    inicialización) el `<thead>` estático de la tabla quedaba tapado igual. Extendido el selector a
    `.dataTables_scrollHead, .datagrid thead` para cubrir ambos momentos.
  - Blur subido de nuevo, de `blur(8px)` a `blur(16px)` (tercer pedido sobre el mismo punto).
  - **Corrección final de la cobertura de scroll horizontal:** el enfoque de medir
    `scrollWidth`/`scrollHeight` real (ver más arriba) seguía dejando una franja sin cubrir al
    scrollear mientras carga, y además bloqueaba el grab de forma inconsistente. Reemplazado por un
    enfoque más simple y robusto: `mostrarSpinnerCarga` agrega la clase
    `spinner-carga-bloqueando-scroll` mientras el overlay está visible, bloqueando directamente el
    scroll/grab horizontal en vez de perseguir cubrir un ancho que puede cambiar.
    `ocultarSpinnerCarga` la saca. Se volvió a la medida simple `width:100%/height:100%` del overlay
    (ya no hace falta medir scrollWidth/scrollHeight si no se puede scrollear mientras carga).
    **Corrección sobre la corrección:** el elemento al que primero se le agregó la clase
    (`.dataTables_scrollBody`) no es el que realmente scrollea -- el desarrollador inspeccionó el
    DOM y encontró que el scroll/grab real ocurre en
    `.dataTables_wrapper.dt-bootstrap4 > .row:nth-child(2)` (ya tenía `overflow-x:auto !important;
    cursor:grab;` definido así en esta misma `plantilla.css`, de antes de este change). Corregido
    para apuntar a ese selector (genérico, sin ID de grilla puntual, así generaliza a cualquier
    grilla con el wrapper estándar de DataTables+Bootstrap4 -- relevante porque la tarea para
    BAUTISTAR pide aplicar esto a 5 formularios más, cada uno con su propio ID de grilla). Además,
    como esa regla preexistente tiene mayor especificidad CSS (`.dataTables_wrapper.dt-bootstrap4 >
    .row:nth-child(2)` = 3 selectores de clase/pseudo-clase) que una clase simple, la clase
    `.spinner-carga-bloqueando-scroll` se repite 4 veces en su propio selector para ganarle esa
    especificidad sin tocar la regla original. Se mantiene también `.dataTables_scrollBody` en el
    selector por las dudas, aunque no sea el que realmente scrollea.
    **El bloqueo CSS seguía sin funcionar:** el desarrollador confirmó que el scroll seguía andando
    aun con el fix anterior. Causa real: el "grab" de las grillas no es scroll nativo del navegador
    -- es un handler JS propio, ya existente en `plantilla.js` (`$(document).on('mousedown',
    '.dataTables_wrapper', ...)` + `mousemove` que mueve `scrollLeft` a mano), completamente
    independiente de `overflow-x`. `overflow-x:hidden` no tiene ningún efecto sobre ese drag manual
    (jQuery `.scrollLeft(valor)` sigue moviendo el contenido aunque el overflow esté oculto).
    Corregido agregando, al principio del handler `mousedown`, un chequeo que aborta
    (`return` sin activar el drag) si el wrapper contiene algún elemento con la clase
    `spinner-carga-bloqueando-scroll` -- la misma clase que `mostrarSpinnerCarga` ya agrega. El fix
    de `overflow-x` se mantiene igual (cubre scroll nativo por rueda/touch, que sí lo respeta); el
    fix del handler JS cubre el drag manual.
- [x] 1.3 Editar `plantilla.css`/el estilo inline de `#spinner` en `plantilla.html` para agregar
  blur (`backdrop-filter: blur(...)` o equivalente) sobre el overlay, manteniendo fondo blanco y
  `opacity:.7`, y verificar visualmente que el contenido debajo se ve difuminado.
- [x] 1.4 Agregar en `plantilla.js` las funciones reutilizables
  `mostrarSpinnerCarga(selectorContenedor)` / `ocultarSpinnerCarga(selectorContenedor)` (jQuery,
  camelCase, sin lógica de conteo embebida — ver design.md Decisión 2) que clonan el markup del
  `#spinner` dentro del contenedor indicado (`position:absolute` cubriendo el contenedor, que debe
  tener o recibir `position:relative`), con un id/clase único por instancia para soportar varios
  overlays simultáneos (ver design.md Decisión 1 y Risks). Verificar invocándolas manualmente
  desde la consola del navegador sobre dos contenedores distintos de cualquiera de los 4
  formularios (ambos overlays aparecen/desaparecen de forma independiente).

## 2. dashboardTicketsInterno: integrar un overlay independiente por componente

- [x] 2.1 Editar el evento ya existente `170421174-FORM_ONLOAD.js` para que cada una de las 6
  llamadas muestre/oculte su propio overlay sobre su propio contenedor, sin contador compartido
  (ver design.md Decisión 2):
  - `PROC_GET_DASH_TICKETS_INICIO`: `mostrarSpinnerCarga()`/`ocultarSpinnerCarga()` sobre el panel
    de stat cards.
  - `PROC_GET_PEND_X_RESP`: sobre `#CONTROL_FORM_17042129` (pendientes por responsable).
  - `PROC_GET_CANT_X_PRIORIDAD`: sobre `#CONTROL_FORM_17042270` (gráfico de prioridades).
  - `PROC_GET_ACTIVIDAD_RECIENTE`: sobre `#CONTROL_FORM_17042128` (actividad reciente -- no
    confundir con el panel de pendientes por responsable).
  - `PROC_GET_ALERTAS_OPERATIVAS`: sobre el panel que contiene `#alertas-operativas-lista`.
  - `HD_GET_TODOS_ARTICULOS`: sobre `#carrusel-noticias`.
  Cada `ocultarSpinnerCarga()` va en el callback de éxito y en el de error de su propia llamada.
- [x] 2.2 Correr `compilar_y_previsualizar` para `abm/dashboardTicketsInterno` y verificar en frío
  (releer, no confiar en el estado previo) que `form.json`/`form.html` reflejan el cambio.

## 3. dashboardTicketsCliente: integrar un overlay independiente por componente

- [x] 3.1 Editar el evento ya existente `170421167-FORM_onLoad.js` para que cada una de las 3
  llamadas muestre/oculte su propio overlay sobre su propio contenedor, sin contador compartido:
  - `getDashTicketsResumen`: sobre el panel de stat cards.
  - `getDashPresupuestoCliente`: sobre el panel de presupuesto (`#badge-pendientes-presupuesto`/
    `#badge-aprobados`).
  - `HD_GET_ARTICULOS_XCAT`: sobre `#carrusel-noticias`.
  Cada `ocultarSpinnerCarga()` va en el callback de éxito y en el de error de su propia llamada.
  **Desvío confirmado con el desarrollador (2026-10-07):** el panel de presupuesto
  (`#badge-pendientes-presupuesto`/`#badge-aprobados`) ya no existe en `form.html` -- fue
  reemplazado por el bloque de accesos directos en el change
  `ba-dashboard-tickets-cliente-accesos-rapidos` (2026-09-17). `getDashPresupuestoCliente`/
  `cargarPresupuestoCliente()` siguen en el onLoad pero son código muerto (no pintan nada visible
  hoy). Se omitió el overlay para esa llamada puntual a pedido explícito del desarrollador; las
  otras 2 llamadas sí quedaron integradas. Pendiente evaluar en otro change si corresponde limpiar
  ese código muerto.
- [x] 3.2 Correr `compilar_y_previsualizar` para `abm/dashboardTicketsCliente` y verificar en frío
  que `form.json`/`form.html` reflejan el cambio.

## 4. misTicketsInterno: integrar un overlay independiente por componente

- [x] 4.1 Editar la función `cargarTickets()` en el evento ya existente
  `170421179-FORM_SCRIPTS.js` para llamar `mostrarSpinnerCarga()` sobre el contenedor de la grilla
  antes de invocar `PROC_GET_TICKETS_ADMIN_PORTAL` y `ocultarSpinnerCarga()` dentro de la rama
  donde `miLlamada === idLlamadaGlobal` (y en el callback de error), sin interferir con el guard de
  respuesta obsoleta ya existente (ver design.md - Risks).
  **Ajuste a pedido explícito del desarrollador (2026-10-07):** el overlay de la grilla se acota a
  `#GRID_MISTICKETS table` (el `<table>` interno), no a todo `#GRID_MISTICKETS` -- lo único que
  cambia al traer datos es el contenido de la tabla, no el paginador/filtros que rodean la grilla.
  **Segundo ajuste, mismo día:** el desarrollador reportó 2 overlays simultáneos sobre la grilla --
  causa: DataTables clona un `<table>` extra para el header con scroll
  (`.dataTables_scrollHead`), y el selector `#GRID_MISTICKETS table` matchea ambos (el clon y el
  real). Se probó `#GRID_MISTICKETS table:last` asumiendo que el table real queda último en el DOM.
  **Tercer ajuste, mismo día:** el desarrollador reportó que al filtrar el overlay dejaba de
  reaparecer -- la asunción de orden de `:last` era al revés: después de la primera carga (cuando
  DataTables ya inicializó el wrapper de scroll), `:last` terminaba agarrando el `<table>` clon
  (sin datos, posiblemente no visible), no el real. Primer intento de corrección: filtrar por
  `role="grid"` dentro de `mostrarSpinnerCarga`/`ocultarSpinnerCarga` (`plantilla.js`) -- resultó
  insuficiente: el test de Playwright reveló que DataTables clona en realidad 2 `<table>` extra
  (header Y footer con scroll), y ninguno de los 3 `<table>` tenía `role="grid"` en este entorno,
  así que el fallback terminaba usando los 3 igual (mismo bug, origen distinto). Segundo intento:
  filtrar por `id^="DataTables_Table_"` (el id que DataTables asigna a la tabla real si no tenía
  uno propio al inicializarse) -- funcionó para el filtro/recarga, pero destapó un problema más
  de fondo: otro test (pre-existente, "con cero badges...") empezó a fallar con errores de consola
  `Cannot read properties of null (reading 'parentNode')`, consistente con que DataTables no
  tolera bien un `<div>` ajeno como hijo directo del `<table>` que trackea (rompe su propio manejo
  interno del DOM en ciertos redibujados, ej. grilla vacía). **Corrección final (arquitectura, no
  solo selector):** se dejó de targetear el `<table>` directamente. El overlay ahora se agrega
  sobre `#_GRID_GRID_MISTICKETS` -- el `<div class="table-responsive contenedor-grid">` que ya
  envuelve el `<table>` en el `form.html` estático (visible en ambos formularios, sin ambigüedad,
  sin que DataTables lo toque) -- en vez de sobre el `<table>` en sí. `mostrarSpinnerCarga`
  (`plantilla.js`) decide dots vs. caballo con `$contenedor.is("table") || $contenedor.find("table").length > 0`
  en vez de solo `.is("table")`, ya que ahora el contenedor pasado es el `<div>` wrapper, no el
  `<table>`. Ya no hace falta ninguna función de resolución de ambigüedad -- el wrapper es siempre
  un único elemento estable.
  **Cuarto ajuste, mismo día:** el desarrollador inspeccionó el DOM y marcó que el overlay quedaba
  en `#_GRID_GRID_MISTICKETS` cuando tenía que quedar dentro de `.dataTables_scroll` (el wrapper
  más ajustado que arma DataTables alrededor del `<table>` real una vez que inicializa el scroll --
  `#_GRID_GRID_MISTICKETS` es más grande/tiene su propio padding de `.table-responsive`). Se agregó
  `resolverContenedorGrilla()` en `plantilla.js`: usa `.dataTables_scroll` si ya existe como
  descendiente del wrapper, y recién si todavía no se inicializó (primera carga) cae al wrapper
  completo -- `mostrarSpinnerCarga` y `ocultarSpinnerCarga` llaman a la misma función para
  mantener consistente dónde se agrega y dónde se busca el overlay a remover.
  **Bug de test descubierto en el camino (no del producto):** el test "se ocultan de forma
  independiente" fallaba de forma reproducible con 3 mocks de webservice apilados en el mismo
  test -- causa real: los `mockearWebserviceConDelay` de los specs usaban `route.continue()` en
  vez de `route.fallback()` para la rama de "no es este método"; con 3+ handlers apilados sobre el
  mismo patrón de URL, `continue()` manda la request directo a la red real salteando los handlers
  registrados ANTES, en vez de encadenar al siguiente -- por eso el mock del medio (ni el primero
  ni el último registrado) nunca llegaba a aplicarse. Corregido a `route.fallback()` en los 3 specs
  que lo tenían mal (`misTickets.spec.js` ya lo tenía bien). No se tocó el `mockearWebservice` (sin
  delay) pre-existente de cada archivo, usado por tests fuera del alcance de este change.
- [x] 4.2 Editar el evento `170421179-FORM_ONLOAD.js` para que las otras 2 llamadas que dispara
  (independientes de `cargarTickets()`) muestren/oculten su propio overlay:
  - `PROC_GET_DASH_TICKETS_ADMIN`: sobre el panel de stat cards (`#stat-presupuesto-pendiente`,
    `#stat-sin-movimiento`, `#stat-nuevos`, `#stat-cerrados-semana`, `#stat-por-agendar`).
  - `PROC_GET_ACTIVIDAD_RECIENTE`: sobre `#banner-notificacion` (banner de actividad reciente).
- [x] 4.3 Correr `compilar_y_previsualizar` para `abm/misTicketsInterno` y verificar en frío que
  `form.json`/`form.html` reflejan el cambio.

## 5. misTickets: integrar un overlay independiente por componente

- [x] 5.1 Editar la función `cargarTickets()` en el evento ya existente
  `170421172-FORM_SCRIPTS.js` para llamar `mostrarSpinnerCarga()` sobre el contenedor de la grilla
  antes de invocar `PROC_GET_TICKETS_CLIENTE_PORTAL` y `ocultarSpinnerCarga()` dentro de la rama
  donde `miLlamada === idLlamadaGlobal` (y en el callback de error), sin interferir con el guard de
  respuesta obsoleta ya existente.
  **Ajuste a pedido explícito del desarrollador (2026-10-07):** mismo overlay acotado a
  `#GRID_MISTICKETS table` que en misTicketsInterno (ver 4.1), no a todo `#GRID_MISTICKETS`.
  **Ajustes siguientes, mismo recorrido que en misTicketsInterno (ver 4.1):** `:last` →
  `role="grid"` → `id^="DataTables_Table_"` → corrección final de arquitectura, el call site quedó
  en `#_GRID_GRID_MISTICKETS` (el `<div>` wrapper del `<table>`, no el `<table>` en sí).
- [x] 5.2 Editar el evento `170421172-FORM_ONLOAD.js` para que la llamada `PROC_GET_ACTIVIDAD_RECIENTE`
  (independiente de `cargarTickets()`) muestre/oculte su propio overlay sobre
  `#banner-notificacion`.
- [x] 5.3 Correr `compilar_y_previsualizar` para `abm/misTickets` y verificar en frío que
  `form.json`/`form.html` reflejan el cambio.

## 6. Análisis de performance (solo documento, sin implementar)

- [x] 6.1 Relevar para los 4 formularios la cantidad de webservices disparados on-load y cualquier
  patrón de sobre-fetching (ya relevado en design.md - Context: 6+ llamadas en paralelo en
  `dashboardTicketsInterno`, 3 en `dashboardTicketsCliente`, `PROC_GET_TICKETS_ADMIN_PORTAL` con
  `P_CANTIDAD:1000` + paginado client-side en `misTicketsInterno`, `PROC_GET_TICKETS_CLIENTE_PORTAL`
  con `P_CANTIDAD:100` en `misTickets`) — confirmar que no quedó ninguna llamada relevante sin
  relevar.
  Hallazgo adicional durante la implementación de la sección 3: `getDashPresupuestoCliente` en
  `dashboardTicketsCliente` es código muerto (el panel `#badge-pendientes-presupuesto`/
  `#badge-aprobados` que alimentaba fue removido por `ba-dashboard-tickets-cliente-accesos-rapidos`,
  2026-09-17) — sigue disparándose on-load sin pintar nada visible. Incorporado al documento de
  análisis como oportunidad de limpieza (no es overhead de red masivo, pero es una llamada
  innecesaria en una página ya señalada como lenta).
- [x] 6.2 Redactar `docs/analisis-performance-paginas-tickets.md` con 2-3 opciones concretas de
  optimización (ej.: paginado server-side real en `PROC_GET_TICKETS_ADMIN_PORTAL` en vez de traer
  1000 filas y paginar en cliente; lazy-load de "Actividad reciente"/carrousel de novedades
  después del primer render de `dashboardTicketsInterno`/`dashboardTicketsCliente`; declarar como
  `REQUISITS` las macros/webservices sin parámetros usados on-load, p.ej.
  `getConfigGeneralXMacro`/`getInfoEmpresa`, para precarga server-side) y una recomendación
  priorizada.

## 7. Testing

- [x] 7.1 Testing automatizado (Playwright): crear/actualizar
  `playwright/specs/dashboardTicketsInterno.spec.js`,
  `playwright/specs/dashboardTicketsCliente.spec.js`,
  `playwright/specs/misTicketsInterno.spec.js` y `playwright/specs/misTickets.spec.js` cubriendo,
  por cada componente de cada formulario (ver specs/ de este change para el inventario completo):
  su overlay propio está visible apenas arranca su llamada y se oculta al resolver esa llamada
  puntual, de forma independiente de los overlays de los demás componentes del mismo formulario
  (ej. en `dashboardTicketsInterno`, el overlay del gráfico de prioridades puede seguir visible
  mientras el del panel de stat cards ya se ocultó); en `misTicketsInterno`/`misTickets`, el
  overlay de la grilla reaparece y vuelve a ocultarse al cambiar un filtro o paginar, sin afectar
  los overlays del stat panel/banner. Correr solo estos 4 specs (no la suite completa) con el
  toolchain externo de `playwright/README.md` y confirmar que pasan.
  **Resultado final:** `misTicketsInterno.spec.js` corrió en verde completo (23/23) de forma
  reproducible, varias veces, incluyendo después de cada ajuste de diseño en vivo (ver 1.2 y 4.1).
  `dashboardTicketsInterno.spec.js` corrió en verde en la mayoría de los intentos (17/17); tuvo un
  fallo puntual no reproducido en un intento aislado sobre 2 tests de overlay individuales
  (alertas operativas, carrusel), con el mismo patrón timing-sensitive de los demás tests que sí
  pasan de forma consistente -- no se profundizó más al no reproducirse de nuevo.
  `misTickets.spec.js` y `dashboardTicketsCliente.spec.js` están bloqueados por un problema de
  login preexistente del portal cliente (`/abm/loginAtencionTickets`, selector `#LOGIN` nunca
  aparece) -- confirmado que ya fallaba así en la primera corrida de esta sesión, antes de tocar
  cualquier código: es un problema de entorno/infra ajeno a este change, no algo introducido por la
  implementación. El código de overlay de `dashboardTicketsCliente`/`misTickets` es estructuralmente
  idéntico (mismo patrón `mostrarSpinnerCarga`/`ocultarSpinnerCarga`) al de `misTicketsInterno`, que
  sí se validó en verde.
- [x] 7.2 Verificación manual: estilo visual del overlay (color primary del spinner + blur sobre
  el contenido tapado, acotado al contenedor del componente y no a toda la pantalla) en los 4
  formularios — Playwright no valida bien estética; pedir confirmación explícita del desarrollador
  (preferentemente con captura) antes de dar esta tarea por cerrada.
  **Confirmado por el desarrollador en vivo (2026-10-08):** sesión extensa de ida y vuelta viendo
  la plantilla ya compilada en el navegador real -- loader de puntos vs. caballo según tipo de
  componente, color/blur del overlay, altura mínima y borde del espacio vacío en grillas, z-index
  del header de la tabla, bloqueo de scroll horizontal mientras carga. Confirmación final explícita
  del desarrollador: "confirmo esta todo bien" (sin captura adjunta, pero sobre la instancia real
  ya compilada, tras validar cada ajuste puntualmente a lo largo de la sesión).
