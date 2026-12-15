## 1. Relevamiento técnico previo

- [x] 1.1 En `abm/detalleTicketInterno`, identificar el webservice/procedure exacto invocado por
      `recargarInformacionAgenda()` (evento `170421176-FORM_SCRIPTS.js`) y confirmar si ya devuelve
      `COD_ASIGNACION_JK3` por fila. Verificar completado: el nombre del objeto y sus parámetros de
      entrada/salida quedan documentados en el PR/commit de esta tarea.
      **Relevado**: `PROC_GET_AGENDAS_TICKET_ADMIN(P_COD_RECLAMO INTEGER)` (ver
      `dependencias/webservices/PROC_GET_AGENDAS_TICKET_ADMIN.md` de `detalleTicketInterno`), hoy
      retorna `ESTA_AGENDADO, COD_EVENTO, COD_AGENDA, EVENTO, DESCRIPCION, FECHA_EVENTO,
      FECHA_HASTA, TODO_DIA, REALIZADO, COD_USUARIO_AGENDA, USUARIO_AGENDA, COD_USUARIO_CREADOR,
      USUARIO_CREADOR, COD_MENSAJE_CLIENTE, FECHA_MENSAJE` -- NO incluye `COD_ASIGNACION_JK3` ni
      `COLOR_PERFIL_JK`. Ambas columnas ya existen en el origen (`EVENTOS.COD_ASIGNACION_JK3`,
      `USUARIOS.COLOR_PERFIL_JK`, esta última vía el join ya existente a `UA` en el procedure), así
      que agregarlas es solo extender el `SELECT`/`RETURNS`, sin cambios de esquema.
- [x] 1.2 Confirmar con el desarrollador si `dashboardTicketsInterno` (referencia usada en las
      specs de este change, función `getIniciales`/`COLOR_PERFIL_JK` de
      `eventos/170421174-FORM_SCRIPTS.js`) sigue siendo la referencia correcta para el avatar, dado
      que `dashboardDesarrollo` (sí montado en este checkout) tiene una implementación propia
      distinta. Verificar completado: confirmación explícita registrada antes de tocar código.
      **Confirmado por el desarrollador**: usar el patrón ya implementado en
      `eventos/170421183-FORM_SCRIPTS.js` de `misTareas` (`getIniciales` línea 313, uso con
      `COLOR_PERFIL_JK || '#3B82F6'` en líneas 465/671/1869) — `dashboardTicketsInterno` no está
      montado en este checkout pero misTareas ya clona ese mismo patrón.

## 2. "Otras tareas del ticket" en misTareas — estilo consistente

- [x] 2.1 Con `modificar_control` sobre `CONTROL_FORM_17042386` (panel "Otras tareas del ticket" en
      `abm/misTareas`), aplicar la clase de encabezado `card-header-columna-derecha` y agregar un
      icono propio en el header, replicando la estructura de `card-historial` en
      `abm/detalleTicketInterno`. Verificar completado: `compilar_y_previsualizar` exitoso y
      relectura de `form.html` mostrando el nuevo markup del header.
      **Nota de implementación**: el control nativo PANEL (`COD_TIPO_CONTROL` 11) no expone ninguna
      propiedad que agregue una clase al `.card-header` generado -- `CLASE` solo llega al `.card`
      contenedor (confirmado comparando `CONTROL_FORM_17042380`/`17042425` con `CLASE:
      "panel-sin-header"` en dos formularios distintos, que terminan en el `.card`, nunca en el
      header). Se resolvió con: (1) `TITULO` = `<i class="icon-list"></i>Otras tareas del ticket`
      (icono distinto a los demás paneles de esta columna; `icon-clipboard-list` no entraba en el
      límite de 50 caracteres de `TITULO`); (2) una línea JS en
      `eventos/170421183-FORM_SCRIPTS.js` que agrega la clase `card-header-columna-derecha` al
      `.card-header` real en runtime; (3) CSS en el `<style>` ya existente de
      `CONTROL_FORM_17042396` para la tipografía (`font-weight:700` del título, ícono en
      `text-secondary`). Verificado con `compilar_y_previsualizar` (exitoso) y relectura fresca de
      `form.html`/`eventos/170421183-FORM_SCRIPTS.js` (nota: la primera lectura post-compilación del
      VFS mostró contenido viejo -- confirmado como lectura en caché momentánea, no error de
      compilación, al confirmar el HTML actualizado directo contra `PROCESOS_SISTEMAS.HTML` en BD y
      al re-leer el archivo).
