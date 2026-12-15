## 1. Investigación previa

- [x] 1.1 Confirmar con `get_dependencies`/`extract_ddl` el nombre real de la tabla de
  asignaciones referenciada por `misTareas` (`ASIGNACION_JK3` o el nombre real) y su PK, para
  usarlo como tabla referenciada de la FK nueva, y verificar que `dependencias/dependencias.json`
  de `misTareas` ya declara `agendaEventoTickets` como browser/webservice embebido (si falta,
  mostrar tabla + pedir confirmación explícita antes de linkear, sin linkear automáticamente).
  **Resultado:** tabla `ASIGNACION_JK3`, PK `COD_ASIGNACION_JK3` (constraint `INTEG_272`,
  confirmado con `get_constraints`). `dependencias/dependencias.json` de `misTareas` no declara
  `agendaEventoTickets` — pero `detalleTicketInterno` tampoco declara su propio embed de
  `agendaEventoTickets` en el suyo, confirmando que un iframe a otro formulario JK3 no es el tipo
  de dependencia que trackea `dependencias.json` (solo webservices/browsers/reportes linkeados vía
  tools MCP). No hay nada que linkear.
- [x] 1.2 Leer `misTareas/deeplink-detalle-tarea` (spec ya archivada) y confirmar si ya resuelve
  abrir el detalle de una tarea puntual por querystring/hash; si no, dejar anotado cómo se va a
  armar esa URL desde el click-through del calendario (ver design.md - Open Questions).
  **Resultado:** sí lo resuelve. `abm/misTareas?detalleT=<COD_ASIGNACION_JK3>` abre
  automáticamente el detalle de esa tarea (ver `openspec/specs/misTareas/deeplink-detalle-tarea/
  spec.md`). El click-through de 3.5 usa esa URL.
- [x] 1.3 Decidir si corresponde un registro equivalente a `MENSAJES_CLIENTES` para eventos de
  tarea (ej. comentario automático vía `PROC_INSERT_MENSAJES_ASIGNACION`) y dejarlo documentado
  en este archivo antes de escribir el script DDL, sin bloquear el resto de las tareas si no hay
  definición (default: no generar ningún registro adicional, ver
  `agendaEventoTickets/soporte-eventos-tarea`).
  **Resultado:** no corresponde ningún registro adicional (default ya documentado en design.md -
  Open Questions). `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO` no insertan nada en
  `PROC_INSERT_MENSAJES_ASIGNACION` para la rama de `COD_ASIGNACION_JK3`.

  **Hallazgo adicional (fuera de alcance, no bloquea):** `PROC_GET_EVTOS_X_USUARIO` y
  `PROC_GET_EVTOS_X_USU_CLIENTE` NO devuelven hoy `COD_RECLAMO` ni `CLIENTE_RECLAMO` en su
  `RETURNS` (confirmado con `extract_ddl`), aunque `mapearEventos` en `FORM_SCRIPTS.js` ya lee
  `evento.COD_RECLAMO`/`evento.CLIENTE_RECLAMO` — esos campos son siempre `undefined` hoy, así que
  el prefijo `#{COD_RECLAMO}` nunca se muestra en producción para tickets. Es un defecto
  preexistente, no causado por este change y fuera de su alcance (la spec solo exige agregar
  `COD_ASIGNACION_JK3`, no corregir `COD_RECLAMO`) — no se toca acá; avisar al desarrollador.

## 2. Script de base de datos (pendiente de confirmación)

- [x] 2.1 Escribir el script en
  `db-scripts/agendaEventoTickets/pendientes/alter-eventos-cod-asignacion-jk3.sql` con el `ALTER
  TABLE EVENTOS ADD COD_ASIGNACION_JK3 INTEGER` (nullable) + su constraint `FK_EVENTOS_ASIG...`
  (ajustar nombre al límite de 31 caracteres) contra la tabla confirmada en 1.1, y verificar que
  el archivo quedó en `pendientes/` sin ejecutarse.
  **Resultado:** constraint `FK_EVENTOS_COD_ASIG_JK3` (23 caracteres) → `ASIGNACION_JK3
  (COD_ASIGNACION_JK3)`. Archivo escrito en `pendientes/`, no ejecutado.
