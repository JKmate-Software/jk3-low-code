**Tarea JKmate:** #6243 -- Componente de carga reutilizable y análisis de performance en páginas de Tickets

## Why

Los 4 formularios de tickets (`dashboardTicketsInterno`, `dashboardTicketsCliente`,
`misTicketsInterno`, `misTickets`) comparten la Plantilla JK3 "Portal de Tickets"
(`COD_PLANTILLA_JK3 = 170424`) pero no tienen hoy una forma unificada de indicar que un componente
está cargando datos, particularmente en las grillas. Además, el usuario reporta que la
navegación/carga de estas páginas es lenta en general (cada dashboard dispara en promedio 8-10
webservices on-load). Se necesita un indicador de carga consistente y un relevamiento de
oportunidades de optimización antes de encarar cualquier mejora de performance.

## What Changes

- Repotenciar el `<div id="spinner">` ya existente en `plantilla.html` de "Portal de Tickets"
  (hoy markup muerto: tiene el fondo blanco + opacity .7 + fa-spinner pedidos, pero ningún JS lo
  muestra/oculta y ningún formulario lo referencia) como base visual de un overlay **reutilizable y
  acotado al contenedor del componente que está cargando** (no un overlay de pantalla completa), en
  vez de crear un componente nuevo desde cero:
  - Agregarle color primary al spinner (clase Bootstrap del esquema del sistema).
  - Agregarle blur al overlay (`backdrop-filter` o equivalente) sobre lo ya existente
    (fondo blanco, opacity ~70%).
  - Agregar en `plantilla.js` funciones reutilizables que reciban el contenedor a cubrir (ej.
    `mostrarSpinnerCarga(selectorContenedor)` / `ocultarSpinnerCarga(selectorContenedor)`) para que
    los eventos de cada formulario las invoquen sobre el componente puntual que están cargando.
- Aplicar ese overlay en **todos los componentes de los 4 formularios de tickets que disparen un
  webservice** (no solo sus grillas): paneles de stat cards, gráficos, listados, banners de
  actividad reciente y carruseles de novedades, cada uno con su propio ciclo mostrar/ocultar
  independiente del resto.
- Entregar un análisis escrito (no implementado en este change) de performance de estas 4 páginas,
  con 2-3 opciones concretas de optimización y una recomendación priorizada.

## Capabilities

### New Capabilities

- `portal_de_tickets/componente-loading-reutilizable`: el spinner + overlay reutilizable de la
  Plantilla "Portal de Tickets" (apariencia y contrato de las funciones JS de mostrar/ocultar,
  acotado al contenedor del componente indicado).
- `dashboardTicketsInterno/overlay-carga-componentes`: cada componente del dashboard interno
  alimentado por un webservice (stat cards, pendientes por responsable, gráfico de prioridades,
  actividad reciente, alertas operativas, carrusel de novedades) usa el overlay compartido mientras
  carga.
- `dashboardTicketsCliente/overlay-carga-componentes`: cada componente del dashboard de cliente
  alimentado por un webservice (stat cards, presupuesto, carrusel de novedades) usa el overlay
  compartido mientras carga.
- `misTicketsInterno/overlay-carga-componentes`: la grilla de listado, el panel de stat cards y el
  banner de actividad reciente de misTicketsInterno usan el overlay compartido mientras cargan.
- `misTickets/overlay-carga-componentes`: la grilla de listado y el banner de actividad reciente de
  misTickets (cliente) usan el overlay compartido mientras cargan.

### Modified Capabilities

(ninguna — no se modifica el comportamiento de requirements ya documentados, solo se agrega el
indicador de carga)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html` (modernizar el `<div id="spinner">`
    existente: color primary + blur).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (agregar funciones JS reutilizables de
    mostrar/ocultar el overlay).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (estilos de blur/color primary sobre el
    overlay).
  - `JK3-ADA/Forms/170421174-dashboardTicketsInterno/` (eventos de grilla: invocar
    mostrar/ocultar overlay).
  - `JK3-ADA/Forms/170421167-dashboardTicketsCliente/` (ídem).
  - `JK3-ADA/Forms/170421179-misTicketsInterno/` (ídem).
  - `JK3-ADA/Forms/170421172-misTickets/` (ídem).
- **Tools MCP para el cambio estructural**: ninguna tool de estructura de formulario (no se agregan
  controles nuevos); el cambio de código JS en eventos *ya existentes* de cada formulario se edita
  directo en `eventos/*.js` (regla general del repo), seguido igual de
  `compilar_y_previsualizar` por formulario tocado.
- **Cambios de BD**: sin cambios de esquema (no hay DDL ni INSERT involucrados en este change).
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json` de ningún formulario.
- **Análisis de performance**: no es un cambio de comportamiento del sistema (no agrega/modifica
  ninguna capability) — es un entregable de texto (documento de análisis con opciones de
  optimización), fuera del alcance de implementación de este change.