- [x] 2.2 Editar `eventos/170421183-FORM_SCRIPTS.js` (función `cargarPendientes`) para que el
      mensaje "No hay otras tareas asociadas al ticket." quede alineado a la derecha. Verificar
      completado: `compilar_y_previsualizar` exitoso tras el cambio.
      **Redirigido por el desarrollador durante la implementación**: en vez de alinear el mensaje a
      la derecha dentro de `#lista-pendientes` (redacción original de la task/spec), el desarrollador
      pidió moverlo al header del panel, igual que el resto de los paneles de esa columna (span
      `sin-informacion-columna-derecha`-like). Implementado: `span#otras-tareas-sin-info` agregado
      por JS dentro del slot `.ms-auto.pe-2` del header (mismo mecanismo que la clase
      `card-header-columna-derecha` de 2.1), con texto fijo "No hay otras tareas asociadas al
      ticket." que `cargarPendientes()` muestra/oculta según haya o no resultados; `#lista-pendientes`
      ahora solo contiene las filas de tareas (o queda vacío). Spec
      `misTareas/panel-otras-tareas-estilo-consistente` actualizada para reflejar este
      comportamiento. Verificado con `compilar_y_previsualizar` + relectura fresca.

## 3. Panel "Agenda / planificación" en misTareas

- [x] 3.1 Ajustar (o agregar parámetro a) el webservice que alimenta la agenda para que, invocado
      desde `abm/misTareas`, filtre por `COD_ASIGNACION_JK3 = :COD_ASIGNACION` de la tarea abierta.
      Si requiere DDL/alteración de SP, escribir el script en
      `db-scripts/misTareas/pendientes/<nombre>.sql` (ver `db-scripts/README.md`) y esperar
      confirmación del desarrollador antes de aplicarlo. Verificar completado: script presente en
      `pendientes/` o, si no aplica DDL, nota explícita de que el filtro se resuelve con un
      parámetro ya existente.
      **Resuelto en conjunto con 4.1** (es el mismo objeto de BD): el desarrollador confirmó
      ubicar el script en `db-scripts/detalleTicketInterno/pendientes/` (formulario dueño del
      procedure) en vez de duplicarlo por formulario. `CREATE OR ALTER PROCEDURE
      PROC_GET_AGENDAS_TICKET_ADMIN` agrega el parámetro opcional `P_COD_ASIGNACION_JK3` (default
      NULL, sin romper la llamada actual de `detalleTicketInterno`) y expone `COD_ASIGNACION_JK3`/
      `COLOR_PERFIL_JK` en el `RETURNS`. El desarrollador ejecutó el script manualmente y lo
      confirmó; verificado con `extract_ddl` contra la base y movido a
      `db-scripts/detalleTicketInterno/aplicados/20261022-alter-proc-get-agendas-ticket-admin-filtro-asignacion-jk3.sql`.