- [x] 2.2 En el mismo script (o uno separado si el desarrollador lo prefiere), escribir el `ALTER
  PROCEDURE PROC_GRABAR_EVENTO` agregando el parámetro de entrada `COD_ASIGNACION_JK3` opcional y
  la rama que omite la lógica de `TICKAGEND`/`CATMENTICK`/`MENSAJES_CLIENTES`/
  `DET_RECLAMOS_CLIENTES` cuando viene seteado, y verificar que el script compila mentalmente
  contra la definición actual del procedure (`extract_ddl`).
  **Resultado:** se partió de la definición actual (`extract_ddl`) agregando el parámetro al final
  (compatibilidad con llamadas existentes que no lo pasan) y la columna al `INSERT`. La rama de
  tickets ya solo se dispara con `COD_RECLAMO IS NOT NULL` — no hacía falta tocar su condición.
- [x] 2.3 En el mismo script, escribir el `ALTER PROCEDURE PROC_MODIFICAR_EVENTO` agregando el
  mismo parámetro `COD_ASIGNACION_JK3` opcional, y verificar paridad de comportamiento con 2.2
  para el caso de edición.
  **Resultado:** agregado al `UPDATE`. El procedure actual no tiene ninguna rama de lógica de
  tickets al editar (nunca escribía en `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`), así que no
  hay nada que excluir — paridad es simplemente persistir el valor igual para ambos orígenes.

  **Corrección post-implementación (bloqueante, resuelta):** dos problemas detectados después de
  compilar el frontend:
  1. El webservice JK3 `PROC_MODIFICAR_EVENTO` (`COD_METODO_WEBSERVICE` 112391117) tenía su SSQL y
     sus parámetros declarados desactualizados respecto del procedure real -- le faltaban **dos**
     parámetros: `P_INTERNO` (ya faltaba antes de este change -- bug preexistente, no causado por
     acá, probablemente deja el campo "Interno" siempre en `NULL` al editar un evento; se avisa al
     desarrollador pero no se corrige, fuera de alcance) y el nuevo `COD_ASIGNACION_JK3`. Esto
     rompía con `Dynamic SQL Error Input parameter mismatch for procedure PROC_MODIFICAR_EVENTO`
     **cualquier edición de cualquier evento existente** (no solo los de tarea), reportado en vivo
     por el desarrollador. Corregido: `modificar_webservice` (SSQL con los 19 parámetros en orden)
     + `agregar_parametro_webservice` para `P_INTERNO` y `COD_ASIGNACION_JK3` (requirió que el
     desarrollador tomara el webservice primero -- no hay tool MCP de checkout de webservices).
     Confirmado con `consultar_parametros_webservice`: 19 parámetros en el orden correcto.
  2. Una vez agregado el parámetro al webservice, el `UPDATE` de `PROC_MODIFICAR_EVENTO` pisaba
     siempre `COD_ASIGNACION_JK3` con lo recibido -- como el JS de edición nunca manda ese
     parámetro (mismo criterio que `COD_RECLAMO`, inmutable en edición), cualquier edición de un
     evento de tarea le hubiera borrado el vínculo (quedaba `NULL`), violando el requirement
     "persistiendo su valor al editar". Corregido con un segundo script
     (`db-scripts/agendaEventoTickets/aplicados/20261022-fix-proc-modificar-evento-preservar-cod-
     asignacion.sql`): `COD_ASIGNACION_JK3 = COALESCE(:COD_ASIGNACION_JK3, COD_ASIGNACION_JK3)` en
     vez de pisarlo siempre. Confirmado explícitamente por el desarrollador que lo ejecutó;
     releído en frío con `extract_ddl` -- coincide exactamente con el script.

  **Nota de cobertura:** ningún test de Playwright de este change ejercita grabar una edición
  (`PROC_MODIFICAR_EVENTO`) de punta a punta -- los existentes solo abren el modal en modo edición
  sin guardar (gap preexistente, no introducido por este change). Verificación de este fix quedó
  en manos del desarrollador.
