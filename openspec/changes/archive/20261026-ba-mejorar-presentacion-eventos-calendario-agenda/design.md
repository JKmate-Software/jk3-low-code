## Context

`eventos/170421186-FORM_SCRIPTS.js` ya arma, en `mapearEventos()`, un objeto por evento de
FullCalendar con `title` (texto plano concatenado: ID + responsable + descripción) a partir de los
datos de `PROC_GET_EVTOS_X_USUARIO`/`PROC_GET_EVTOS_X_CLIENTE`. Hoy FullCalendar renderiza ese
`title` tal cual dentro de `fc-content`, sin ningún `eventContent` custom -- ver proposal.md (Why).
El color de fondo/borde de cada evento ya se resuelve aparte (capabilities
`color-evento-ticket-finalizado` y `pintar-eventos-cliente-ticket`) y no se toca.

## Goals / Non-Goals

**Goals:**
- Separar, en el momento de pintar cada evento, el ID/responsable/fecha que hoy viven concatenados en
  un solo `title`, para poder ubicarlos y tipografiarlos por separado dentro de `fc-event-main`.
- Mantener un único punto de armado del texto (`mapearEventos()`) como fuente de los datos crudos.

**Non-Goals:**
- No se rediseña el esquema de colores de evento.
- No se cambia qué datos trae `mapearEventos()` ni el orden en que arma `title`/`txtEvento` (el valor
  usado al autocompletar el campo al agendar sigue igual).
- No se introduce ninguna librería nueva (sigue siendo jQuery + FullCalendar ya presentes).

## Decisions

- **Separar las partes en origen, no con regex sobre `title` ya armado**: en `mapearEventos()`, en vez
  de parsear el string final del `title` con una expresión regular para volver a separar ID/
  responsable/descripción/fecha, se arman esos valores como campos independientes del objeto evento
  (`idTexto`, `responsableTexto` -- nombre de la agenda, `descripcionTexto` -- la fecha ya está
  disponible en `start`/`end` del propio objeto FullCalendar, no hace falta duplicarla) además de
  mantener `title` igual que hoy (usado como fallback/accesibilidad y por cualquier otro consumidor que
  lea `title`). Evita depender de un formato de texto frágil (un espacio o guion de más rompería el
  parseo) y el costo es mínimo: ya se conocen esas partes sueltas en el mismo punto donde hoy se
  concatenan.
  - **Gotcha real detectado durante la implementación**: `evento.NOMBRE_EVENTO` puede traer el mismo
    prefijo de ID ya concatenado al principio (ej. `"T#6127 - Test PW orden kanban ..."`), porque es el
    mismo texto autocompletado al agendar (`txtEvento`, ver proposal.md - Why) guardado tal cual. Si
    `descripcionTexto` se arma directo desde `NOMBRE_EVENTO` sin más, el ID queda duplicado (una vez en
    el bloque de ID, otra vez al principio de la descripción). `mapearEventos()` detecta y quita ese
    prefijo (`"idTexto - "`) de `descripcionTexto` antes de exponerlo, usando el mismo `idTexto` ya
    calculado -- no una heurística aparte.
  - Alternativa descartada: parsear `title` con regex dentro de `eventRender`. Más frágil (depende de
    que el formato de concatenación de `mapearEventos()` no cambie nunca) y reprocesa en cada render en
    vez de una sola vez al mapear.
