## 1. Separar ID/responsable en el mapeo de eventos

- [x] 1.1 En `eventos/170421186-FORM_SCRIPTS.js`, función `mapearEventos()`: agregar al objeto de
      evento los campos `idTexto` (`#COD_RECLAMO` o `T#COD_ASIGNACION_JK3`, según corresponda),
      `responsableTexto` (nombre de la agenda) y `descripcionTexto` (`NOMBRE_EVENTO`) como propiedades
      independientes, sin modificar el armado existente de `title`/`txtEvento`. Verificar imprimiendo
      por consola (`console.log`) el objeto resultante para un evento de ticket y uno de tarea,
      confirmando que `idTexto`/`responsableTexto`/`descripcionTexto` traen el valor esperado y que
      `title` sigue siendo idéntico al actual.
      (Fix real detectado con datos de la instancia: `NOMBRE_EVENTO` puede traer el mismo prefijo de ID
      ya concatenado -- ej. `"T#6127 - Test PW orden kanban ..."` -- lo que duplicaba el ID en la línea
      de descripción. `descripcionTexto` ahora quita ese prefijo (`idTexto + ' - '`) si está presente,
      usando el mismo `idTexto` ya calculado. Ver design.md - Decisions.)
- [x] 1.2 Editar el `.js` directo (evento ya existente, no requiere `crear_evento_*`) y correr
      `compilar_y_previsualizar` para el formulario `170421186-agendaEventoTickets`. Verificar
      `exitoso: true` en la respuesta antes de seguir.

## 2. Render custom del contenido del evento (`eventRender`, FullCalendar v4)

- [x] 2.1 En la configuración de FullCalendar de `FORM_SCRIPTS.js`, agregar el callback `eventRender(info)`
      que arme con jQuery, dentro de `info.el`, un nodo con: fila superior con `idTexto` a la izquierda y
      el rango horario `HH:mm - HH:mm` (`event.start`/`event.end`, formateado con `moment.js`, sin fecha)
      a la derecha, debajo `responsableTexto` en su propia línea, y debajo de esa la línea de
      `descripcionTexto`. Verificar releyendo el `ID` del control de calendario en `form.html` tras
      compilar y confirmando que el markup generado incluye los 4 bloques esperados.
      (Ajuste pedido por el desarrollador sobre la versión inicial: la fila superior no mostraba fecha,
      solo hora; y, si el rango horario no entra en el mismo renglón que el ID, debe bajar a su propio
      renglón -- ver `flex-wrap: wrap` en `.fc-content-fila-superior`, design.md - Decisions.)
      (Nota: este evento JS no queda embebido en `form.html` -- la plataforma lo sirve aparte, igual que
      `mapearEventos()` tampoco aparece ahí antes de este cambio -- la verificación en frío se hizo
      releyendo `eventos/170421186-FORM_SCRIPTS.js` tras compilar.)
- [x] 2.2 Omitir limpiamente el bloque de ID cuando `idTexto` no esté presente (evento sin ticket ni
      tarea asociados), sin dejar un hueco vacío en el layout. Resuelto en el propio `eventRender`
      (el `<span class="fc-event-id">` solo se agrega si `idTexto` es truthy) -- pendiente de
      confirmación visual del desarrollador (ver sección 5/6 de verificación).
- [x] 2.3 Agregar las clases CSS acotadas al formulario (`.fc-event-id`, `.fc-event-responsable`,
      `.fc-event-descripcion`, `.fc-event-fecha`, `.fc-content-fila-superior`) para la jerarquía
      tipográfica (ID con mayor peso/contraste, responsable con más peso que descripción), sin tocar las
      clases que resuelven color de fondo/borde del evento.
      (Fix real detectado con el desarrollador probando en la instancia: FullCalendar v4 fuerza
      `white-space: nowrap` + `overflow: hidden` en `.fc-day-grid-event`/`.fc-time-grid-event` y su
      `.fc-content` interno -- con eso, la línea de responsable/descripción quedaba completamente
      invisible, no solo recortada. Se agregó `white-space: normal !important; overflow: visible
      !important;` sobre esos selectores. Ver design.md - Decisions.)
      (Ajuste pedido por el desarrollador sobre la versión inicial: el responsable NUNCA se recorta --
      se ve completo aunque ocupe varias líneas (`white-space: normal`, sin ellipsis) -- y la descripción
      ocupa todo el espacio disponible del evento, recortando con ellipsis solo si no entra
      (`-webkit-line-clamp: 3` en vez de una sola línea con `nowrap`).)
- [x] 2.5 `.fc-event-id` como badge (fondo semitransparente, `border-radius`, `padding`) -- pedido del
      desarrollador. Agregar `order` de flexbox en `.fc-content-fila-superior` (ID antes que rango
      horario por default) más un `@media (max-width: 768px)` que invierte ese `order` para que el rango
      horario aparezca primero en pantallas angostas. Verificar en frío releyendo
      `eventos/170421186-FORM_SCRIPTS.js` tras compilar que el media query y los `order` quedaron
      persistidos.
