## Context

Ver `proposal.md` - Why. Puntos técnicos relevantes para el "cómo":

- La Plantilla "Portal de Tickets" (`COD_PLANTILLA_JK3 = 170424`) ya tiene en `plantilla.html` un
  `<div id="spinner">` con fondo blanco, `opacity:.7`, `position:fixed`, `z-index:100000` y un
  ícono `fa-spin fa-spinner fa-8x` — pero **no hay ningún JS que lo muestre u oculte**: no está
  referenciado desde `plantilla.js` ni desde los eventos de ninguno de los 4 formularios. Es
  markup muerto hoy.
- Los 4 formularios disparan sus cargas con `WebserviceJKMT.Ejecutar`, sin ningún mecanismo
  compartido de "estoy cargando", y cada llamada alimenta un **componente visual propio e
  independiente** (no un único bloque de página). Mapeo real verificado contra los eventos ya
  montados:
  - `dashboardTicketsInterno` (evento `170421174-FORM_ONLOAD`): 6 llamadas, cada una pinta un
    componente distinto -- `PROC_GET_DASH_TICKETS_INICIO` → `cargarEstadisticasDashboard()` (panel
    de stat cards: `#stat-total-tickets`, `#stat-tickets-pendientes`, `#stat-sin-asignar`,
    `#stat-finalizados`, `#stat-presupuesto-aprobado`, `#stat-agendados`, `#stat-cancelados`);
    `PROC_GET_PEND_X_RESP` → `pendientesPorResponsable()` (panel "Pendientes por responsable",
    `#pendientes-responsable-lista` dentro de `#CONTROL_FORM_17042129`); `PROC_GET_CANT_X_PRIORIDAD`
    → `GraficoPrioridades.actualizar()` (gráfico de torta, `#CONTROL_FORM_17042270`/
    `#grafico-prioridades`); `PROC_GET_ACTIVIDAD_RECIENTE` → `cargarActividadReciente()` (panel
    "Actividad reciente", `#actividad-reciente-lista` dentro de `#CONTROL_FORM_17042128` --
    **distinto** del panel de "Pendientes por responsable", no deben confundirse);
    `PROC_GET_ALERTAS_OPERATIVAS` → `cargarAlertasOperativas()` (`#alertas-operativas-lista`);
    `HD_GET_TODOS_ARTICULOS` → `carrouselNovedades()` (`#carrusel-noticias`). Más otras 4
    declaradas en `dependencias.json` (`getNovedades`, `getConfigGeneralXMacro`,
    `getTipoCategoriaFormReclamos`, `getInfoEmpresa`) usadas en otros eventos del mismo form, fuera
    del alcance de este overlay (no son parte de la carga inicial de un componente visual de
    dashboard).
  - `dashboardTicketsCliente` (evento `170421167-FORM_onLoad`): 3 llamadas, cada una con su
    componente -- `getDashTicketsResumen` → `cargarEstadisticasDashboard()` (panel de stat cards:
    `#stat_tickets_abiertos`, `#stat_tickets_en_progreso`, `#stat_monto_pendiente`,
    `#stat_facturas_vencidas`, `#stat_presupuestos`, `#stat_tickets_cerrados`,
    `#stat_presupuestos_aprobados`); `getDashPresupuestoCliente` → `cargarPresupuestoCliente()`
    (badges `#badge-pendientes-presupuesto`/`#badge-aprobados`); `HD_GET_ARTICULOS_XCAT` →
    `carrouselNovedades()` (`#carrusel-noticias`).
  - `misTicketsInterno` (evento `170421179-FORM_ONLOAD`): **3 llamadas, no 1** -- además de
    `cargarTickets()` (grilla, ver abajo), el mismo onLoad dispara `PROC_GET_DASH_TICKETS_ADMIN` →
    `cargarEstadisticasDashboard()` (panel de stat cards: `#stat-presupuesto-pendiente`,
    `#stat-sin-movimiento`, `#stat-nuevos`, `#stat-cerrados-semana`, `#stat-por-agendar`) y
    `PROC_GET_ACTIVIDAD_RECIENTE` → `cargarBanner()` (`#banner-notificacion`/`#banner-lista`) --
    ninguno de estos dos tenía overlay planificado en la versión anterior de este change.
    `cargarTickets()` invoca `PROC_GET_TICKETS_ADMIN_PORTAL` con `P_CANTIDAD: 1000` (trae hasta
    1000 filas y pagina del lado del cliente con
    `BTN_PAGINADOR_ANTERIOR_CLICK`/`BTN_PAGINADOR_SIGUIENTE_CLICK`), con un guard de respuesta
    obsoleta (`idLlamadaGlobal`/`miLlamada`) para descartar respuestas de llamadas superadas por
    una más nueva (cambio de filtro mientras una llamada previa seguía en vuelo).
  - `misTickets` (evento `170421172-FORM_ONLOAD`): **2 llamadas, no 1** -- además de
    `cargarTickets()` (grilla), el mismo onLoad dispara `PROC_GET_ACTIVIDAD_RECIENTE` →
    `cargarBanner()` (`#banner-notificacion`/`#banner-lista`), sin overlay planificado
    anteriormente. `cargarTickets()` invoca `PROC_GET_TICKETS_CLIENTE_PORTAL` con
    `P_CANTIDAD: 100`, con el mismo patrón de guard (`idLlamadaGlobal`/`miLlamada`), y pinta la
    grilla nativa `CONTROL_FORM_1704280` (`ONPINTARCELDA`).