- **Render custom vía `eventRender` de FullCalendar v4** (corrección respecto a la versión inicial de
  este documento, que citaba `eventContent` -- esa opción es de FullCalendar v5+; este formulario usa
  v4, confirmado en `170421186-FORM_SCRIPTS.js`): se agrega el callback `eventRender(info)` a la
  configuración de FullCalendar, y dentro de él se reemplaza `info.el` (el elemento ya creado para ese
  evento, antes de insertarse en el DOM) con 3 sub-bloques: fila superior con ID a la izquierda y fecha
  a la derecha (`.fc-content-fila-superior`), línea de responsable (`.fc-event-responsable`) y línea de
  descripción (`.fc-event-descripcion`) -- en vez de dejar que FullCalendar pinte el `title` plano por
  default. El espíritu de la decisión no cambia: los datos siguen separados en origen
  (`mapearEventos()`) y el contenido se arma una sola vez por evento, no se posprocesa después de que el
  usuario ya ve el texto plano.
  - Alternativa descartada: usar `eventRender` solo para hacer `$(info.el).find('.fc-title').text(...)`
    manipulando los nodos internos que FullCalendar ya generó. Más frágil (depende de la estructura
    interna de clases de FullCalendar v4) que reemplazar directamente el contenido del bloque de texto
    con el markup propio ya armado con las partes separadas.
  - **Gotcha real detectado durante la implementación**: FullCalendar v4 fuerza `white-space: nowrap` +
    `overflow: hidden` en `.fc-day-grid-event`/`.fc-time-grid-event` y en su `.fc-content` interno
    (pensado para el `title` plano de una sola línea de antes). Con un bloque de 3 filas, esas reglas
    tapaban por completo la línea del responsable/descripción -- no se veía nada de esa línea, aunque el
    DOM la tuviera. Se agregó `white-space: normal !important; overflow: visible !important;` sobre esos
    selectores (y se mantiene `overflow: hidden` + `text-overflow: ellipsis` solo en los spans
    individuales de responsable/descripción, no en el contenedor completo del evento).
- **Rango horario (`HH:mm - HH:mm`) formateado con `moment.js`** (ya usado en el formulario) a partir de
  `event.start`/`event.end` -- corrección respecto a la versión inicial de este documento, que proponía
  incluir la fecha (`DD/MM HH:mm`): el desarrollador pidió mostrar solo la hora de inicio y fin, sin
  fecha, ya que la fecha del evento ya es evidente por la columna/celda del calendario en la que está
  ubicado. Sin agregar ninguna dependencia nueva.
  - **Gotcha de layout**: el bloque de ID puede ser largo (`T#6127`) y el rango horario competir por el
    mismo renglón en vistas angostas (mensual). `.fc-content-fila-superior` usa `flex-wrap: wrap` para
    que, si ambos no entran en la misma línea, el rango horario baje a su propio renglón en vez de
    recortarse o forzar overflow horizontal -- pedido explícito del desarrollador.
- **Jerarquía tipográfica con CSS existente del formulario** (clases nuevas acotadas al contenido del
  evento, ej. `.fc-event-id`, `.fc-event-responsable`, `.fc-event-fecha`), sin tocar las clases que
  resuelven el color de fondo/borde del evento.
- **ID como badge + reordenamiento responsive con `order` de flexbox**: pedido explícito del
  desarrollador. `.fc-event-id` se estiliza como badge (fondo semitransparente `rgba(255,255,255,0.3)`
  -- se mantiene legible sobre cualquier color de evento sin depender de un color fijo -- más
  `border-radius`/`padding`), y `.fc-content-fila-superior` fija `order: 1` en el ID / `order: 2` en la
  fecha por default. Un media query `@media (max-width: 768px)` (mismo breakpoint que separa `col-md`
  en el resto del sistema) invierte esos `order` para que el rango horario aparezca primero en pantallas
  angostas. Usar `order` (no reordenar el DOM) evita duplicar lógica de armado de nodos entre vistas
  anchas y angostas -- un único árbol de nodos, el CSS decide el orden visual.
- **Responsable y descripción nunca se recortan a una sola línea**: a diferencia del enfoque inicial
  (ellipsis de una sola línea para ambos), el desarrollador pidió que el responsable se vea siempre
  completo (puede ocupar varias líneas) y que la descripción ocupe todo el espacio disponible del
  evento, recortando con ellipsis solo si no entra (se usa `-webkit-line-clamp: 3` en vez de una sola
  línea con `white-space: nowrap`).

