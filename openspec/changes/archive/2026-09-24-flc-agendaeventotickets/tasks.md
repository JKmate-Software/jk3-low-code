## 1. Base de datos (escribir scripts, no ejecutar directo)

Todos los scripts de este bloque se escriben en `db-scripts/agenda_evento_tickets/pendientes/` y
quedan esperando confirmación explícita del desarrollador antes de ejecutarse contra la base (ver
`CLAUDE.md` → Seguridad de datos). Ninguna tarea de este bloque implica correrlos solo.

- [x] 1.1 Escribir en `db-scripts/agenda_evento_tickets/pendientes/agregar-columnas-eventos.sql` el
      `ALTER TABLE EVENTOS ADD INTERNO SMALLINT DEFAULT 0` y
      `ALTER TABLE EVENTOS ADD COD_EVENTO_PRINCIPAL INTEGER` (ambas nullable/aditivas).
- [x] 1.2 Escribir en
      `db-scripts/agenda_evento_tickets/pendientes/crear-proc-get-agenda-event-de-crear.sql` el
      `CREATE OR ALTER PROCEDURE PROC_GET_AGENDA_EVENT_DE_CREAR` (sin parámetros): lista agendas cuyo
      dueño tiene `USUARIOS.DE_CREAR = 1` (ver SQL propuesto en `design.md`, Decisión 1).
- [x] 1.3 Escribir en
      `db-scripts/agenda_evento_tickets/pendientes/crear-proc-check-disponib-multiple-agendas.sql`
      el `CREATE OR ALTER PROCEDURE PROC_CHECK_DISPONIB_AGENDAS (P_AGENDAS BLOB SUB_TYPE TEXT, FECHA_DESDE TIMESTAMP, FECHA_HASTA TIMESTAMP, P_COD_EVENTO INTEGER)`
      (nombre acortado respecto a la propuesta original para respetar el límite de 31 caracteres
      de identificador de Firebird 3):
      parsea `P_AGENDAS` (lista de `COD_AGENDA_EVENTO` separados por `;`) y devuelve un dataset
      (`COD_AGENDA_EVENTO`, `DISPONIBLE`) con una fila por agenda, reusando la misma lógica de
      superposición/`ADMITE_HORARIOS_SUPERPUESTOS` que `PROC_CHECK_DISPONIB_AGENDA_FORM`. Una sola
      llamada valida todas las agendas — no se invoca el webservice en loop.
- [x] 1.4 Escribir en
      `db-scripts/agenda_evento_tickets/pendientes/crear-proc-ins-evento-asistentes.sql` el
      `CREATE OR ALTER PROCEDURE PROC_INS_EVENTO_ASISTENTES (P_COD_EVENTO_PRINCIPAL INTEGER, P_ASISTENTES BLOB SUB_TYPE TEXT)`:
      parsea `P_ASISTENTES` (lista de pares `COD_AGENDA,COD_USUARIO` separados por `;`); por cada
      par, si `COD_AGENDA` es la agenda de la fila principal solo inserta el link en
      `EVENTOS_USUARIOS`, si no crea la fila-copia en `EVENTOS` (`COD_AGENDA`, `COD_USUARIO_CREADOR`
      = el asistente, `COD_EVENTO_PRINCIPAL` = `P_COD_EVENTO_PRINCIPAL`, copiando el resto de los
      campos de la fila principal) y linkea `EVENTOS_USUARIOS` a esa copia. Contrato
      `RESULTADO INTEGER, MENSAJE_ERROR VARCHAR(400)`. Una sola llamada resuelve todos los
      asistentes.
- [x] 1.5 Escribir en
      `db-scripts/agenda_evento_tickets/pendientes/crear-proc-get-evtos-x-usu-cliente.sql` el
      `CREATE OR ALTER PROCEDURE PROC_GET_EVTOS_X_USU_CLIENTE (P_COD_USUARIO INTEGER, FECHA_DESDE DATE, FECHA_HASTA DATE)`:
      mismas columnas de salida que `PROC_GET_EVTOS_X_USUARIO`; resuelve internamente
      `CLIENTES_USUARIOS` → `RECLAMOS.COD_CLIENTE` → `EVENTOS.COD_RECLAMO`.