- Decisión ya validada con el desarrollador: **reusar y modernizar el `#spinner` existente** como
  base visual (markup/estilo), en vez de construir un componente nuevo desde cero -- pero el
  overlay deja de ser un único div fullscreen: pasa a acotarse al contenedor del componente que
  está cargando (ver Decisión 1 más abajo), para que cada uno de los componentes listados arriba
  pueda mostrar/ocultar su propio overlay de forma independiente.

## Goals / Non-Goals

**Goals:**
- Modernizar el estilo visual del `#spinner` existente: color primary y blur sobre el contenido
  tapado, manteniendo fondo blanco y opacity ~70%, pero como **plantilla reutilizable y acotable a
  un contenedor** en vez de un único overlay fullscreen fijo.
- Exponer en `plantilla.js` funciones JS reutilizables que reciban el contenedor a cubrir
  (`mostrarSpinnerCarga(selectorContenedor)` / `ocultarSpinnerCarga(selectorContenedor)`), sin
  lógica de conteo de llamadas pendientes embebida en ellas — esa lógica vive en cada formulario,
  porque cada uno dispara un conjunto distinto de llamadas (ver Decisión 2).
- Integrar esas funciones en **todos los componentes de los 4 formularios que disparen un
  webservice** (no solo la grilla principal de cada uno): paneles de stat cards, gráficos,
  listados/banners y carruseles además de las grillas — ver el inventario completo por formulario
  en Context. Cada componente muestra/oculta su propio overlay de forma independiente del resto.
- Respetar el guard de respuesta obsoleta ya existente en `misTicketsInterno`/`misTickets` para la
  grilla.
- Entregar un documento de análisis de performance con 2-3 opciones concretas y una
  recomendación priorizada.

**Non-Goals:**
- Implementar ninguna de las optimizaciones de performance que surjan del análisis (se evalúan y
  asignan por separado, según el propio alcance de la tarea).
- Loading por-fila o por-celda suelta dentro de una grilla — el overlay cubre el componente
  completo (toda la grilla, todo el panel de stat cards, todo el gráfico), no un indicador
  granular por ítem individual dentro de ese componente.
- Migrar las llamadas `WebserviceJKMT.Ejecutar` de callbacks a `async`/`await`/Promises — se
  mantiene el estilo de callbacks ya usado en los 4 formularios.
- Tocar los webservices/SPs invocados (sin cambios de firma ni de lógica de los procedures).

## Decisions

**1. Reusar el markup/estilo del `#spinner` existente como plantilla, pero acotado por contenedor
en vez de un único div fullscreen fijo**
El `#spinner` original (`position:fixed`, `z-index:100000`, cubre toda la pantalla) sirve como base
visual (fondo blanco, opacity .7, ícono `fa-spinner`), pero no puede ser un único div global: el
alcance ahora pide que cada componente (stat panel, gráfico, listado, banner, carrusel) tenga su
propio overlay independiente, varios de los cuales pueden estar visibles/ocultos al mismo tiempo
dentro del mismo formulario (ej. en `dashboardTicketsInterno` las 6 llamadas resuelven en momentos
distintos). `plantilla.js` expone:
- `mostrarSpinnerCarga(selectorContenedor)`: clona el markup del overlay (fondo blanco + opacity .7
  + blur + ícono `fa-spinner` primary) dentro del contenedor indicado por `selectorContenedor`,
  posicionado con `position:absolute` cubriendo ese contenedor (`top:0;left:0;width:100%;
  height:100%`). El contenedor debe tener `position:relative` (se le agrega vía clase/estilo
  inline si no la tiene ya) para que el overlay quede acotado a él y no se escape al layout general.
- `ocultarSpinnerCarga(selectorContenedor)`: remueve el overlay clonado de ese contenedor
  específico.

Construir un componente nuevo desde cero (en vez de reusar el markup/estilo de `#spinner`) seguiría
descartado por la misma razón original (duplicar un segundo lenguaje visual en una Plantilla
compartida por 4 formularios); lo que cambia acá es el mecanismo de posicionamiento, no la base
visual. *(Decisión de reusar el markup visual ya confirmada con el desarrollador; el paso de
fullscreen a acotado por contenedor surge de esta misma revisión de alcance.)*