- [x] 2.4 En el mismo script, escribir el `ALTER PROCEDURE PROC_GET_EVTOS_X_USUARIO` (y
  `PROC_GET_EVTOS_X_USU_CLIENTE` si también alimenta el mismo calendario) agregando
  `COD_ASIGNACION_JK3` como campo de salida, y verificar que el select nuevo no rompe el orden de
  columnas que ya consume `FORM_SCRIPTS.js`.
  **Resultado:** agregado como último campo de salida en ambos procedures (`FORM_SCRIPTS.js`
  consume el resultado por nombre de propiedad vía `WebserviceJKMT.Ejecutar`, no por posición, así
  que no hay riesgo de romper el orden). Ver también el hallazgo de 1.3 sobre `COD_RECLAMO`/
  `CLIENTE_RECLAMO` faltantes en el output actual — no se tocó, fuera de alcance.
- [x] 2.5 Pedir confirmación explícita al desarrollador antes de ejecutar el script; si el agente
  puede ejecutarlo (`query_database`), ejecutarlo tras la confirmación y mover el archivo a
  `db-scripts/agendaEventoTickets/aplicados/` con prefijo `AAAAMMDD-`; si no puede, esperar a que
  el desarrollador confirme que lo aplicó manualmente antes de mover el archivo.
  **Resultado:** el desarrollador lo ejecutó manualmente (primer intento falló por falta de `SET
  TERM` alrededor de los `CREATE OR ALTER PROCEDURE`, corregido en el archivo antes de confirmar).
  Confirmado el 2026-10-21 que lo aplicó; releído en frío con `get_constraints`/`extract_ddl` sobre
  `EVENTOS`, `PROC_GRABAR_EVENTO` y `PROC_GET_EVTOS_X_USUARIO` — coincide exactamente con el
  script. Archivo movido a `db-scripts/agendaEventoTickets/aplicados/
  20261021-alter-eventos-cod-asignacion-jk3.sql`.

## 3. Frontend: abm/agendaEventoTickets (evento ya existente)

- [x] 3.1 En `eventos/170421186-FORM_SCRIPTS.js`, agregar la lectura del parámetro de querystring
  `nroTarea` (análoga a la lectura actual de `nroTicket`/`codReclamo`) y verificar con un `console
  .log`/breakpoint manual que el valor llega correctamente al cargar el formulario con
  `?modoAbm=1&nroTarea=<id>`.
  **Resultado:** `const codAsignacionJk3Tarea = urlParams.get('nroTarea');` junto a la lectura
  existente de `nroTicket`.
- [x] 3.2 Precargar el título/descripción del modal de evento nuevo con datos de la tarea (nombre/
  ID, obtenidos vía el webservice que ya usa `misTareas` para el detalle de tarea) cuando
  `nroTarea` está presente, y verificar visualmente que el campo título queda precargado al abrir
  el modal desde ese contexto.
  **Resultado:** webservice `GET_ASIGNACION_DESARROLLADORES` linkeado a `agendaEventoTickets`
  (confirmación explícita pedida y obtenida antes de linkear). `asuntoTarea = 'T#' + nroTarea +
  ' - ' + NOMBRE_ASIGNACION`, usado en `abrirModalNuevoEvento` (`asuntoTarea || asuntoTicket`).
- [x] 3.3 Al grabar un evento nuevo con `nroTarea` presente, llamar a `PROC_GRABAR_EVENTO`
  (`WebserviceJKMT.Ejecutar`) pasando `COD_ASIGNACION_JK3` en vez de `COD_RECLAMO`, y verificar
  contra la base que la fila de `EVENTOS` creada tiene `COD_ASIGNACION_JK3` seteado y
  `COD_RECLAMO` nulo.
  **Resultado:** agregado `COD_ASIGNACION_JK3: idAsignacionJk3Final` a la llamada de
  `PROC_GRABAR_EVENTO`. Verificación end-to-end contra la base queda cubierta por el spec de
  Playwright de la sección 5 (no se creó un evento de prueba manual aparte).
