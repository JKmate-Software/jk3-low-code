**Tarea JKmate:** #6456 -- Mejorar presentación del contenido interno de las agendas en el calendario (fc-content)

## Why

En el calendario de `abm/agendaEventoTickets`, el contenido interno de cada evento (`fc-content`) se
renderiza como un bloque de texto plano -- el mismo texto que arma `mapearEventos()` combinando ID
(`#COD_RECLAMO` o `T#COD_ASIGNACION_JK3`), responsable y descripción. Sin jerarquía visual, cuesta
distinguir de un vistazo cuál es el identificador, quién es el responsable y cuándo es el evento.

## What Changes

- Reestructurar el contenido interno (`fc-content`/`fc-event-main`) de cada evento del calendario para
  que se vean tres bloques con jerarquía visual propia en vez de texto plano:
  - ID (`#345435` o `T#2390`) arriba a la izquierda, destacado (mayor peso/contraste) para que sea lo
    primero que se reconoce.
  - Fecha/hora del evento arriba a la derecha, en la misma fila que el ID.
  - Responsable debajo del ID, seguido del resto del texto (descripción) con menor jerarquía.
- No se modifica el color de fondo/borde de las agendas (`EVENTOS` pintados vía `color-evento-ticket-finalizado`,
  `pintar-eventos-cliente-ticket`, etc. -- sin cambios).
- No se modifica `mapearEventos()` en cuanto a qué datos trae o en qué orden los concatena para el
  título plano (`txtEvento`/`title`) -- solo cómo se separan esas partes para pintarlas con jerarquía
  dentro de `eventContent` de FullCalendar.
- No se modifica el comportamiento de click/edición de la agenda.

## Capabilities

### New Capabilities
- `agendaEventoTickets/jerarquia-visual-contenido-evento`: define cómo se estructura visualmente el
  contenido interno (`fc-content`) de cada evento del calendario -- ubicación de ID, fecha y
  responsable, y su jerarquía tipográfica -- sin alterar los datos de origen ni los colores de fondo.

### Modified Capabilities
- `agendaEventoTickets/panel-unificado-calendario`: pedido explícito del desarrollador durante la
  implementación -- se reemplaza el cálculo dinámico de alto disponible
  (`calcularAltoMaximoDisponible()`/`aplicarLimiteDeAltura()`/`aplicarAlturasDisponibles()`, con sus
  listeners de resize/datesRender) por un tope fijo `max-height: 66vh` en `.fc-scroller.fc-time-grid-
  container` y `max-height: 70vh` en `.dataTables_scrollBody` de `#panelAgendas`, cada uno con su
  propio scroll independiente. Cambia el comportamiento ya especificado por esa capability (el
  calendario deja de "ocupar el alto máximo disponible de la pantalla" calculado dinámicamente, y
  `#panelAgendas` deja de coordinar su alto con el del calendario -- cada uno topea de forma
  independiente).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets/`
  - `eventos/170421186-FORM_SCRIPTS.js`: función `mapearEventos()` (fuente del texto de cada evento,
    sin cambios en los datos que trae) y la configuración de FullCalendar que renderiza cada evento
    (agregar/ajustar `eventContent` para separar ID/responsable/fecha en vez de un único nodo de
    texto).
  - CSS del layout interno del evento (tipografía/peso/tamaño de cada bloque) -- ver más abajo, se
    movió a un `<style>` plano dentro de un control HTMLBOX en vez de vivir en el JS.
- **Tools MCP**: `crear_control` (nuevo control `HTMLBOX` sin nombre visible, `controlId` 170772619,
  `ID` HTML `boxEstilosCalendarioAgenda`, con un `<style>` literal en su propiedad `TEXTO` -- ver
  Impact, "Estilos"; se probó primero un `CSSBOX`, `controlId` 170772618, descartado y eliminado --
  ver design.md) y `eliminar_control` (para el CSSBOX descartado). El resto del cambio es JS de evento
  ya existente (`FORM_SCRIPTS`), editado directo según el protocolo del formulario. Todo se compiló con
  `compilar_y_previsualizar` para regenerar `form.html` tras cada tanda.
- **Cambios de BD**: no estaban previstos originalmente, pero la implementación encontró un bug real
  preexistente -- `PROC_GET_EVTOS_X_USUARIO`, `PROC_GET_EVTOS_X_CLIENTE` y `PROC_GET_EVTOS_X_USU_CLIENTE`
  nunca devolvían `COD_RECLAMO` en su `RETURNS` (sí devuelven `COD_ASIGNACION_JK3`), lo que dejaba sin
  ID visible a todo evento de ticket una vez separado del texto plano. Se agregó `COD_RECLAMO INTEGER`
  como columna de salida en los 3 procedures
  (`db-scripts/agendaEventoTickets/aplicados/20261023-agregar-cod-reclamo-salida-evtos.sql`, confirmado
  y ejecutado por el desarrollador). Ver design.md - Decisions.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo.
- **Alturas de scroll** (pedido explícito del desarrollador, fuera del alcance original): se eliminó
  por completo el mecanismo dinámico de `panel-unificado-calendario` (3 funciones + sus call-sites en
  `datesRender`, el listener de `resize` y el callback de `cargarAgendasDeCrear`) y se reemplazó por
  CSS estático (`max-height: 66vh` en la grilla horaria del calendario, `max-height: 70vh` en el cuerpo
  de GRIDAGENDAS; `50vh`/`53vh` respectivamente en pantallas de 1366px de ancho o menos). Ver Modified
  Capabilities arriba y design.md - Decisions.
- **Estilos** (pedido explícito del desarrollador): los 3 bloques de CSS que antes se inyectaban por JS
  (`$('<style>').appendTo('head')`) ahora viven como `<style>` literal dentro del control `HTMLBOX`
  `controlId` 170772619 (`#boxEstilosCalendarioAgenda`), oculto con jQuery en
  `iniciarAgendaEventoTickets()` en vez de con una regla CSS. Ver design.md - Decisions.