**2. Funciones compartidas "tontas"; el conteo de llamadas pendientes queda en cada formulario,
por componente**
Alternativa considerada: un wrapper único en `plantilla.js` que envuelva
`WebserviceJKMT.Ejecutar` y auto-cuente llamadas pendientes por formulario. Se descarta porque
cada formulario ya tiene sus propias convenciones de guard (`idLlamadaGlobal`/`miLlamada` en
`misTicketsInterno`/`misTickets`) y porque ahora cada webservice se asocia a **su propio
componente/contenedor**, no a un contador agregado por formulario: no existe ya un "¿terminaron
todas las llamadas de este formulario?" único, sino un "¿terminó la llamada de este componente?"
por cada uno. En su lugar, cada callback de éxito/error de cada webservice llama directamente
`mostrarSpinnerCarga(selectorDeSuPropioContenedor)` antes de la llamada y
`ocultarSpinnerCarga(selectorDeSuPropioContenedor)` en su propio callback (éxito y error) -- sin
coordinación entre componentes del mismo formulario. Para `misTicketsInterno`/`misTickets`, el
`ocultarSpinnerCarga()` de la grilla se resuelve en el mismo callback donde ya se valida
`miLlamada === idLlamadaGlobal` (ver Risks); los otros componentes de esos mismos formularios
(stat panel, banner) no tienen ese guard porque no se re-disparan por filtro/paginado, solo en el
onLoad.

**3. Color primary y blur se agregan sobre el markup clonado, no vía clase nueva genérica por
componente**
Se mantiene un único punto de verdad visual: el markup/estilo de referencia vive en
`plantilla.html`/`plantilla.css` (`backdrop-filter: blur(...)` + clase de color primary de
Bootstrap en el ícono `fa-spinner`), y `mostrarSpinnerCarga()` lo clona tal cual dentro de cada
contenedor en vez de que cada formulario mantenga su propia copia de estilos.

## Risks / Trade-offs

- [Clonar el overlay dentro de múltiples contenedores simultáneos puede generar colisión de ids si
  el markup clonado conserva un `id` fijo (ej. varios `#spinner` en el DOM a la vez)] →
  Mitigación: `mostrarSpinnerCarga()` genera un id único por instancia (o usa una clase en vez de
  id para seleccionar/remover la instancia correcta de cada contenedor).
- [Un contenedor objetivo puede no tener `position:relative` hoy, lo que haría que el overlay
  clonado (`position:absolute`) se posicione relativo a un ancestro distinto y no cubra el
  componente correcto] → Mitigación: `mostrarSpinnerCarga()` agrega `position:relative` al
  contenedor si no la tiene ya (vía clase o estilo inline), documentado como parte del contrato de
  la función.
- [El `z-index` del overlay podría tapar un `BSAlert`/`BSConfirm` disparado mientras el overlay
  sigue visible, si algún callback de error olvida ocultarlo antes de notificar] → Mitigación: cada
  callback de error de cada componente debe llamar `ocultarSpinnerCarga(selectorContenedor)` antes
  de (o junto con) el `BSAlert` de error — no solo en la rama de éxito.
- [En `misTicketsInterno`/`misTickets`, si se oculta el overlay de la grilla en el callback de una
  llamada que el guard `miLlamada !== idLlamadaGlobal` descarta por obsoleta, podría ocultarse
  antes de que la llamada "ganadora" (la más nueva) termine] → Mitigación: el
  `ocultarSpinnerCarga()` de la grilla debe ejecutarse solo en la rama donde
  `miLlamada === idLlamadaGlobal` (o en el callback de error, que no está sujeto a ese guard),
  nunca antes de ese chequeo.
- [4 formularios + la Plantilla compartida tocados en el mismo change, ahora con más puntos de
  integración por componente (hasta 6 en `dashboardTicketsInterno`) aumenta la superficie de
  regresión] → Mitigación: `compilar_y_previsualizar` y verificación en frío de
  `form.json`/`form.html` por cada formulario tocado, más testing Playwright/manual por página y
  por componente (ver tasks.md).
- [Soporte de `backdrop-filter` (blur) varía entre navegadores viejos] → Aceptado como
  degradación visual menor: sin blur el overlay sigue siendo funcional (fondo blanco + opacity
  .7 ya cubre el requisito mínimo de "tapar el contenido").

## Migration Plan

No aplica — no hay migración de datos ni cambios de esquema. El rollout es edición directa de
`plantilla.html`/`plantilla.js`/`plantilla.css` y de los eventos de los 4 formularios, seguido de
`compilar_y_previsualizar` por cada formulario tocado.