- [x] 2.4 Compilar con `compilar_y_previsualizar` y verificar en frío que el `eventRender` quedó
      persistido en `eventos/170421186-FORM_SCRIPTS.js`.

## 3. Fix de BD: COD_RECLAMO faltante en los procedures de eventos

- [x] 3.1 Bug real preexistente detectado durante la implementación (no introducido por este change):
      `PROC_GET_EVTOS_X_USUARIO`, `PROC_GET_EVTOS_X_CLIENTE` y `PROC_GET_EVTOS_X_USU_CLIENTE` nunca
      devolvían `COD_RECLAMO` en su `RETURNS` (sí devuelven `COD_ASIGNACION_JK3`), dejando sin ID visible
      a todo evento de ticket una vez separado del texto plano (`idTexto` siempre `null` para tickets).
      Escribir el script en `db-scripts/agendaEventoTickets/pendientes/<nombre>.sql` agregando
      `COD_RECLAMO INTEGER` como columna de salida en los 3 procedures, sin tocar parámetros de entrada
      ni columnas de salida existentes.
- [x] 3.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de ejecutarlo
      (regla dura de `CLAUDE.md` - "Seguridad de datos"). Confirmado y ejecutado por el desarrollador;
      movido a `db-scripts/agendaEventoTickets/aplicados/20261023-agregar-cod-reclamo-salida-evtos.sql`.
      Verificado con `extract_ddl`/`query_database` que `PROC_GET_EVTOS_X_USUARIO` ya devuelve
      `COD_RECLAMO` correctamente para eventos reales de la instancia.

## 4. Alturas de scroll fijas (reemplazo del cálculo dinámico, pedido fuera del alcance original)

- [x] 4.1 Quitar `calcularAltoMaximoDisponible()`, `aplicarLimiteDeAltura()` y
      `aplicarAlturasDisponibles()` de `FORM_SCRIPTS.js`, junto con todos sus call-sites: la llamada
      inicial tras `calendar.render()`, el hook `datesRender`, el listener de `resize`
      (`_resizeTimeoutCalendario`), y la re-aplicación dentro de `cargarAgendasDeCrear()`. Verificar con
      `grep` que no queda ninguna referencia a esos 3 nombres ni a la variable `$calendarWrapper` (que
      quedaba sin uso).
- [x] 4.2 Agregar CSS estático: `.fc-scroller.fc-time-grid-container { max-height: 66vh; overflow-y:
      auto; }` (66vh, ajustado desde 70vh por pedido del desarrollador) y `#panelAgendas
      .dataTables_scrollBody { max-height: 70vh; overflow-y: auto; }`, ambos con `!important` (la
      plantilla del Portal de Tickets pisa `overflow`/`max-height` de `.card` con una regla más
      específica, mismo motivo que ya forzaba `!important` en el código JS removido).
- [x] 4.3 Compilar con `compilar_y_previsualizar` y verificar en frío que el CSS quedó persistido y que
      no sobrevive ninguna referencia a las funciones removidas (ver task 4.5 -- el CSS terminó
      viviendo en un `<style>` plano dentro de un control HTMLBOX, no en un `<style>` inyectado por JS).
- [x] 4.4 Actualizar la capability `agendaEventoTickets/panel-unificado-calendario` (ya archivada, fuera
      del alcance original de este change) con un delta `MODIFIED Requirements` reflejando el nuevo
      mecanismo de alto fijo en vez del cálculo dinámico -- ver
      `specs/agendaEventoTickets/panel-unificado-calendario/spec.md` de este change y proposal.md
      (Modified Capabilities).
- [x] 4.5 Mover los 3 bloques de CSS que vivían en `$('<style>').appendTo('head')` dentro de
      `FORM_SCRIPTS.js` (resaltado de fin de semana, jerarquía visual del contenido del evento, y las
      alturas fijas de 4.2) a un `<style>` plano, texto literal, dentro de un control `HTMLBOX` del
      formulario -- pedido explícito del desarrollador para aligerar el código JS. Crear el control
      (`crear_control`, tipo `HTMLBOX`, propiedad `ID` = `boxEstilosCalendarioAgenda`, propiedad `TEXTO`
      = `<style>...</style>` con todo el CSS), quitar los 3 bloques de inyección por JS (junto con sus
      guardias por id, ya innecesarias), compilar y verificar en frío que `form.html` vuelca el
      `<style>` tal cual dentro del `div#boxEstilosCalendarioAgenda`.
      (Intento previo descartado: un control `CSSBOX` -- el tipo pensado específicamente para esto --
      pero el compilador le agrega un `<div class="form-group CONTROL-BOX">` con un encabezado/
      placeholder ("CSS BOX") que quedaba visible en tiempo de ejecución para el usuario final, y una
      regla CSS para ocultarlo no alcanzó a esconderlo en la instancia real -- confirmado por el
      desarrollador. `HTMLBOX` no agrega ningún encabezado/placeholder propio. Ver design.md -
      Decisions.)