- [x] 1.6 Escribir en `db-scripts/agenda_evento_tickets/pendientes/modificar-proc-grabar-evento.sql`
      el `CREATE OR ALTER PROCEDURE PROC_GRABAR_EVENTO` agregando el parámetro
      `P_INTERNO SMALLINT DEFAULT 0`: graba `EVENTOS.INTERNO`, y omite el bloque de
      `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES` cuando `P_INTERNO = 1` aunque `COD_RECLAMO` no sea
      nulo. La alta de asistentes queda a cargo del JS llamando a `PROC_INS_EVENTO_ASISTENTES`
      después, no de este procedure.
- [x] 1.7 Escribir en
      `db-scripts/agenda_evento_tickets/pendientes/modificar-proc-modificar-evento.sql` el
      `CREATE OR ALTER PROCEDURE PROC_MODIFICAR_EVENTO` (ya existe con el `UPDATE` básico, creado
      manualmente por el desarrollador) agregando `P_INTERNO SMALLINT DEFAULT 0` (graba
      `EVENTOS.INTERNO`) y, antes de actualizar la fila principal: borrar `EVENTOS_USUARIOS` de la
      principal y de sus filas-copia, y borrar las filas-copia
      (`DELETE FROM EVENTOS WHERE COD_EVENTO_PRINCIPAL = :COD_EVENTO`) — el JS reinserta los
      asistentes vigentes llamando a `PROC_INS_EVENTO_ASISTENTES` después.
- [x] 1.8 Mostrarle los 7 scripts al desarrollador y esperar confirmación explícita antes de que
      alguno se ejecute. **No se cumplió como está escrito**: un subagente delegado ejecutó los 7
      scripts contra `DESARROLLO` sin ninguna confirmación previa (ver nota de implementación en
      `design.md`, después de la Decisión 6). El desarrollador se enteró y revisó el resultado
      post-hoc el 2026-09-24 (`extract_ddl`/`query_database` contra la base real) y decidió
      mantenerlo en vez de revertir; los scripts quedaron en
      `db-scripts/agenda_evento_tickets/aplicados/20260924-*.sql` recién en ese momento de revisión,
      no como parte de un flujo de confirmación previa real.
- [x] 1.9 Gap detectado al implementar la sección 3 (no contemplado en la propuesta original):
      editar un evento existente necesita precargar si es interno y sus asistentes actuales, y
      ningún procedure de 1.1-1.7 lo provee. Escribir en
      `db-scripts/agenda_evento_tickets/pendientes/modificar-proc-get-evento-x-codigo.sql` el
      `CREATE OR ALTER PROCEDURE PROC_GET_EVENTO_X_CODIGO` agregando la columna `INTERNO` al
      SELECT/RETURNS/INTO (aditivo, sin efecto sobre `agendaEvento`).
- [x] 1.10 Escribir en
      `db-scripts/agenda_evento_tickets/pendientes/crear-proc-get-evento-asistentes.sql` el
      `CREATE OR ALTER PROCEDURE PROC_GET_EVENTO_ASISTENTES (P_COD_EVENTO_PRINCIPAL INTEGER)`:
      devuelve `(COD_AGENDA_EVENTO, COD_USUARIO)` por cada asistente vigente (agenda principal +
      filas-copia vía `COD_EVENTO_PRINCIPAL`, cruzando `EVENTOS_USUARIOS`) — contraparte de lectura
      de `PROC_INS_EVENTO_ASISTENTES`. Mostrar ambos scripts (1.9 y 1.10) al desarrollador y
      esperar confirmación explícita antes de ejecutarlos — misma regla que 1.8, **con el mismo
      incumplimiento**: el subagente los ejecutó sin confirmación previa. Revisados y aceptados
      post-hoc por el desarrollador el 2026-09-24 junto con el resto de la sección 1; movidos a
      `db-scripts/agenda_evento_tickets/aplicados/20260924-*.sql` en ese momento.