- [x] 3.2 Con `crear_control`, agregar el panel "Agenda / planificación" al modal de detalle de
      tarea de `abm/misTareas`, clonando la estructura de `card-agenda` de
      `abm/detalleTicketInterno` (encabezado con icono, contador, lista desplazable). Verificar
      completado: `compilar_y_previsualizar` exitoso y relectura de `form.html` mostrando el nuevo
      control.
      **Implementado** como HTMLBOX nuevo (`card-agenda-tarea`, control 170772607) hijo de
      `CONTROL_FORM_17042382`, con markup propio (no un PANEL tipo 11) -- a diferencia de la task
      2.1, acá se controla el HTML desde cero, así que `card-header-columna-derecha` va literal en
      el header sin necesitar el workaround JS. Icono `icon-calendar-clock` (mismo que
      `detalleTicketInterno`, mismo concepto). IDs internos (`agenda-lista`, `agenda-contador`)
      iguales a los de `detalleTicketInterno` para facilitar el clonado de JS en 3.3 (sin colisión:
      cada formulario es un DOM aislado). Verificado con `compilar_y_previsualizar` + relectura de
      `form.html` (nota: el primer intento de relectura tras compilar mostró contenido viejo del VFS
      -- igual que en 2.1, resuelto reintentando la lectura unos segundos después; confirmado además
      contra `PROCESOS_SISTEMAS.HTML` en BD). El desarrollador confirmó explícitamente mantener este
      control como HTMLBOX suelto (no envuelto en un PANEL tipo 11 como sus hermanos de columna) --
      inconsistencia estructural reconocida y aceptada a cambio de controlar el HTML del header
      directamente sin el workaround JS de 2.1; pidió además revisar que el padding quede
      consistente con los demás paneles de la columna (sin verificación visual confirmada todavía,
      ver sección 7).
      **Redirigido por el desarrollador**: el botón "Agendar" (antes en el panel "Acciones", control
      BUTTON `btnAgendarTarea`/170772599) se movió DENTRO de este panel como pie (mismo patrón que
      "Agendar ticket" en `card-agenda` de `detalleTicketInterno`), en vez de omitirse como se había
      hecho en la primera versión de esta task. El control BUTTON original se eliminó
      (`eliminar_control`) y se agregó un botón HTML plano (`div#btn-ver-agenda`, `onclick`) dentro
      del HTMLBOX, llamando a una función nueva `abrirModalAgendaTarea()` en
      `eventos/170421183-FORM_SCRIPTS.js` con la misma lógica que tenía el evento CLICK del control
      eliminado. El toggle de visibilidad por tarea finalizada/archivada
      (`misTareas/agendar-evento-tarea`) se migró del selector `#btnAgendarTarea` al nuevo
      `#btn-ver-agenda`. Spec `misTareas/panel-agenda-planificacion-tarea` actualizada con un
      requirement nuevo para este botón.
      **Segunda corrección del desarrollador**: el HTMLBOX suelto (control 170772607, decisión
      aceptada más arriba) terminó generando el mismo problema de espaciado/padding que motivó la
      pregunta -- el desarrollador pidió revertir y usar un PANEL tipo 11 como sus hermanos. Control
      170772607 eliminado; reemplazado por PANEL nuevo `panel-agenda-tarea` (170772608, `ORDEN: 4`)
      con un HTMLBOX hijo (170772609) para `#agenda-lista` + el botón "Agendar". Mismo workaround JS
      que 2.1 para la clase `card-header-columna-derecha` y, además, para inyectar el badge
      `#agenda-contador` en el slot `.ms-auto.pe-2` (vacío por defecto en un PANEL nuevo). Icono
      inicial `icon-clock` (sustituto temporal: `icon-calendar-clock` + el texto completo del panel
      no entraban en el límite de 50 caracteres de `TITULO`). Verificado con
      `compilar_y_previsualizar` + relectura fresca confirmando estructura idéntica a sus tres
      hermanos PANEL (mismo wrapper sin margen inline, mismo `card-body` con `padding:15px 0`).
      **Corrección del desarrollador ("arregla y deja bien el ícono")**: `icon-clock` no era el
      ícono correcto -- se quería `icon-calendar-clock` igual que `detalleTicketInterno`. Resuelto
      dejando `TITULO` en texto plano ("Agenda / planificación") e inyectando el ícono + el mismo
      wrapper `<span class="fw-bold d-flex align-items-center gap-2">` por JS
      (`$('#panel-agenda-tarea-TITLE').html(...)`, mismo bloque que el workaround de
      `card-header-columna-derecha`), evitando así el límite de 50 caracteres de `TITULO`.
      Verificado con `compilar_y_previsualizar` + relectura fresca.