- **`PROC_GET_EVTOS_X_USUARIO`/`PROC_GET_EVTOS_X_CLIENTE`/`PROC_GET_EVTOS_X_USU_CLIENTE` nunca
  devolvían `COD_RECLAMO`** (bug real preexistente, detectado durante la implementación -- no
  introducido por este change): los 3 procedures que alimentan el calendario ya devuelven
  `COD_ASIGNACION_JK3` en su `RETURNS`, pero jamás agregaron `COD_RECLAMO`, pese a que
  `EVENTOS.COD_RECLAMO` existe y ya se usa internamente en el `EXISTS` de `TICKET_FINALIZADO`. Esto era
  invisible antes de este change porque el `title` plano ya traía el `"#NNNNN - ..."` horneado dentro de
  `NOMBRE_EVENTO` (texto guardado tal cual al crear el evento) -- nunca dependía en los hechos de
  `evento.COD_RECLAMO` para mostrarse bien, aunque el código sí lo leyera. Al separar `idTexto` como
  campo independiente (para destacarlo visualmente aparte), todo evento de ticket quedaba sin ID
  (`idTexto` siempre `null`) porque el dato nunca llegaba del backend. Se agregó `COD_RECLAMO INTEGER`
  como última columna de salida en los 3 procedures
  (`db-scripts/agendaEventoTickets/aplicados/20261023-agregar-cod-reclamo-salida-evtos.sql`, confirmado
  y ejecutado por el desarrollador), sin tocar ningún parámetro de entrada ni columna de salida
  existente. Los webservices JK3 que los exponen usan `SELECT * FROM <procedure>(...)`, así que no hizo
  falta re-crear/re-linkear ningún webservice -- la columna nueva viaja automáticamente.

- **Reemplazo del cálculo dinámico de alto por `max-height` fijo** (pedido explícito del desarrollador,
  fuera del alcance original de este change -- modifica
  `agendaEventoTickets/panel-unificado-calendario`): se eliminaron `calcularAltoMaximoDisponible()`,
  `aplicarLimiteDeAltura()` y `aplicarAlturasDisponibles()` junto con todos sus call-sites (el listener
  de `resize`, el hook `datesRender`, la llamada inicial tras `calendar.render()` y la re-aplicación
  dentro de `cargarAgendasDeCrear()`), y se reemplazaron por dos reglas CSS estáticas:
  `.fc-scroller.fc-time-grid-container { max-height: 66vh; overflow-y: auto; }` (66vh, no 70vh --
  ajuste pedido por el desarrollador sobre el valor inicial) y `#panelAgendas .dataTables_scrollBody {
  max-height: 70vh; overflow-y: auto; }` (con `!important`, mismo motivo que el código JS que
  reemplazan: el CSS de la plantilla del Portal de Tickets pisa `overflow`/`max-height` de `.card` con
  una regla más específica).
  - **Breakpoint adicional para pantallas de resolución chica** (pedido explícito del desarrollador,
    ej. notebooks 1366x768): `@media (max-width: 1366px)` reduce ambos topes a `50vh`
    (`.fc-scroller.fc-time-grid-container`) y `53vh` (`.dataTables_scrollBody`), dejando más lugar al
    resto de la página en pantallas chicas. Mismo mecanismo que el breakpoint de 768px ya usado para
    el orden del badge/fecha (`.fc-content-fila-superior`) -- una regla CSS más, sin lógica JS nueva.