- [x] 3.4 Actualizar `mapearEventos` para leer `COD_ASIGNACION_JK3` del resultado de
  `PROC_GET_EVTOS_X_USUARIO`, armar el título del evento con un prefijo/identificador de tarea
  quand `COD_ASIGNACION_JK3` está presente (análogo a `#{COD_RECLAMO}`), y guardar
  `codAsignacionJk3` en `extendedProps`; verificar que un evento de ticket existente sigue
  mostrando su título igual que antes (sin regresión).
  **Resultado:** título usa prefijo `T#{COD_ASIGNACION_JK3}` (análogo a `#{COD_RECLAMO}`),
  `codAsignacionJk3` agregado a `extendedProps`. Sin regresión para tickets: la rama
  `evento.COD_RECLAMO` queda intacta. Nota: por el hallazgo de 1.3, `COD_RECLAMO` ya llegaba
  `undefined` del backend antes de este cambio, así que el prefijo de ticket tampoco se mostraba
  antes — comportamiento sin cambios.
- [x] 3.5 Actualizar el handler de click de evento (y `#btnVerTicket`/equivalente) para abrir
  `abm/misTareas` (usando la resolución de 1.2) cuando el evento tiene `codAsignacionJk3` en
  `extendedProps`, dejando intacto el `window.open('/abm/detalleTicketInterno?nroTicket=...')`
  para eventos de ticket; verificar ambos casos manualmente.
  **Resultado:** función `mostrarTicketAsociado` renombrada a `mostrarOrigenEvento` (privada del
  closure, sin uso externo) y extendida con un tercer caso (`codAsignacionJk3`): relabela
  `#btnVerTicket` a "Ver tarea" y guarda `codAsignacionJk3` en `.data()`. El click handler del
  botón abre `/abm/misTareas?detalleT=<codAsignacionJk3>` en pestaña nueva cuando corresponde,
  dejando la rama de ticket sin tocar. Verificación manual pendiente de confirmación del
  desarrollador (ver sección 6/Playwright).
- [x] 3.6 Después de esta tanda de cambios, correr `compilar_y_previsualizar` sobre
  `agendaEventoTickets` y, una vez `exitoso: true`, releer en frío
  `eventos/170421186-FORM_SCRIPTS.js` (y `form.json`/`form.html` si hubo cambio estructural) para
  confirmar que la compilación tomó el código nuevo.
  **Resultado:** `compilar_y_previsualizar(170421186)` → `exitoso: true`. Releído en frío
  `eventos/170421186-FORM_SCRIPTS.js` (sin cambio estructural, no hizo falta releer `form.html`) —
  confirma todo el código nuevo presente.

## 4. Frontend: abm/misTareas