- [x] 3.3 Con `crear_evento_control` (o edición directa si el evento ya existe tras 3.2), clonar
      `cargarInformacionAgenda`/`recargarInformacionAgenda` hacia `eventos/170421183-*.js`, llamando
      al webservice ajustado en 3.1 con el filtro de tarea. Verificar completado:
      `compilar_y_previsualizar` exitoso y el panel muestra agendas filtradas al abrir una tarea con
      agendas propias.
      **Implementado** en `eventos/170421183-FORM_SCRIPTS.js` (edición directa del evento ya
      existente, no uno nuevo): `recargarInformacionAgenda()` llama a
      `PROC_GET_AGENDAS_TICKET_ADMIN` con `P_COD_RECLAMO: codReclamo, P_COD_ASIGNACION_JK3:
      COD_ASIGNACION`, invocada desde `verDetalleTarea` junto a `cargarPendientes()`.
      `formatearFechaCompleta`/`formatearHora` se reutilizan de `Plantillas/Portal de Tickets/
      plantilla.js` (ya usado por `misTareas` -- confirmado que `formatearFecha` ya se llama en el
      archivo). Pendiente de verificación visual manual con datos reales (sección 7).

## 4. Panel "Agenda / planificación" en detalleTicket

- [x] 4.1 Ajustar (o agregar parámetro a) el webservice que alimenta la agenda para que, invocado
      desde `abm/detalleTicket`, filtre por `COD_ASIGNACION_JK3 IS NULL`. Si requiere DDL/alteración
      de SP, escribir el script en `db-scripts/detalleTicket/pendientes/<nombre>.sql` y esperar
      confirmación del desarrollador antes de aplicarlo. Verificar completado: script presente en
      `pendientes/` o nota de que el filtro ya es posible con el procedure existente.
      **Resuelto junto con 3.1** -- ver nota ahí. El parámetro opcional `P_SOLO_SIN_ASIGNACION_JK3`
      (default NULL; `= 1` filtra `COD_ASIGNACION_JK3 IS NULL`) quedó agregado en el mismo
      `CREATE OR ALTER PROCEDURE`, ya aplicado y archivado.
- [x] 4.2 Con `crear_control`, agregar el panel "Agenda / planificación" a `abm/detalleTicket`,
      clonando la estructura de `card-agenda` de `abm/detalleTicketInterno`. Verificar completado:
      `compilar_y_previsualizar` exitoso y relectura de `form.html` mostrando el nuevo control.
      **Ya existía** -- al explorar el formulario para esta task se encontró que `CONTROL_FORM_1704235`
      (el HTMLBOX de toda la columna derecha) ya tiene el markup completo de "Card 3: Agenda /
      planificación" (`id="card-agenda"`, `card-header-columna-derecha`, `agenda-contador`,
      `agenda-lista`), aparentemente de un change anterior (`ba-compactar-paneles-vacios-columna-derecha`).
      No fue necesario crear ningún control nuevo.
- [x] 4.3 Con `crear_evento_control` (o edición directa si el evento ya existe tras 4.2), clonar
      `cargarInformacionAgenda`/`recargarInformacionAgenda` hacia los eventos de
      `abm/detalleTicket`, llamando al webservice ajustado en 4.1 con el filtro de ticket.
      Verificar completado: `compilar_y_previsualizar` exitoso y el panel muestra solo agendas sin
      `COD_ASIGNACION_JK3` al abrir un ticket con ambos tipos de agenda.
      **También ya existía** (`cargarInformacionAgenda`/`recargarInformacionAgenda` en
      `eventos/170421168-FORM_SCRIPTS.js`, invocada desde `170421168-FORM_ONLOAD.js`). Único cambio
      real de esta task: agregar `P_SOLO_SIN_ASIGNACION_JK3: 1` a la llamada de
      `recargarInformacionAgenda()` para aplicar el filtro nuevo. Verificado con
      `compilar_y_previsualizar` + relectura fresca del `.js` compilado. Pendiente verificación
      visual con datos reales (sección 7).

## 5. Avatar + iniciales en los tres paneles de agenda

