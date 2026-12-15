## 1. Base de datos (script pendiente de confirmación)

- [x] 1.1 Escribir el `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` completo, agregando
  el output `COD_USUARIO` (nuevo `LEFT JOIN USUARIOS U ON U.COD_DESARROLLADOR = A.COD_DESARROLLADOR`,
  sin tocar ningún otro campo/comportamiento existente del SP), en
  `db-scripts/agendaEventoTickets/pendientes/<AAAAMMDD>-agregar-cod-usuario-get-asignacion-desarrolladores.sql`
  — verificar que el archivo existe con el DDL completo antes de seguir.
- [x] 1.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de ejecutarlo
  (no correrlo directo contra la base). Tras confirmación, ejecutarlo con `query_database` si el
  agente puede hacerlo, o esperar que el desarrollador confirme haberlo corrido manualmente; en
  cualquier caso, mover el archivo a `db-scripts/agendaEventoTickets/aplicados/` con el prefijo de
  fecha correspondiente una vez aplicado.
- [x] 1.3 Verificar en frío contra la base (`query_database`, `SELECT COD_USUARIO FROM
  GET_ASIGNACION_DESARROLLADORES(...)` con una tarea de prueba) que el procedure ya devuelve
  `COD_USUARIO`, nulo o con valor según corresponda.

## 2. Metadata del webservice en JK3

- [x] 2.1 Confirmar con `consultar_webservice_por_nombre("GET_ASIGNACION_DESARROLLADORES")` si el
  catálogo JK3 ya expone `COD_USUARIO` como campo de salida tras el cambio de BD, o si hace falta
  resincronizar la definición del webservice (`modificar_webservice` o el mecanismo que corresponda
  según lo que devuelva la consulta) para que el frontend pueda leerlo.
  (Confirmado: el SSQL es `SELECT * FROM GET_ASIGNACION_DESARROLLADORES(...)`, sin columnas de
  salida declaradas estáticamente — el campo nuevo ya viaja sin resincronizar nada.)

## 3. Frontend — evento FORM_SCRIPTS de agendaEventoTickets

- [x] 3.1 En `eventos/170421186-FORM_SCRIPTS.js` (evento `FORM_SCRIPTS` ya existente — editar el
  `.js` directo), dentro del callback de `PROC_GET_INFO_TICKET_PORTAL` en
  `iniciarAgendaEventoTickets`, guardar `PEDIDO_NORMALIZADO` y `COD_USUARIO_ASIGNADO` en variables
  de closure nuevas (ej. `descripcionTicket`, `codUsuarioResponsableTicket`), junto al armado
  existente de `asuntoTicket`.
- [x] 3.2 En el callback de `GET_ASIGNACION_DESARROLLADORES`, guardar el nuevo campo `COD_USUARIO`
  en una variable de closure (ej. `codUsuarioDesarrolladorTarea`), junto al armado existente de
  `asuntoTarea`.
- [x] 3.3 Agregar una función `agendaPorCodUsuario(codUsuario)` que recorra `_agendasDeCrear` y
  devuelva el `COD_AGENDA_EVENTO` de la agenda cuyo `COD_USUARIO` coincide (o `undefined` si no hay
  match o `codUsuario` es nulo), reusable para el caso ticket y el caso tarea (ver design.md -
  Decisions).
- [x] 3.4 En `abrirModalNuevoEvento`, precargar `#txtDescripcion` con `descripcionTicket` cuando
  exista (en vez de dejarlo vacío). `#ddlAgendaPrincipal` NO se toca en esta función — sigue leyendo
  `window._cod_agenda_seleccionada` tal cual lo hacía antes de este change (ver 3.4b/3.4c: ese valor
  ahora se setea distinto, no la lectura en el modal). (Revertido de una primera versión que sí
  tocaba `#ddlAgendaPrincipal` acá — descartada, ver design.md - Decisions.)
- [x] 3.4b Reemplazar `agendaPorCodUsuario(codUsuario)` para que devuelva el objeto de agenda
  completo (no solo `COD_AGENDA_EVENTO`) — hace falta también `COD_USUARIO` de la fila elegida para
  `window._cod_usuario_agenda_seleccionada`.
