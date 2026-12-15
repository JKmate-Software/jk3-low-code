## 1. Base de datos

- [x] 1.1 Escribir el script de modificación de `PROC_GET_TICKETS_ADMIN_PORTAL` (agregar
  `P_AGENDADO_A INTEGER` default `NULL` y el filtro `EXISTS` sobre `EVENTOS`/`AGENDA_EVENTOS`
  descripto en `design.md`) en `db-scripts/misTicketsInterno/pendientes/agregar-p-agendado-a.sql`, y
  verificar con `extract_ddl`/`get_dependencies` que no rompe la firma para llamadas por nombre.
- [x] 1.2 Presentar el script al desarrollador y esperar confirmación explícita antes de aplicarlo
  contra la base — no ejecutar DDL directo. Tras la confirmación (propia o del desarrollador), mover
  el archivo a `db-scripts/misTicketsInterno/aplicados/<AAAAMMDD>-agregar-p-agendado-a.sql`.
  (El desarrollador lo aplicó manualmente y confirmó explícitamente. Movido a
  `db-scripts/misTicketsInterno/aplicados/20260929-004-agregar-p-agendado-a.sql`. Verificado con
  `extract_ddl` que el procedure real en la base ya tiene `P_AGENDADO_A INTEGER` y el `EXISTS`
  sobre `EVENTOS`/`AGENDA_EVENTOS`, columnas correctas.)
- [x] 1.3 Con el script ya aplicado, correr
  `SELECT * FROM PROC_GET_TICKETS_ADMIN_PORTAL(...)` con `P_AGENDADO_A` informado para un
  desarrollador con al menos una agenda histórica (no la última) en algún ticket, y verificar que ese
  ticket aparece en el resultado.
  Verificado con el ticket real `COD_RECLAMO 16752`: su última agenda es del usuario `10048`
  (`FECHA_EVENTO` 2018-10-18) pero tiene una agenda histórica del usuario `10056`
  (`FECHA_EVENTO` 2018-03-06). Al llamar al procedure con `P_AGENDADO_A = 10056`, el ticket 16752
  aparece en el resultado (con `AGENDA_COD_USUARIO` = 10048, confirmando que no se limita a la
  última agenda). Filtrando por un usuario sin ninguna agenda (`999999999`) el resultado da 0 filas.

## 2. Estructura del formulario

- [x] 2.1 Crear el control "Agendado a" en `abm/misTicketsInterno` con la tool MCP `crear_control`
  (SELECT AJAX, `COD_TIPO_CONTROL` 17, dataset base64 `SELECT * FROM PROC_GET_USUARIOS_CREAR`,
  `CAMPO_CLAVE_DATASET` `COD_USUARIO`, `CAMPO_DESC_DATASET` `NOMBRE`), dentro del contenedor
  `17042357`, mismo patrón que `select-responsable` (`COD_PROCESO_SISTEMA_CONTROL` 17042219).
- [x] 2.2 Ejecutar `compilar_y_previsualizar` y verificar (`exitoso: true`) y releer
  `form.json`/`form.html` buscando el ID del control nuevo para confirmar que quedó agregado al
  contenedor `17042357`.
  **⚠️ Incidente durante esta task (ya resuelto)**: se creó el control primero con `ID:
  "select-agendado-a"` (guiones, calcando literalmente el nombre de `select-responsable`). Al crear
  su evento `onSelectItem` (task 3.1), la plataforma generó el nombre de función compilada
  copiando el `ID` tal cual + `_ONSELECTITEM` → `select-agendado-a_ONSELECTITEM`, que NO es un
  identificador JS válido (los guiones no son válidos en un nombre de función). Eso rompió la
  sintaxis de TODO el JS compilado del formulario (`Uncaught SyntaxError: Unexpected token '-'`),
  tumbando la página completa — reportado en vivo por el desarrollador. `select-responsable` no
  tiene este problema porque su función compilada (`SELECT_RESPONSABLE_ONSELECTITEM`) no coincide
  con su `ID` actual (fue vinculada cuando el ID todavía no tenía guiones, y renombrar el `ID`
  después no renombra la función ya compilada — ver `skills/add_event.md`). **Fix aplicado**: se
  renombró el `ID` del control a `select_agendado_a` (guion bajo) vía `modificar_control` y se
  recreó el evento (`crear_evento_control`), quedando la función compilada como
  `select_agendado_a_ONSELECTITEM` (válida). Recompilado y verificado con
  `npm test -- specs/misTicketsInterno.spec.js` (6/6 OK, incluidos los 4 tests preexistentes que
  también habían empezado a fallar por este bug). **Lección para futuros controles de este tipo**:
  el `ID` de un control nuevo que vaya a tener un evento con nombre de función derivado (tipo
  `*_ONSELECTITEM`) debe usar guion bajo, no guion medio, salvo que se sepa que la plataforma
  sanitiza el nombre de función (no lo hace).