- [x] 5.1 En `eventos/170421176-FORM_SCRIPTS.js` (`abm/detalleTicketInterno`), reemplazar el badge
      `badge-counter`/`badge-counter-verde` de `cargarInformacionAgenda` por el avatar circular
      (`getIniciales(USUARIO_AGENDA)` + fondo `COLOR_PERFIL_JK` o `#3B82F6`), usando la
      implementación de referencia confirmada en 1.2. Verificar completado:
      `compilar_y_previsualizar` exitoso y el panel de agenda muestra avatares en vez de badges.
      **Ajuste de implementación**: este archivo ya tenía una función local equivalente,
      `obtenerIniciales(nombre)` (línea ~800, usada en el avatar del chat de mensajes), con la misma
      lógica que `getIniciales` de misTareas salvo el valor de fallback (`'??'` en vez de `'-'`). En
      vez de agregar una segunda función duplicada en el mismo archivo, se reusó `obtenerIniciales`
      ya existente para el avatar de agenda -- mismo patrón conceptual (iniciales + `COLOR_PERFIL_JK`
      con fallback `#3B82F6`) confirmado en 1.2, sin duplicar lógica dentro del mismo `FORM_SCRIPTS.js`.
      Verificado con `compilar_y_previsualizar` + relectura fresca confirmando que ya no quedan
      referencias a `badge-counter`/`badge-counter-verde`.
- [x] 5.2 Replicar el mismo reemplazo de avatar en los paneles clonados de `misTareas` (tarea 3.3)
      y `detalleTicket` (tarea 4.3), reutilizando `getIniciales` tal como ya está implementado en
      `eventos/170421183-FORM_SCRIPTS.js` de `misTareas`. Verificar completado:
      `compilar_y_previsualizar` exitoso en ambos formularios con avatares visibles.
      En `misTareas` se usó su propio `getIniciales` (ya existente). En `detalleTicket` también
      existía ya un `obtenerIniciales` local (misma lógica, mismo criterio que en 5.1) -- se reusó
      en vez de duplicar. Verificado con `compilar_y_previsualizar` en ambos formularios y relectura
      fresca confirmando ausencia de `badge-counter`/`badge-counter-verde` en los dos archivos.

## 5.3 Correcciones post-implementación reportadas por el desarrollador

- [x] 5.3.a Bug funcional: `PROC_GET_AGENDAS_TICKET_ADMIN` tiraba `"The input string '' was not in
      a correct format."` en los tres formularios. **Primer diagnóstico (incorrecto)**: se asumió
      que el problema era omitir la clave del parámetro no aplicable, y se corrigió pasando `null`
      explícito en los tres call sites -- esto NO resolvió el error (el desarrollador lo reportó de
      nuevo tras compilar). **Causa real** (confirmada contra `jk3-javascript-conventions`): la
      convención del framework es exactamente la opuesta -- un parámetro no aplicable se pasa como
      `undefined`/clave omitida, **nunca `null` explícito**; un `null` explícito es lo que termina
      serializándose como string vacío y rompe el parseo de `INTEGER`/`SMALLINT` en Firebird
      (confirmado además contra un caso real ya andando en el mismo archivo:
      `GET_ASIGNACION_DESARROLLADORES` en `misTareas` pasa varios filtros opcionales como variables
      `undefined` sin problema). Revertido: las tres llamadas vuelven a omitir la clave del
      parámetro que no aplica en cada caso. Verificado con `compilar_y_previsualizar` en los tres
      formularios.
- [x] 5.3.b El header de "Otras tareas del ticket" (`misTareas`) SHALL tener `border-bottom: none
      !important` cuando está vacío, igual que el resto de los paneles de columna derecha
      (`.card-header-columna-derecha.panel-sin-borde`). Agregada la regla CSS equivalente
      (`#CONTROL_FORM_17042386 > .card-header.panel-sin-borde`) en el `<style>` de
      `CONTROL_FORM_17042396`, y el toggle de la clase `panel-sin-borde` sobre el header en
      `cargarPendientes()` (se agrega cuando no hay tareas/no hay `codReclamo`, se quita cuando hay
      resultados).