- [x] 3.4c En el bloque no-cliente de `PROC_GET_CLIENTES_USUARIO` (dentro de
  `iniciarAgendaEventoTickets`), reemplazar la selección de "agenda propia" por una función
  `intentarAplicarAgendaInicial()` que elige `agendaPorCodUsuario(codUsuarioResponsableTicket ||
  codUsuarioDesarrolladorTarea) || agendaPorCodUsuario(_cod_usuario)`, selecciona esa fila en
  `GRIDAGENDAS` (`seleccionarFilaPorCampo`), setea `window._cod_agenda_seleccionada`/
  `window._cod_usuario_agenda_seleccionada` y llama a `cargarEventos()` — mismo `setTimeout(300ms)`
  que ya existía para darle tiempo a DataTables.
- [x] 3.4d Sincronizar `intentarAplicarAgendaInicial()` con la resolución de `nroTicket`/`nroTarea`:
  contador `_origenesPendientes` (incrementado por cada uno presente en el querystring, decrementado
  en éxito Y error de `PROC_GET_INFO_TICKET_PORTAL`/`GET_ASIGNACION_DESARROLLADORES`), flag
  `_agendasListas` (true cuando resuelve `cargarAgendasDeCrear`) y flag `_agendaInicialAplicada` para
  que se aplique una sola vez, recién cuando ambas condiciones se cumplen (ver design.md -
  Decisions, "Sincronización explícita...").
- [x] 3.5 Compilar con `compilar_y_previsualizar` (obligatorio aunque se haya editado un evento ya
  existente) y verificar en frío, releyendo `form.html`/`form.json`, que el formulario compiló sin
  errores (`exitoso: true`).

## 4. Testing automatizado (Playwright)

- [x] 4.1 `playwright/specs/agendaEventoTickets.spec.js`: agregar el caso "abrir con `nroTicket` de
  un ticket con responsable asignado → `#txtDescripcion` precargado con el pedido del ticket y
  `#ddlAgendaPrincipal` preseleccionado con la agenda de ese responsable".
- [x] 4.2 Agregar el caso "abrir con `nroTicket` de un ticket sin responsable asignado →
  `#ddlAgendaPrincipal` mantiene el fallback a la agenda propia del usuario logueado".
- [x] 4.3 Agregar el caso "abrir con `nroTarea` de una tarea cuyo desarrollador tiene usuario
  vinculado → `#ddlAgendaPrincipal` preseleccionado con la agenda de ese usuario".
- [x] 4.4 Agregar el caso "abrir con `nroTarea` de una tarea cuyo desarrollador NO tiene usuario
  vinculado → `#ddlAgendaPrincipal` mantiene el fallback existente, sin error visible".
- [x] 4.5 Agregar el caso "abrir sin `nroTicket` ni `nroTarea` (alta manual) → `#txtDescripcion`
  vacío y `#ddlAgendaPrincipal` sin cambios respecto del comportamiento anterior".
- [x] 4.6 Agregar el caso "la preselección automática es editable: cambiar `#ddlAgendaPrincipal`
  antes de grabar persiste la agenda finalmente elegida, no la preseleccionada".
- [x] 4.7 Re-correr 4.1-4.6 contra la nueva implementación (mecanismo vía `#panelAgendas` en vez de
  `abrirModalNuevoEvento`) y confirmar que siguen pasando sin cambios de aserciones (el estado final
  de `#ddlAgendaPrincipal` es el mismo, solo cambió cómo se llega a él). Agregado un caso nuevo que
  verifica `window._cod_agenda_seleccionada`/`_cod_usuario_agenda_seleccionada` (efecto de
  `#panelAgendas`, no solo `#ddlAgendaPrincipal`), y un caso de sincronización: si
  `PROC_GET_INFO_TICKET_PORTAL` resuelve DESPUÉS que `PROC_GET_AGENDA_EVENT_DE_CREAR` (demorado
  artificialmente 500ms), la selección final sigue siendo la del responsable.

## 5. Verificación manual

- [x] 5.1 Con un ticket real que tenga responsable asignado, confirmar (captura o descripción
  explícita) que agendar desde ese ticket precarga Descripción y responsable como se espera.
  (Confirmado por el desarrollador con el ticket #74822, responsable Franco Lehmann: tras el fix de
  sincronización [3.4d], el panel de agendas y el modal preseleccionan correctamente al responsable.)
- [x] 5.2 Con una tarea real cuyo desarrollador tenga usuario vinculado (confirmar antes con
  `query_database` sobre `USUARIOS.COD_DESARROLLADOR`) y otra cuyo desarrollador NO lo tenga,
  repetir la verificación agendando desde `abm/misTareas` para ambos casos. (Confirmado por el
  desarrollador.)