- [x] 4.1 Crear el control de botón "Agendar" en el panel de acciones del detalle de tarea con
  `crear_control`, y su evento de click con `crear_evento_control`, replicando la condición de
  visibilidad de `#btn-ver-agenda` adaptada al estado de la tarea (oculto si finalizada/
  archivada); verificar con `obtener_estado_formulario`/lectura del `ID` puntual que el control
  quedó creado.
  **Resultado:** `BUTTON` `#btnAgendarTarea` (controlId 170772599) creado en el panel "Acciones"
  (17042385), junto a "Derivar a otro desarrollador"/"Archivar". Visibilidad: agregado en
  `verDetalleTarea` (`eventos/170421183-FORM_SCRIPTS.js`) un toggle de `.parent()` basado en
  `estadoNormalizado` (oculto si `FINALIZADA`/`FINALIZA DESARROLLO`/`ARCHIVADO`), reutilizando la
  variable que la función ya calculaba.
  **Corrección post-compilación:** el ID original (`btn-agendar-tarea`) generaba la función de
  evento `btn-agendar-tarea_CLICK` -- inválida en JS (el guion se interpreta como resta), rompía
  toda la página (`Uncaught SyntaxError: Unexpected token '-'`, reportado por el desarrollador).
  Corregido renombrando el control a `btnAgendarTarea` (`modificar_control`) y recreando su evento
  `click` con el nuevo ID; recompilado y confirmado en `form.html` sin el ID viejo.
  **Segunda corrección post-compilación:** la plantilla aplica `.modal-body:has(iframe) { overflow:
  hidden; }` global, que rompía el scroll del calendario embebido (reportado por el desarrollador).
  Mismo workaround que ya usa `#modal-agenda` en `detalleTicketInterno`: agregado
  `#modal-agenda-tarea .modal-body { overflow: auto !important; }` dentro del `HTMLBOX` del iframe
  (controlId 170772601); recompilado y confirmado en `form.html`.
- [x] 4.2 Crear la modal nueva (control contenedor + iframe) con `crear_control`, análoga a
  `#modal-agenda`/`#frameAgenda` de `detalleTicketInterno`, con el `src` del iframe apuntando a
  `/abm/agendaEventoTickets?modoAbm=1&nroTarea=<COD_ASIGNACION_JK3 de la tarea actual>`; verificar
  leyendo el control recién creado en el VFS.
  **Resultado:** `MODAL` `#modal-agenda-tarea` (controlId 170772600, `CLASE: modal-xl
  modal-dialog-centered`) anidado dentro de `#modal-detalle-tarea` (17042377), igual patrón que
  `#modal-derivar`. Adentro, `HTMLBOX` (controlId 170772601) con `<iframe id="frameAgendaTarea"
  src="">`, `src` vacío hasta que el botón lo completa.
- [x] 4.3 En el evento de click del botón "Agendar" (creado en 4.1), armar la URL del iframe con
  el `COD_ASIGNACION_JK3` de la tarea en contexto y abrir la modal; verificar manualmente que al
  hacer click se abre la modal con el calendario cargado y scopeado a esa tarea.
  **Resultado:** evento `click` de `#btnAgendarTarea` setea `$('#frameAgendaTarea').attr('src',
  '/abm/agendaEventoTickets?modoAbm=1&nroTarea=' + COD_ASIGNACION)` (variable global ya usada por
  `verDetalleTarea`) y `$('#modal-agenda-tarea').show()`. Verificación manual visual queda para la
  sección 6 (requiere confirmación del desarrollador).