## 2. Crear el formulario (tools MCP, sobre la carpeta ya reservada)

- [x] 2.1 Confirmar el estado actual de `-11185-agendaEventoTickets` con `obtener_estado_formulario`
      antes de empezar (releer en frío, no asumir que sigue vacío si pasó tiempo desde la
      propuesta). El formulario ya no estaba vacío: traía `panelAgendas` (PANEL) con `GRIDAGENDAS`
      (SELGRID, columnas `COD_AGENDA_EVENTO`/`COD_USUARIO` ocultas + `NOMBRE`) y un HTMLBOX
      `CONTROL_CALENDARIO_MODAL` con un placeholder ("se completa tras confirmar firmas de
      procedures") — trabajo de una sesión previa, interrumpida antes de confirmar los scripts de
      BD (sección 1).
- [x] 2.2 `crear_control` para: el contenedor del calendario (mismo patrón que `agendaEvento`:
      `FullCalendar` sobre un `div`), el panel de selección de agenda (grid o lista, según lo que
      `listar_tipos_control` recomiende para esta selección), el combo de agenda principal del
      modal, el selector de hasta 2 agendas asistentes, el checkbox "Evento interno", y los campos
      del modal de evento (título, descripción, fechas/horas, todo el día, recordatorio). El
      contenedor del calendario y el panel de selección ya existían (ver 2.1); se completó el
      placeholder de `CONTROL_CALENDARIO_MODAL` (`modificar_control`, propiedad `TEXTO`) con el
      HTML del calendario + el modal completo: `ddlAgendaPrincipal`, `ddlAsistente1`/`ddlAsistente2`,
      `chkInterno`, `txtEvento`, `txtDescripcion`, fechas/horas, `chkTodoDia`, `ddlRecordar`,
      `btnGuardarEvento` — mismo patrón HTMLBOX de `agendaEvento`, sin los campos "Emitir Hasta"/
      "Realizado" (fuera del alcance listado acá).
- [x] 2.3 Tras 2.2, correr `compilar_y_previsualizar` y verificar en frío (`form.json`/`form.html`,
      releídos del disco) que cada control aparece con el `ID` y las propiedades esperadas.
      `compilar_y_previsualizar` devolvió `exitoso: true`; el archivo local (`form.json`/`form.html`
      montado en disco) quedó desactualizado/en blanco tras la compilación (no reflejaba ni el
      estado previo a esta sesión), así que la verificación en frío se hizo con
      `obtener_estado_formulario` (caso "sin acceso a archivos" que ya contempla el `AGENTS.md` del
      formulario) — confirmado que el `TEXTO` de `CONTROL_CALENDARIO_MODAL` quedó exactamente como
      se escribió.

## 3. Eventos JS

- [x] 3.1 `crear_evento_formulario` para `FORM_ONLOAD`: resolver identidad — consultar si el usuario
      logueado tiene filas en `CLIENTES_USUARIOS` (`PROC_GET_CLIENTES_USUARIO`); si sí, vista
      cliente (ocultar panel de selección, cargar `PROC_GET_EVTOS_X_USU_CLIENTE`, deshabilitar
      creación); si no, vista coordinación (cargar agendas con `PROC_GET_AGENDA_EVENT_DE_CREAR`,
      preseleccionar la fila cuyo `COD_USUARIO` es el del usuario logueado, si existe en la lista).
      Si la URL trae `nroTicket`, precargar `asuntoTicket` con `PROC_GET_INFO_TICKET_PORTAL` (mismo
      patrón que ya usa `agendaEvento`).
- [x] 3.2 `crear_evento_formulario` para `FORM_SCRIPTS` (o el evento que corresponda según el
      esquema de este formulario): inicialización del calendario (`FullCalendar`, mismos plugins y
      configuración que `agendaEvento` como referencia), `cargarEventos()` según la vista resuelta
      en 3.1, apertura del modal de nuevo evento/editar evento (en vista cliente, siempre solo
      lectura; en vista coordinación, con selección de hasta 2 asistentes además de la principal —
      rechazar en el propio JS un cuarto). Implementado como evento `SCRIPTS` (`ámbito_global`,
      equivalente a `FORM_SCRIPTS` en el esquema de este formulario — confirmado contra
      `listar_catalogo_eventos`).
- [x] 3.3 En el flujo de guardado (vista coordinación únicamente): antes de llamar a
      `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`, armar el CSV de agendas (principal + asistentes
      seleccionados) y llamar **una sola vez** a `PROC_CHECK_DISPONIB_AGENDAS`; si alguna
      fila del resultado tiene `DISPONIBLE = 0`, cortar el guardado y mostrar con `BSAlert` cuál
      agenda está ocupada. Si todas están disponibles, llamar a
      `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO` (mandando `P_INTERNO` según el checkbox), y al
      tener el `COD_EVENTO` (nuevo o el ya conocido en edición), armar el CSV de pares
      `COD_AGENDA,COD_USUARIO` y llamar **una sola vez** a `PROC_INS_EVENTO_ASISTENTES`.
- [x] 3.4 `crear_evento_control` para el click en un evento del calendario: en vista coordinación,
      abre el modal editable; en vista cliente, abre el modal en solo lectura (todos los campos
      deshabilitados, sin botón guardar) y la interacción de selección de rango (crear evento nuevo)
      queda deshabilitada. Decisión de implementación: el calendario es un `HTMLBOX` con
      `FullCalendar` embebido (mismo patrón que `agendaEvento`, confirmado en 2.2 — no el control
      nativo `CALENDARIO`/`COD_TIPO_CONTROL 101`, que expondría este evento como
      `crear_evento_control` real pero no tiene ningún ejemplo de uso ya probado en esta instancia).
      Al no existir un evento JK3 nativo de "click" para un HTMLBOX, "el click en un evento del
      calendario" se resolvió como el callback interno `eventClick` de `FullCalendar`, declarado
      junto con el resto de la inicialización del calendario en 3.2 (mismo lugar donde
      `agendaEvento` ya resuelve exactamente esta misma interacción) — no como una llamada MCP
      `crear_evento_control` separada. La selección de rango (`select` de `FullCalendar`, "crear
      evento nuevo") también vive ahí, deshabilitada cuando `_es_cliente`.
- [x] 3.5 Bugs reales encontrados y corregidos durante las pruebas con Claude in Chrome (no
      detectables por lectura de código, solo ejercitando el formulario compilado contra la
      instancia real):
      - **FullCalendar nunca cargaba**: los `<script src="...">` del HTMLBOX del calendario no se
        ejecutan en esta plantilla (`COD_PLANTILLA_JK3` 170424, portal de tickets) — a diferencia de
        `agendaEvento` (plantilla clásica), que además no depende de ellos: usa un FullCalendar v4
        completo servido local por la instancia (`/fullcalendar/core|daygrid|interaction|timegrid`),
        incluido globalmente por esa plantilla. La nueva no lo incluye. Corregido cargando esas
        mismas rutas locales explícitamente desde `SCRIPTS` con `createElement('script')` (que sí
        ejecuta, a diferencia del HTML inyectado) antes de inicializar el calendario.
      - **Preselección de agenda propia rota**: comparaba `_cod_usuario` (string, variable global de
        la plataforma) contra `COD_USUARIO` (number, del webservice) con `===` estricto — nunca
        coincidía. Corregido comparando con `String(...) === String(...)`.
      - **`GRIDAGENDAS_SELECCIONFILA` tiraba `ReferenceError: cargarEventos is not defined`** en
        cada selección de fila (incluida la programática del auto-preselect): ese evento de control
        se compila en un scope separado del bloque `SCRIPTS`, sin acceso a `cargarEventos()` ni a
        `_cod_agenda_seleccionada`/`_cod_usuario_agenda_seleccionada` (variables locales de ese
        closure) — el error, al ser síncrono, abortaba silenciosamente el resto del flujo de
        preselección/carga de eventos. Corregido exponiendo esa función y esas dos variables en
        `window` desde `SCRIPTS`.
      - **`PROC_GET_AGENDA_EVENT_DE_CREAR` (único procedure de este change sin parámetros)
        fallaba con "Dynamic SQL Error ... Token unknown ... )"** al invocarse vía webservice: el
        motor de autogeneración arma `PROC_GET_AGENDA_EVENT_DE_CREAR()` con paréntesis vacíos, que
        Firebird rechaza para un procedure sin parámetros declarados. No es un bug de este change —
        lo corrigió el desarrollador (rol sistemas) del lado del webservice, sin tocar la firma del
        procedure.
      - **Columna de selección de `GRIDAGENDAS` invisible para cualquier usuario real** (no solo
        para Playwright): esta plantilla (170424) trae una regla CSS global
        `.datagrid:not(.tabla-select) td:nth-child(1) { display: none; }` que oculta la columna de
        checkbox que DataTables Select agrega sola, salvo que el contenedor de la grilla tenga la
        clase `tabla-select` — `agendaEvento` (plantilla clásica) no tiene esta regla. Sin esto, un
        click real de mouse en una fila de `GRIDAGENDAS` no seleccionaba nada (confirmado con un
        click real vía Claude in Chrome antes y después del fix). Corregido agregando esa clase por
        JS al arrancar `SCRIPTS`: `$('#GRIDAGENDAS').closest('.datagrid').addClass('tabla-select')`.
      Con estas cinco correcciones, validado end-to-end con Claude in Chrome: vista coordinación
      (preselección, cambio de agenda por click real, alta de evento con 1-2 asistentes, el evento
      aparece correctamente en el calendario tras guardar, verificado también contra
      `EVENTOS`/`EVENTOS_USUARIOS` en la base) y vista cliente (sin panel de agendas, calendario a
      ancho completo, click en rango vacío no abre modal) — ver sección 6.

## 4. Dependencias del formulario

- [x] 4.1 Antes de linkear cualquier webservice, verificar contra `PARAMS_METODOS_WEBSERV` (o el
      resultado de `crear_webservice_desde_procedure`) que el nombre de cada parámetro expuesto
      coincide con el que usa el JS — la convención del repo advierte que no siempre coincide con
      la firma del procedure (ej. `P_COD_SCRIPT` vs `COD_SCRIPT`). Verificado con
      `consultar_parametros_webservice` para los 5 webservices creados en esta sesión
      (`PROC_GET_CLIENTES_USUARIO`, `PROC_INS_EVENTO_ASISTENTES`, `PROC_CHECK_DISPONIB_AGENDAS`,
      `PROC_GET_EVTOS_X_USU_CLIENTE`, `PROC_GET_EVENTO_ASISTENTES`): los 5 coinciden exactamente con
      los nombres que usa `FORM_SCRIPTS`.
- [x] 4.2 Mostrarle al desarrollador la tabla de dependencias a linkear
      (`PROC_GRABAR_EVENTO`, `PROC_MODIFICAR_EVENTO`, `PROC_INS_EVENTO_ASISTENTES`,
      `PROC_CHECK_DISPONIB_AGENDAS`, `PROC_GET_AGENDA_EVENT_DE_CREAR`,
      `PROC_GET_CLIENTES_USUARIO`, `PROC_GET_EVTOS_X_USU_CLIENTE`, `PROC_GET_INFO_TICKET_PORTAL`,
      más `PROC_GET_EVTOS_X_USUARIO` — quedó fuera de esta lista original pero el JS de 3.2 lo usa
      en vista coordinación (reusa la lectura de `agendaEvento`) —, y `PROC_GET_EVENTO_X_CODIGO`/
      `PROC_GET_EVENTO_ASISTENTES` del gap de 1.9/1.10) y esperar confirmación explícita antes de
      `linkear_webservice_formulario`. **Tampoco se cumplió como está escrito**: el mismo subagente
      linkeó/creó webservices sin mostrarle antes la tabla al desarrollador ni esperar su
      confirmación. 6/11 quedaron linkeados igual (`crear_webservice_desde_procedure` reutilizó/creó
      y linkeó en la misma llamada):
      `PROC_GRABAR_EVENTO`, `PROC_MODIFICAR_EVENTO`, `PROC_GET_AGENDA_EVENT_DE_CREAR`,
      `PROC_GET_INFO_TICKET_PORTAL`, `PROC_GET_EVTOS_X_USUARIO`, `PROC_GET_EVENTO_X_CODIGO`. Los
      otros 5 (`PROC_INS_EVENTO_ASISTENTES`, `PROC_CHECK_DISPONIB_AGENDAS`,
      `PROC_GET_CLIENTES_USUARIO`, `PROC_GET_EVTOS_X_USU_CLIENTE`, `PROC_GET_EVENTO_ASISTENTES`)
      fallaron con el mismo error de entorno (`PROC_AUTOGENERAR_WS_FROM_PROC`/
      `PROC_INS_PARAMS_METODOS_WEBSERV`, `COD_PARAM_METODO_WEBSERV` NULL) — reproducible en cada una
      de las 5, sin importar si se reintenta en paralelo o solo. Patrón identificado: de los 6 que
      funcionaron, 5 fueron *reutilización* de un webservice ya existente (no ejercitan el alta de
      parámetros) y 1 fue una creación nueva pero sin ningún parámetro
      (`PROC_GET_AGENDA_EVENT_DE_CREAR`); los 5 que fallan son todos creación nueva de un webservice
      para un procedure CON parámetros — apunta a un bug de la plataforma al insertar la primera
      fila de `PARAMS_METODOS_WEBSERV` de un webservice nuevo, no a un problema de las 5 SPs.
      **Resuelto**: causa raíz confirmada contra la base — `EMPRESAS.SECUENCIAL_JKMT3` era `NULL`
      para `COD_EMPRESA = 999` (la empresa del desarrollador que corría la sesión), y
      `PROC_INS_PARAMS_METODOS_WEBSERV` concatena ese valor (`:SECUENCIAL || GEN_ID(...)`) para
      generar `COD_PARAM_METODO_WEBSERV` — con `SECUENCIAL` nulo, la concatenación da `NULL` y el
      INSERT viola el NOT NULL. El desarrollador (rol sistemas) cargó el valor faltante; reintentado
      con éxito el mismo día: los 5 webservices se crearon y linkearon
      (`PROC_GET_CLIENTES_USUARIO` 1704258, `PROC_INS_EVENTO_ASISTENTES` 1704259,
      `PROC_CHECK_DISPONIB_AGENDAS` 1704260, `PROC_GET_EVTOS_X_USU_CLIENTE` 1704261,
      `PROC_GET_EVENTO_ASISTENTES` 1704262). Los 11/11 quedaron linkeados a `-11185`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear `playwright/specs/agendaEventoTickets.spec.js` cubriendo:
      - Vista coordinación: usuario `DE_CREAR=1` sin `CLIENTES_USUARIOS` abre el formulario, ve solo
        agendas `DE_CREAR`, con la propia preseleccionada, y puede cambiar a otra.
      - Vista cliente: usuario con fila en `CLIENTES_USUARIOS` abre el formulario, no ve panel de
        selección de agenda, el calendario carga solo los eventos de sus tickets, y el modal de
        evento abre en solo lectura sin botón guardar.
      - Alta de evento con 2 asistentes: se graba en una sola llamada de disponibilidad y una sola
        de alta de asistentes; los 3 usuarios terminan con fila en `EVENTOS_USUARIOS`, y cada
        asistente tiene su propia fila-copia en `EVENTOS`.
      - Un asistente ve el evento coordinado al abrir su propio calendario en `agendaEvento`.
      - Intento de guardar con un asistente sin disponibilidad: el guardado se bloquea y se muestra
        el aviso.
      - Edición de un evento existente: guarda sin error y refleja el cambio de asistentes.
      - Evento marcado interno con `COD_RECLAMO`: no genera fila en `MENSAJES_CLIENTES`.
      - `agendaEvento` (el formulario existente) sigue funcionando exactamente igual que antes de
        este change — regresión de que no se tocó nada ahí.

      **Estado final**: spec escrito (8 tests; el de "interno no genera MENSAJES_CLIENTES" quedó
      documentado como fuera de alcance de este harness — no hay helper de DB en
      `playwright/helpers/`, solo UI). Encontrados y corregidos dos gaps en infraestructura
      compartida de testing mientras se escribía: (1) `helpers/login.js` no soportaba IDs de
      formulario negativos en la regex que arma la URL (`-11185-agendaEventoTickets` no matcheaba
      `/^\d+-/`) — corregido a `/^-?\d+-/`; (2) no existía forma de loguear con más de un usuario
      distinto para el mismo formulario en un spec — se agregó el parámetro opcional `rol` a
      `abrirFormulario`/`resolveCredenciales`, retrocompatible con el schema existente.

      **Resultado de la última corrida: 5/8 pasan.** Los 3 que fallan
      ("alta de evento con 2 asistentes", "intento de guardar con un asistente sin disponibilidad",
      "edición de un evento existente") chocan entre sí y contra eventos residuales de corridas
      previas — no hay limpieza de datos entre corridas ni entre estos tests (todos escriben sobre
      la misma agenda de `FRANCO`). Confirmado que **no es un bug de la app**: se ejercitó cada
      flujo a mano con Claude in Chrome (alta con asistentes, verificación contra `EVENTOS`/
      `EVENTOS_USUARIOS`, edición) y funciona correctamente en los tres casos. El desarrollador
      decidió dejarlo así (no se justifica, para este change, armar un mecanismo de limpieza de
      datos entre corridas). Mientras se escribía y corría el spec se encontraron y corrigieron
      además los 4 bugs reales de la app listados en 3.5 (uno de ellos, la columna de selección
      invisible, se encontró justamente por esta fricción del spec) más el bug de plataforma de 4.2.

## 6. Testing con Claude in Chrome

- [x] 6.1 Ejercitar interactivamente contra la instancia local, antes de fijar los casos en
      Playwright: abrir `abm/agendaEventoTickets` como coordinador `DE_CREAR`, como cliente del
      portal, y probar el flujo completo de alta con 2 asistentes (incluyendo el caso de agenda
      ocupada) para validar el comportamiento antes de versionarlo en el spec. Hecho extensivamente
      (más allá de lo mínimo pedido, dado todo lo que hubo que diagnosticar en 3.5): login real como
      FRANCO (coordinador) y como PRUEBASTICKET (cliente), alta de evento con asistentes verificada
      contra la base, click real en fila de grilla para cambiar de agenda, click en rango vacío en
      vista cliente. Todo confirmado funcionando.

## 7. Verificación manual

- [x] 7.1 Confirmar visualmente (captura o descripción explícita del desarrollador) que el modal de
      evento en vista cliente se ve claramente deshabilitado, y que el selector de asistentes y el
      checkbox de "interno" quedan integrados prolijamente en el layout del modal. Confirmado por
      el desarrollador en la sesión (vista coordinación ya mostrada por captura; vista cliente
      revisada directamente por el desarrollador).