- [x] 5.3.c Espacios enormes entre paneles de la columna derecha de `misTareas`. Causa: el HTMLBOX
      nuevo (`card-agenda-tarea`, 170772607) hereda el margen inline `margin: 0px 0px 15px 0` que el
      compilador agrega por defecto a todo wrapper de control HTMLBOX -- a diferencia de los
      hermanos PANEL, que no llevan margen inline y dependen solo del margen propio de `.card`. Ese
      margen inline se sumaba al margen propio de mi `<div class="card rounded">` interno,
      duplicando el espacio frente a sus hermanos PANEL. Corregido forzando `margin: 0 !important`
      sobre el wrapper (`[data-nombre_control="HTMLBOX - #card-agenda-tarea"]`) para que el único
      margen que quede sea el de `.card`, igual que en los paneles PANEL vecinos.
      **Superado**: el desarrollador terminó pidiendo convertir este control a PANEL tipo 11 (ver
      nota de 3.2) en vez de seguir ajustando el HTMLBOX -- esta nota queda como historial del
      diagnóstico, no como el estado final.
- [x] 5.3.d La agenda de `misTareas` NO debe depender de que la tarea tenga un ticket asociado
      (`codReclamo`) -- una tarea JK3 puede agendarse sin ningún ticket. El `ALTER PROCEDURE`
      anterior (3.1/4.1) dejaba `E.COD_RECLAMO = :P_COD_RECLAMO` como condición obligatoria en la
      query, con `COD_ASIGNACION_JK3` solo como filtro adicional -- si `codReclamo` venía vacío
      (tarea sin ticket), la condición obligatoria nunca matcheaba y la agenda de la tarea
      aparecía vacía aunque existieran eventos. Corregido con un segundo `CREATE OR ALTER
      PROCEDURE` (`db-scripts/detalleTicketInterno/aplicados/20261022-alter-proc-get-agendas-
      ticket-admin-filtro-independiente-tarea.sql`) que vuelve `COD_RECLAMO` y `COD_ASIGNACION_JK3`
      filtros independientes entre sí (cada uno opcional por su cuenta, incluyendo el conteo
      `V_CANTIDAD` usado para el caso "sin ningún evento"). `recargarInformacionAgenda()` de
      `misTareas` ya no pasa `P_COD_RECLAMO` en absoluto, solo `P_COD_ASIGNACION_JK3`. Spec
      `misTareas/panel-agenda-planificacion-tarea` actualizada con un requirement explícito sobre
      esto. Riesgo documentado en el script: una llamada sin ningún filtro devolvería todos los
      eventos del sistema -- ningún formulario hace esa llamada hoy.
- [x] 5.3.e A pedido del desarrollador ("en algunos lugares el perfil usa el nombre y en otros el
      alias"), se unificó el criterio de nombre de persona en 5 procedures (4 fuera del scope
      original del change, alcanzando chat/kanban de `misTareas` y `detalleTicket`/
      `detalleTicketInterno`): SIEMPRE `COALESCE(NOMBRE, ALIAS)`, nunca uno de los dos a secas.
      Scripts aplicados en `db-scripts/detalleTicketInterno/aplicados/20261022-{1..5}-*.sql`:
      1. `PROC_GET_HITOS_TICKET_PORTAL` (USUARIO/USUARIO_DESTINO/USUARIO_RESPUESTA, antes
         `U.ALIAS` a secas) -- chat de `detalleTicket`/`detalleTicketInterno`. Cascada:
         `PROC_GET_ACTIVIDAD_RECIENTE` consume su columna USUARIO, ahora también prefiere NOMBRE.
      2. `PROC_GET_TAREAS_ASOCIADAS` (RESPONSABLE, antes `D.NOMBRE` a secas) -- panel "Otras tareas
         del ticket" de `misTareas`.
      3. `GET_ASIGNACION_DESARROLLADORES` (DESARROLLADOR_CREA/ACTUAL/MOD/RESP, antes `NOMBRE` a
         secas en las 4) -- tablero kanban de `misTareas`.
      4. `PROC_GET_MENSAJES_ASIGNACION` (DESARROLLADOR, antes `U.NOMBRE` a secas) -- chat de tarea
         en `misTareas`.
      **Lección de formato**: el primer intento juntó los 5 `CREATE OR ALTER PROCEDURE` en un solo
      archivo y el desarrollador lo ejecutó, pero tiró `SQL error code = -104; Token unknown ...
      CREATE` -- un script con múltiples PSQL con `;` internos (DECLARE VARIABLE, etc.) necesita
      `SET TERM` o separarse en un archivo por procedure (como ya veníamos haciendo con los
      anteriores). Se resolvió separando en 5 archivos numerados (`1-` a `5-`), cada uno con un
      solo `CREATE OR ALTER PROCEDURE`, y el desarrollador los corrió uno por uno sin problema.