## 3. JS de eventos

- [x] 3.1 En `eventos/170421179-FORM_SCRIPTS.js`: registrar la instancia del select nuevo en
  `JKSelectInstances` (mismo patrón que `select-responsable` línea ~25) y su handler `onSelectItem`
  que setea `filtrosActivos.agendadoA` y dispara `cargarTickets(filtrosActivos)`.
  (Nota: `JKSelectInstances` se auto-registra por el framework a partir del `ID` del control tipo
  SELECT AJAX — no hay línea de registro manual en `select-responsable` tampoco. El handler
  `onSelectItem` se creó como evento de control propio, `eventos/170421179-170772554-...ONSELECTITEM.js`,
  igual que `SELECT_RESPONSABLE_ONSELECTITEM.js`, no dentro de `FORM_SCRIPTS.js`.)
- [x] 3.2 En `obtenerFiltrosDesdeURL()` (línea ~35) y en la sección que puebla `filtrosActivos` desde
  `filtroURL` (línea ~60-76): sumar el parámetro nuevo (ej. `agendadoA`) siguiendo el mismo patrón que
  `codResponsable`/`codCliente`.
- [x] 3.3 En `cargarTickets()` (línea ~158): agregar `P_AGENDADO_A: filtrosActivos.agendadoA ||
  undefined` a los parámetros que arma para `WebserviceJKMT.Ejecutar` sobre
  `PROC_GET_TICKETS_ADMIN_PORTAL`. (Se usó `agendadoA ? parseInt(agendadoA) : undefined`, igual
  convención que `P_COD_USUARIO_RESPONSABLE` para `responsable`, ya que el procedure espera INTEGER.)
- [x] 3.4 En el bloque que restaura el control desde la URL al cargar (línea ~187, mismo patrón que
  `JKSelectInstances['select-responsable']?.selectItem(...)`): restaurar la selección de "Agendado a"
  si `filtroURL` trae el parámetro nuevo. (`JKSelectInstances['select_agendado_a']`, ver nota de ID
  en 2.2.)
- [x] 3.5 (N/A tal cual estaba descripta) — los filtros de tipo SELECT AJAX (`select-responsable`,
  `select-cliente`) NO usan el helper `actualizarURL()`: gestionan su propio par `valor|texto` en la
  URL dentro de su propio evento `onSelectItem` (para poder restaurar el texto mostrado sin
  reconsultar el dataset). El control "Agendado a" replica exactamente ese mismo patrón en su
  `onSelectItem`, así que agregar una llamada a `actualizarURL('agendadoA', ...)` en el bloque de
  fecha/orden (línea ~251-263) hubiera sido redundante y roto el formato `valor|texto` esperado por
  `parseParam`. La persistencia en URL igual queda cubierta (ver scenario "Persistencia en URL" del
  spec).
- [x] 3.6 En `obtenerCantidadFiltrosActivos()` (línea ~267): sumar
  `if (filtrosActivos.agendadoA) activos++;` junto a los demás chequeos.
- [x] 3.7 En `eventos/170421179-17042224-BTN_LIMPIAR_CLICK.js`: resetear el control "Agendado a"
  (deseleccionar el select), limpiar `filtrosActivos.agendadoA` y quitar el parámetro de la URL, igual
  que el resto de los filtros que ese handler ya limpia.
- [x] 3.8 Verificar manualmente (sin recompilar, es solo JS) que: seleccionar un desarrollador filtra
  el listado, el contador de filtros activos sube en 1, recargar la página con el parámetro en la URL
  preselecciona el control, y "Limpiar filtros" lo resetea junto con los demás.
  (Verificado manualmente por el desarrollador — confirmado 2026-09-29.)

## 4. Dependencias