- [x] 4.6 Ocultar el `div#boxEstilosCalendarioAgenda` (el `HTMLBOX` en sí, no el `<style>` que contiene)
      con jQuery en `iniciarAgendaEventoTickets()` --
      `$('#boxEstilosCalendarioAgenda').closest('.form-group').hide()` -- en vez de con una regla CSS,
      para no repetir el problema de especificidad que falló con el CSSBOX. Compilar y verificar en
      frío que la línea quedó persistida en `eventos/170421186-FORM_SCRIPTS.js`.
- [x] 4.7 Agregar `@media (max-width: 1366px)` (pantallas de resolución chica, ej. notebooks 1366x768 --
      pedido explícito del desarrollador) que reduce los topes de 4.2 a `max-height: 50vh` en
      `.fc-scroller.fc-time-grid-container` y `max-height: 53vh` en `#panelAgendas
      .dataTables_scrollBody`. Compilar y verificar en frío que el nuevo breakpoint quedó persistido en
      el `<style>` del `HTMLBOX`.

## 5. Verificación de no regresión

- [x] 5.1 Confirmar que el color de fondo/borde de eventos ya coloreados (finalizado, cliente en otra
      agenda, tarea) no cambió tras el nuevo render -- comparar visualmente contra el comportamiento
      previo al cambio para al menos un evento de cada tipo de color. Confirmado por el desarrollador.
- [x] 5.2 Confirmar que el click sobre cualquiera de los 3 bloques nuevos (ID, rango horario, responsable)
      sigue abriendo/editando el evento igual que antes del cambio, para un evento de ticket y uno de
      tarea. Confirmado por el desarrollador.
- [x] 5.3 Confirmar que, con `#panelCalendarioAgenda` y `#panelAgendas` llenos al mismo tiempo (ambos
      cerca de su tope de 70vh), la página no termina generando scroll vertical por la suma de ambos
      topes + el chrome de la plantilla -- riesgo aceptado explícitamente en design.md (Risks/Trade-offs)
      al reemplazar la coordinación dinámica anterior, pero conviene confirmarlo en un caso real.
      Confirmado por el desarrollador.

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): se agregó el describe "jerarquía visual del contenido del
      evento (ba-mejorar-presentacion-eventos-calendario-agenda)" en
      `playwright/specs/agendaEventoTickets.spec.js` con casos para: evento de ticket (`#`) con ID/rango
      horario/responsable/descripción en bloques y orden esperados; evento de tarea (`T#`); descripción
      cuyo `NOMBRE_EVENTO` ya trae el prefijo de ID duplicado (no debe repetirse); evento sin ticket ni
      tarea (sin hueco vacío donde iría el ID); evento ya coloreado como finalizado (color no cambia); y
      click sobre el evento (sigue abriendo el modal de edición). Corrido con el toolchain externo
      (`node .../cli.js test ... -g "jerarquía visual del contenido del evento"`): **5/6 pasan.**
      El que falla ("click en el evento sigue abriendo el modal...") también falla de forma idéntica en
      un test YA EXISTENTE sin tocar ("click en un evento existente sigue abriendo el modal en modo
      edición", línea ~284) -- confirmado corriéndolo aislado: mismo timeout esperando el propio
      `.fc-event`, antes de llegar siquiera al click. Es un problema del entorno/backend actual (no
      causado por este change) -- no se intentó arreglar, queda fuera de alcance.
      (Ajustes reales hechos en el spec durante la corrida: el test de click le faltaban los mocks de
      `PROC_GET_EVENTO_X_CODIGO`/`PROC_GET_EVENTO_ASISTENTES` -- agregados con un único handler
      combinado, no 2 `mockearWebservice` separados, mismo patrón que el test ya existente, por el
      gotcha ya documentado de que un handler nuevo que no matchea "se come" la request en vez de caer
      al handler viejo. El assert de alineación ID/fecha en la misma fila por posición en píxeles
      resultó no determinístico entre llamadas sucesivas a `boundingBox()` en este entorno -- se
      reemplazó por una verificación estructural del DOM (`.fc-content-fila-superior` tiene a
      `.fc-event-id` y `.fc-event-fecha` como únicos hijos, en ese orden).)
- [x] 6.2 Verificación manual: el desarrollador confirma visualmente (preferentemente con captura) la
      distribución del contenido del evento en las 3 vistas del calendario (mensual, semanal, diaria) --
      incluyendo que el ID se ve como badge para eventos de ticket y de tarea, que el rango horario baja
      de línea cuando no entra junto al ID, que responsable/descripción ya no se cortan de forma abrupta,
      que el bloque de descripción ocupa el alto disponible del evento, que en viewport angosto (≤768px)
      el rango horario aparece antes que el badge del ID, y que tanto la grilla horaria del calendario
      como `#panelAgendas` topean su scroll correctamente -- ya que la legibilidad del layout en celdas
      angostas y el comportamiento de scroll son aspectos visuales que el spec de Playwright no puede
      evaluar por sí solo. Confirmado por el desarrollador en la instancia real ("ya quedo todo, ya lo
      revise").