- [x] 5.3.f A pedido del desarrollador: en `abm/detalleTicket` (vista cliente), el panel "Agenda /
      planificación" NO debe mostrar eventos marcados como internos (`EVENTOS.INTERNO = 1`), aunque
      no estén ligados a ninguna tarea JK3 (`COD_ASIGNACION_JK3` nulo). Incluido en el mismo lote
      de scripts como punto 5 (`20261022-5-alter-proc-get-agendas-ticket-admin-filtro-interno.sql`):
      cuando `P_SOLO_SIN_ASIGNACION_JK3 = 1`, la condición pasó de `E.COD_ASIGNACION_JK3 IS NULL` a
      `E.COD_ASIGNACION_JK3 IS NULL AND COALESCE(E.INTERNO, 0) = 0` (tanto en el conteo `V_CANTIDAD`
      como en la query principal). No afecta a `detalleTicketInterno` ni `misTareas` (solo aplica
      cuando se pide `P_SOLO_SIN_ASIGNACION_JK3 = 1`). Reflejado en la spec
      `detalle_ticket/panel-agenda-planificacion-ticket` con un requirement nuevo ("Eventos internos
      no se muestran al cliente").
- [x] 5.3.g Espacios en blanco grandes entre "Descripcion", "Control de horarios" y "Comentario
      interno" en la columna izquierda del modal de detalle de tarea (`misTareas`) -- reportado por
      el desarrollador, confirmado inspeccionando la página real con Claude in Chrome (a pedido
      explícito del desarrollador para este caso puntual). Causa raíz medida con JS en la página:
      `.row` de Bootstrap es `display:flex; flex-wrap:wrap` con `align-items`/`align-content` en
      `normal` (≈ `stretch`); al agregar el panel "Agenda / planificación" (tarea 3.2) la columna
      derecha (`CONTROL_FORM_17042382`) creció, lo que estiró la altura del `row` padre común a
      ambas columnas, y esa altura extra se redistribuyó como espacio en blanco entre los tres
      paneles de la columna izquierda (`CONTROL_FORM_17042381`), cada uno de los cuales ocupa su
      propia "línea" flex de ancho completo. Confirmado en vivo inyectando
      `align-content: flex-start` por JS antes de aplicar el fix real (gap bajó de ~70px a ~7px
      entre paneles, altura de cada panel volvió a su tamaño natural de contenido). Corregido
      agregando `#CONTROL_FORM_17042381, #CONTROL_FORM_17042382 { align-content: flex-start; }` al
      `<style>` ya existente en `CONTROL_FORM_17042396`. Verificado con `compilar_y_previsualizar` +
      recarga real de la página (sin el parche JS temporal) confirmando el mismo resultado.
- [x] 5.3.h A pedido del desarrollador: reordenar los paneles de la columna derecha del modal de
      detalle de tarea (`misTareas`) para que "Agenda / planificación" quede penúltimo y "Acciones"
      último. Orden final: Datos de la tarea (`ORDEN=1`) → Otras tareas del ticket (`ORDEN=2`) →
      Agenda / planificación (`panel-agenda-tarea`, `ORDEN=3`) → Acciones (`ORDEN=4`, antes era 3).
      Verificado con `compilar_y_previsualizar` + relectura fresca del `form.html` confirmando el
      orden de los `-TITLE` en el documento.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar `playwright/specs/misTareas.spec.js` (o crearlo si no existe) con un caso que
      abra el modal de detalle de tarea y verifique: header con icono en "Otras tareas del ticket",
      mensaje "No hay otras tareas asociadas al ticket." visible en el HEADER del panel (no en el
      body) cuando no hay otras tareas, y presencia del panel "Agenda / planificación" con agendas
      filtradas por `COD_ASIGNACION_JK3` de la tarea (actualizado: la redacción original decía
      "alineado a la derecha" en el body -- ver nota de la task 2.2 sobre el cambio de criterio).
      **Escrito, no ejecutado todavía** (ver nota de alcance al final de la sección 6) -- 4 tests
      nuevos en `test.describe('modal de detalle de tarea: panel "Otras tareas del ticket" y panel
      "Agenda / planificación"')`, mockeando `GET_ASIGNACION_DESARROLLADORES` +
      `PROC_GET_TAREAS_ASOCIADAS` + `PROC_GET_AGENDAS_TICKET_ADMIN` con un fixture propio
      (`COD_ASIGNACION_FIXTURE_PANELES`, mismo patrón que `mockearPanelEnCurso` ya existente en el
      archivo). Incluye un caso con la tarea SIN ticket asociado (`NRO_TICKET: null`) para cubrir
      5.3.d/5.3.g, y un caso que verifica el orden final de los 4 paneles (5.3.h).
- [x] 6.2 Actualizar `playwright/specs/detalleTicket.spec.js` (o crearlo) con un caso que verifique
      que el panel "Agenda / planificación" solo muestra agendas sin `COD_ASIGNACION_JK3`.
      **Escrito, no ejecutado todavía** -- `test.describe('panel "Agenda / planificación": filtrado
      por ausencia de tarea JK3')`, mockeando `PROC_GET_AGENDAS_TICKET_ADMIN` con
      `mockearWebservice` (ya existente en el archivo). 3 tests: lista agendas que trae el
      procedure, estado vacío con contador en 0, y avatar con iniciales (no badge) en cada fila.
- [x] 6.3 Actualizar `playwright/specs/detalleTicketInterno.spec.js` con un caso que verifique que
      el panel de agenda muestra avatares con iniciales en vez del badge rojo/verde anterior.
      **Escrito, no ejecutado todavía** -- `test.describe('panel "Agenda / planificación": avatar
      con iniciales en vez de badge rojo/verde')`, mismo mock que 6.2. 3 tests: color de perfil
      definido, fallback `#3B82F6` sin color, y que el vencimiento sigue marcando la fecha en rojo
      sin afectar el color del avatar.

> **Nota de alcance sobre la sección 6**: las 3 specs quedaron escritas siguiendo los patrones ya
> establecidos en cada archivo (`mockearPanelEnCurso`/`capturarLlamadaWebservice` en
> `misTareas.spec.js`, `mockearWebservice`/`mockearHitos` en los otros dos), pero **no se
> ejecutaron todavía** -- el feedback guardado para este repo pide confirmación explícita antes de
> correr una suite de Playwright, incluso en medio de una sesión de debugging. Pendiente: el
> desarrollador confirma cuándo correrlas (`npx playwright test misTareas.spec.js
> detalleTicket.spec.js detalleTicketInterno.spec.js` con el toolchain externo, nunca `npm
> install` dentro de `playwright/`).

## 7. Verificación manual

- [x] 7.1 Comparar visualmente, lado a lado, los tres paneles "Agenda / planificación"
      (`detalleTicketInterno`, `detalleTicket`, `misTareas`) para confirmar consistencia de estilo
      entre las tres copias clonadas. Requiere confirmación del desarrollador (captura o
      descripción explícita de lo visto).
      **Confirmado por el desarrollador** (2026-11-03), luego de re-aplicar en esta misma sesión el
      avatar con iniciales en `abm/detalleTicketInterno` (se había pisado/revertido pese a que la
      task 5.1 ya lo daba por hecho) y recompilar (`compilar_y_previsualizar` exitoso).
- [x] 7.2 Confirmar visualmente que "Otras tareas del ticket" en `misTareas` es indistinguible en
      estilo de los paneles de la derecha de `detalleTicketInterno` (tipografía, bordes, espaciado).
      Requiere confirmación del desarrollador.
      **Confirmado por el desarrollador** (2026-11-03).