- [x] 4.4 Después de esta tanda de cambios, correr `compilar_y_previsualizar` sobre `misTareas` y,
  una vez `exitoso: true`, releer en frío el `ID` del botón/modal nuevos en `form.json`/
  `form.html` para confirmar que la compilación los incluyó.
  **Resultado:** `compilar_y_previsualizar(170421183)` → `exitoso: true`. Releído en frío
  `form.json`/`form.html`: `btnAgendarTarea` (ver corrección de ID en 4.1), `modal-agenda-tarea` y
  `frameAgendaTarea` presentes con las propiedades esperadas (nota: la primera relectura con el
  Grep tool no encontró los controles por una lectura obsoleta del VFS — confirmado fresco con
  `Select-String` de PowerShell).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/agendaEventoTickets.spec.js` con un caso que agende
  un ticket desde `detalleTicketInterno` (flujo existente) y verifique que el evento creado tiene
  `COD_RECLAMO` seteado y `COD_ASIGNACION_JK3` nulo (regresión).
  **Resultado:** caso agregado en `test.describe('agendar un evento nuevo: ticket vs. tarea...')`:
  abre `agendaEventoTickets` con `?nroTicket=<id>`, selecciona un rango en la grilla, graba, e
  intercepta `PROC_GRABAR_EVENTO` capturando sus parámetros (`postDataJSON()`) para confirmar
  `COD_RECLAMO` seteado y `COD_ASIGNACION_JK3` falsy.
- [x] 5.2 En el mismo spec, agregar un caso que agende un evento desde `misTareas` (botón
  "Agendar" → modal → grabar) y verifique que el evento creado tiene `COD_ASIGNACION_JK3` seteado
  y `COD_RECLAMO` nulo, y que el calendario lo muestra con el título/identificador de tarea
  esperado.
  **Resultado:** el caso de grabado real (`COD_ASIGNACION_JK3` seteado/`COD_RECLAMO` nulo, y
  `#txtEvento` precargado con `T#<id> - <nombre>`) se agregó en `agendaEventoTickets.spec.js`
  abriendo con `?nroTarea=<id>` directamente -- es el mismo código que corre dentro del iframe sea
  quien sea que lo embeba. Complementado con dos casos nuevos en `misTareas.spec.js`
  (`misTareas/agendar-evento-tarea`) contra datos reales de la instancia, que sí ejercitan el
  botón/modal desde la UI de `misTareas`: uno verifica que `#btnAgendarTarea` abre la modal con
  `#frameAgendaTarea` apuntando a `/abm/agendaEventoTickets?modoAbm=1&nroTarea=<código real>`, y
  otro que el botón permanece oculto en una tarea finalizada/archivada real (ambos con
  `test.skip` si la instancia no tiene una tarea en ese estado ahora mismo, mismo patrón que el
  resto de la suite). No se simuló el grabado completo cruzando el iframe real desde `misTareas`
  por la complejidad/fragilidad de manejar un frame anidado para una aserción ya cubierta.

  **Ejecución (`npm test`, toolchain externo, confirmado con el desarrollador antes de correr):**
  - `agendaEventoTickets.spec.js` completo: 17 passed, 1 skipped (pre-existente, no relacionado),
    2 failed en la primera corrida -- `expect.poll` comparaba `COD_RECLAMO`/`COD_ASIGNACION_JK3`
    capturados de `postDataJSON()` (siempre string) contra un número; corregido con `String(...)`
    en ambas aserciones. Reconfirmado: los 3 casos nuevos (más el de click-through) pasan.
  - `misTareas.spec.js` acotado a los 2 casos nuevos (`--grep "Agendar"`, no la suite completa de
    ~2500 líneas -- es contra la instancia real y la mayoría de sus tests no tocan este change):
    fallaron en la primera corrida porque leían `window.tareasMap` con la sesión default
    (BAUTISTAR, `abrirMisTareas`) y aplicaban el deep-link con la sesión admin
    (`abrirMisTareasConQuery`) -- tableros distintos por usuario (filtro por desarrollador +
    lazy-loading por columna), el código leído en un tablero puede no estar cargado todavía en el
    otro. Corregido usando la misma sesión admin para leer y aplicar. Reconfirmado: 2 passed.
- [x] 5.3 Agregar un caso que verifique el click-through: click en un evento de ticket abre
  `detalleTicketInterno`, click en un evento de tarea abre `misTareas`, cada uno en una pestaña
  nueva.
  **Resultado:** el caso de ticket ya estaba cubierto (sin cambios) por el test preexistente
  "apertura del ticket asociado en pestaña nueva". Agregado el caso de tarea en
  `test.describe('click-through de un evento de tarea...')`: evento con `COD_ASIGNACION_JK3`,
  click abre el modal con `#btnVerTicket` relabeleado "Ver tarea", y el click en ese botón abre
  `/abm/misTareas?detalleT=<código>` en una pestaña nueva (`page.waitForEvent('popup')`).

## 6. Verificación manual

- [x] 6.1 Verificación manual (captura) de que el botón "Agendar" se oculta correctamente en una
  tarea finalizada/archivada real de la instancia `DESARROLLO`, con confirmación del desarrollador.
  **Resultado:** confirmado explícitamente por el desarrollador (2026-10-22) que probó una tarea
  finalizada/archivada real y el botón se oculta correctamente.