- [x] 4.1 Verificar que `PROC_GET_TICKETS_ADMIN_PORTAL` sigue linkeado en
  `dependencias/dependencias.json` del formulario (ya lo está, no se agrega dependencia nueva) y
  actualizar su `.md` de dependencia si la tool de linkeo lo requiere tras el cambio de firma.
  (Verificado con `listar_webservices_del_formulario(170421179)`: `PROC_GET_TICKETS_ADMIN_PORTAL`
  sigue linkeado — `COD_METODO_WEBSERVICE 1704214`. El `dependencias/dependencias.json` en disco no
  lo lista, quedó desactualizado como documentación auxiliar, pero la fuente de verdad es la BD/tool
  MCP, que confirma el link. No hace falta agregar dependencia nueva ni actualizar el `.md`, la firma
  cambió por parámetro opcional (`P_AGENDADO_A` default `NULL`) sin afectar el linkeo.)

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/misTicketsInterno.spec.js` (crear si no existe, o extender si ya
  existe por `ba-agenda-mis-tickets-interno`): agregar un caso que seleccione un desarrollador en el
  filtro "Agendado a" y verifique que el listado resultante solo contiene tickets con al menos una
  agenda de ese desarrollador (usar datos de prueba con un ticket con agenda histórica de otro
  desarrollador para cubrir el caso "no es la última agenda"). (El caso mockea
  `PROC_GET_TICKETS_ADMIN_PORTAL` para simular el filtrado — el filtrado real del `EXISTS` se
  verifica a nivel SQL en la task 1.3.)
- [x] 5.2 Agregar un caso que verifique persistencia en URL (cargar con el parámetro en la URL
  preselecciona el filtro) y que "Limpiar filtros" lo resetea junto con el contador de filtros
  activos.
  **Corrida `npm test -- specs/misTicketsInterno.spec.js`: 6/6 tests pasan** (los 4 preexistentes de
  `ba-agenda-mis-tickets-interno` + los 2 nuevos de este change).

## 6. Verificación de consumidores existentes

- [x] 6.1 Antes de aplicar el script de BD (o inmediatamente después, antes de dar la tarea por
  cerrada), releer el JS de `FORM_SCRIPTS`/`FORM_ONLOAD` de `abm/dashboardTicketsCliente`,
  `abm/dashboardTicketsInterno`, `abm/misTareas` y `abm/pruebaAdjuntos` (los 4 consumidores restantes
  de `PROC_GET_TICKETS_ADMIN_PORTAL` según `JKMT_DONDE_SE_USA`) y confirmar que ninguno pasa
  parámetros posicionalmente ni depende del orden de columnas del resultado — si alguno lo hiciera,
  frenar y avisar al desarrollador antes de aplicar el script de BD.
  **Estado final de la revisión**:
  - `abm/misTicketsInterno` (este formulario) y `abm/misTareas`: revisados, ambos checked-out en esta
    instancia. Ambos invocan `WebserviceJKMT.Ejecutar("PROC_GET_TICKETS_ADMIN_PORTAL", {...}, ...)`
    con un objeto de parámetros con nombre (nunca posicional) — `misTareas` incluso lo llama con un
    objeto vacío `{}`. Sin riesgo.
  - `abm/dashboardTicketsInterno`: revisado — **no tiene ninguna referencia a
    `PROC_GET_TICKETS_ADMIN_PORTAL`** en su JS ni en `dependencias/dependencias.json`. No es un
    consumidor real en el estado actual del checkout. Sin riesgo (no aplica).
  - `abm/dashboardTicketsCliente` (formulario `170421167`): el desarrollador lo tomó (checkout) en
    esta instancia durante la revisión. Revisado su `dependencias/dependencias.json` y sus `eventos/`
    (incluido `FORM_SCRIPTS`/`FORM_onLoad`) — usa `PROC_GET_TICKETS_CLIENTE_PORTAL`, no
    `PROC_GET_TICKETS_ADMIN_PORTAL`. Igual que `dashboardTicketsInterno`, el listado de `proposal.md`
    (basado en `JKMT_DONDE_SE_USA`) estaba desactualizado para este formulario — no es consumidor
    real. Sin riesgo (no aplica).
  - `abm/pruebaAdjuntos`: excluido de la verificación por indicación explícita del desarrollador — es
    un formulario de prueba, no productivo, no requiere revisión ni tests. Se buscó además si existía
    algún spec de Playwright asociado (`playwright/specs/*pruebaAdjuntos*`) para eliminarlo si
    correspondía; no existe ninguno, no hay nada que borrar.
  - Riesgo ALTO declarado en `proposal.md` mitigado en su totalidad: de los 4 consumidores restantes,
    solo 2 (`misTicketsInterno`, `misTareas`) son consumidores reales, y ambos usan parámetros por
    nombre. `pruebaAdjuntos` queda fuera de alcance por decisión del desarrollador.