- **Estilos movidos de `$('<style>').appendTo('head')` (JS) a un control `HTMLBOX` con un `<style>`
  plano** (pedido explícito del desarrollador -- "que quede liviano el código"): los 3 bloques de CSS
  que antes se armaban e inyectaban programáticamente dentro de `iniciarAgendaEventoTickets()`
  (resaltado de fin de semana, jerarquía visual del contenido del evento, alturas fijas de scroll)
  ahora viven como texto literal `<style>...</style>` en la propiedad `TEXTO` de un control `HTMLBOX`
  (`controlId` 170772619, `ID` HTML `boxEstilosCalendarioAgenda`), sin guardia por id ni lógica de
  reinyección en el JS -- el control ya existe una sola vez por compilación.
  - **Alternativa probada y descartada: `CSSBOX`** (`cod_tipo_control` 31, pensado específicamente para
    esto). Se descartó porque el compilador le agrega, además del `<styles>` real, un
    `<div class="form-group CONTROL-BOX">` con un encabezado/placeholder ("CSS BOX") que SÍ queda
    visible en tiempo de ejecución para el usuario final -- confirmado por el desarrollador, no es solo
    un artefacto del editor. Una regla CSS para ocultarlo (`display: none !important` por su propio
    `data-COD_PROCESO_SISTEMA_CONTROL`) tampoco alcanzó a ocultarlo en la instancia real. `HTMLBOX` no
    agrega ningún encabezado ni placeholder propio -- vuelca `TEXTO` tal cual dentro de su `div`
    (confirmado releyendo `form.html` tras compilar), así que el `<style>` queda ahí sin nada alrededor
    que esconder por CSS.
  - El control en sí (el `div#boxEstilosCalendarioAgenda` que envuelve el `<style>`) igual necesita no
    verse -- se oculta con jQuery en `iniciarAgendaEventoTickets()`
    (`$('#boxEstilosCalendarioAgenda').closest('.form-group').hide()`), no con una regla CSS, para no
    repetir el problema de especificidad/orden de carga que falló con el CSSBOX.
  - Alternativa descartada: mantener los estilos armados a mano en JS. Descartada por pedido explícito
    del desarrollador de aligerar el código del evento.
  - **Funcionalidad que se pierde con este reemplazo** (aceptada explícitamente por el desarrollador):
    la compensación de `padding-right` en la fila "Todo el día" para alinearla con la scrollbar de la
    grilla horaria cuando aparece (el cálculo dinámico la replicaba a mano, ver código removido); y la
    garantía de "la página nunca genera scroll vertical sin importar cuántas agendas haya" (ahora cada
    panel tiene su propio tope fijo de 70vh, independiente del otro -- con ambos llenos al mismo tiempo
    la página sí podría generar scroll vertical si 70vh + 70vh + chrome de la plantilla excede el alto
    de la ventana).
  - Alternativa descartada: mantener el cálculo dinámico y solo ajustar sus valores. Descartada porque
    el pedido explícito fue remover el cálculo automático, no ajustarlo.

## Risks / Trade-offs

- [Un evento sin `COD_RECLAMO` ni `COD_ASIGNACION_JK3` (si existiera) no tendría ID para destacar] →
  el render custom debe omitir limpiamente el bloque de ID cuando no hay prefijo, sin dejar un hueco
  vacío ni romper el layout de las otras dos partes.
- [Textos de responsable/descripción muy largos en la vista mensual, donde cada celda de evento es
  angosta] → usar recorte con ellipsis (`text-overflow: ellipsis`, ya patrón común en el resto del
  formulario) en vez de wrap libre, para no romper la altura de la fila del calendario.
- [Cambiar `eventContent` podría afectar al click-through ya probado por
  `agendaEventoTickets/soporte-eventos-tarea` y `pintar-eventos-cliente-ticket`] → el nuevo nodo debe
  seguir siendo hijo del mismo elemento de evento que FullCalendar engancha para el click (no se toca
  `eventClick`), y se valida manualmente que el click sobre cualquiera de las 3 partes nuevas sigue
  abriendo/editando el evento igual que antes.

## Migration Plan

Cambio de JS de evento ya existente (`FORM_SCRIPTS`) + CSS acotado al formulario -- se edita
directamente el `.js`/CSS correspondiente y se corre `compilar_y_previsualizar` al final del lote de
cambios, según el protocolo del formulario. Sin cambios de BD, sin rollout gradual: al compilar, el
nuevo render aplica a todos los eventos existentes del calendario de inmediato. Rollback simple:
revertir el archivo `.js`/CSS editado y volver a compilar.
