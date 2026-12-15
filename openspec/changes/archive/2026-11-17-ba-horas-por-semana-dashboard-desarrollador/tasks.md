## 1. Confirmar esquema de agenda con el desarrollador

- [x] 1.1 Confirmar con el desarrollador responsable (o explorando `catalogo_jakemate`/
  `get_dependencies`/`search_objects` del MCP `jk3-*`) cuál es la tabla/esquema real de la agenda
  de tickets y tareas, y qué columna identifica al desarrollador y a la semana/fecha de cada
  registro. Verificado cuando se puede nombrar la(s) tabla(s) real(es) por nombre exacto.
  **Resuelto**: `EVENTOS` (ya usada por `PROC_GET_RESUMEN_DASH_X_DES`, mismo formulario) —
  `EVENTOS.COD_USUARIO_CREADOR` (resuelto desde `USUARIOS.COD_DESARROLLADOR`) con
  `FECHA_HASTA` no nulo son horas de agenda; `COD_RECLAMO` no nulo = atención de tickets,
  `COD_ASIGNACION_JK3` no nulo = tarea de backlog; semana = `FECHA_EVENTO`.

## 2. Base de datos

- [x] 2.1 Escribir el SQL del stored procedure `PROC_LIST_HORAS_AGENDA_SEM` (parámetros
  `P_COD_DESARROLLADOR INTEGER`, `P_CANT_SEMANAS INTEGER`; salida `SEMANA_INICIO DATE`,
  `HORAS_ATENCION_TICKETS DECIMAL(18,3)`, `HORAS_TAREAS_BACKLOG DECIMAL(18,3)`, `RESULTADO
  SMALLINT`, `MENSAJE_ERROR VARCHAR(500)` por fila, según design.md) en
  `db-scripts/dashboardDetallexDesarrollador/pendientes/crear_proc_list_horas_agenda_sem.sql`,
  usando set-based (sin cursores) y sin `WHEN ... DO`/`IN AUTONOMOUS TRANSACTION DO`. Verificado
  cuando el archivo existe en esa carpeta con el SQL completo y comentado (encabezado
  Nombre/Descripción/Última modificación).
  **Nota de ubicación**: escrito en `db-scripts/dashboard_detallex_desarrollador/pendientes/`
  (snake_case), la carpeta real ya existente (mismo esquema que
  `crear_proc_get_resumen_dash_x_des.sql`), no `dashboardDetallexDesarrollador/` tal como está
  tipeado literal en esta task.
- [x] 2.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script. Una vez
  confirmado y ejecutado (por el agente vía `query_database` si el desarrollador lo autoriza, o
  manualmente por el desarrollador), mover el archivo a
  `db-scripts/dashboardDetallexDesarrollador/aplicados/<AAAAMMDD>-crear_proc_list_horas_agenda_sem.sql`.
  Verificado cuando el procedure existe en la base (`extract_ddl` lo confirma) y el archivo quedó
  movido con el prefijo de fecha correcto.
  **Resuelto**: el desarrollador lo ejecutó manualmente; `extract_ddl` confirma el procedure en la
  base; movido a `db-scripts/dashboard_detallex_desarrollador/aplicados/20261117-crear_proc_list_horas_agenda_sem.sql`.

## 3. Webservice

- [x] 3.1 Crear el webservice `PROC_LIST_HORAS_AGENDA_SEM` (mismo nombre que el procedure, sin
  prefijo) con la tool MCP `crear_webservice_desde_procedure` (`nombreProcedure`), linkeándolo a
  `abm/dashboardDetallexDesarrollador` en la misma llamada. Verificado cuando la respuesta de la
  tool confirma la creación/link (`reutilizado: false` o `true` si ya existía).
  **Resuelto**: creado, `codMetodoWebservice: 17077106`, `reutilizado: false`, linkeado a 170771187.
  **Actualización posterior**: el SP se modificó para reemplazar `P_COD_DESARROLLADOR` por
  `P_COD_USUARIO` (mismo dominio que `PROC_GET_RESUMEN_DASH_X_DES`, cambiado por el desarrollador
  en paralelo). Reutilizar `crear_webservice_desde_procedure` NO actualizó el SSQL ni los
  parámetros del webservice ya existente — se corrigió a mano con `modificar_webservice` (SSQL
  `SELECT * FROM PROC_LIST_HORAS_AGENDA_SEM(@P_COD_USUARIO, @P_CANT_SEMANAS)`) y
  `modificar_parametro_webservice` (renombrando el parámetro `17077331` a `P_COD_USUARIO`).
- [x] 3.2 Antes de usarlo desde JS, consultar `consultar_webservice_por_nombre`/
  `consultar_parametros_webservice` para confirmar los nombres exactos de los parámetros
  registrados (`P_COD_DESARROLLADOR`, `P_CANT_SEMANAS` o los que haya autogenerado
  `PROC_AUTOGENERAR_WS_FROM_PROC`) — no asumir que coinciden literal con la firma del SP.
  Verificado cuando se tiene la lista real de parámetros del webservice.
  **Resuelto**: tras la corrección de arriba, `consultar_webservice_por_nombre` confirma el SSQL y
  el parámetro `P_COD_USUARIO`/`P_CANT_SEMANAS`, coincidiendo con la firma real del SP.
- [x] 3.3 Mostrar al desarrollador la tabla de dependencia nueva (webservice
  `PROC_LIST_HORAS_AGENDA_SEM` → formulario `dashboardDetallexDesarrollador`) y, con su
  confirmación explícita, declararla en `dependencias/dependencias.json` del formulario.
  Verificado cuando el archivo incluye la entrada nueva.
  **Resuelto**: confirmado por el desarrollador; `dependencias.json` ya incluye la entrada
  (autogenerada al linkear) y `dependencias/webservices/PROC_LIST_HORAS_AGENDA_SEM.md` refleja la
  firma real (`P_COD_USUARIO`, `P_CANT_SEMANAS`).

## 4. JavaScript del formulario

- [x] 4.1 Leer completo `eventos/170771187-FORM_SCRIPTS.js` para confirmar si ya existe un
  handler de `change` de `COMBO_DESARROLLADOR` que dispare refrescos de otros paneles, y decidir
  si enganchar ahí o agregar un listener dedicado para este panel (según lo dejado abierto en
  design.md - Decisions). Verificado cuando queda identificado el punto de enganche exacto
  (nombre de función/evento).
  **Resuelto**: `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js` ya dispara
  `cargarStatCardsResumen(value)` al cambiar el combo — se reutiliza ese mismo punto.
- [x] 4.2 Modificar `iniciarGraficoHorasPorSemana()` para que, en vez de usar
  `atencionTickets`/`tareasBacklog` hardcodeados, invoque
  `WebserviceJKMT.Ejecutar('PROC_LIST_HORAS_AGENDA_SEM', params, onExito, onError)` pasando el
  `COD_DESARROLLADOR` seleccionado en `COMBO_DESARROLLADOR` (extrayendo el valor real del control,
  nunca el objeto jQuery) y la cantidad de semanas (8), validando que la respuesta no esté vacía
  antes de indexarla. Verificado compilando y abriendo el formulario: el gráfico muestra datos
  provenientes del webservice (confirmable viendo la llamada de red o el payload en
  `read_network_requests`/consola).
  **Nota de dominio**: en paralelo a esta implementación, `COMBO_DESARROLLADOR` pasó a trabajar en
  `COD_USUARIO` (no `COD_DESARROLLADOR`) — ver actualización de 3.1/design.md. `iniciarGraficoHorasPorSemana(codUsuario)`
  recibe ese valor ya extraído (`value` del evento, no el objeto jQuery) y llama al webservice con
  `P_COD_USUARIO`/`P_CANT_SEMANAS: 8`, validando `resultados.length` y `RESULTADO == 1` antes de
  indexar.
- [x] 4.3 Ajustar `etiquetasUltimasSemanas()` (o el punto donde se arman las etiquetas del eje X)
  para marcar en negrita la etiqueta correspondiente a la semana cuyo `SEMANA_INICIO` coincide con
  la semana de `CURRENT_DATE` (comparación hecha en JS contra la fecha de hoy, según design.md).
  Verificado visualmente: la columna de la semana actual se distingue en negrita del resto.
  **Resuelto**: `renderizarGraficoHorasPorSemana()` calcula `indiceSemanaActual` comparando cada
  `SEMANA_INICIO` contra `moment().startOf("isoWeek")`, y `ticks.font`/`ticks.color` en el eje X
  aplican negrita a ese índice (mismo patrón que `iniciarGraficoTendencia7d` de
  abm/dashboardDesarrollo). Pendiente de verificación visual real en 6.1.
- [x] 4.4 Enganchar el refresco decidido en 4.1: al cambiar `COMBO_DESARROLLADOR`, volver a llamar
  `iniciarGraficoHorasPorSemana()` con el desarrollador nuevo. Verificado cambiando el combo en el
  formulario y confirmando que el gráfico se recalcula con otros valores.
  **Resuelto**: se agregó `iniciarGraficoHorasPorSemana(value);` junto a `cargarStatCardsResumen(value);`
  en `COMBO_DESARROLLADOR_ONSELECTITEM.js`. Pendiente de verificación funcional real en 5.x/6.1.
- [x] 4.5 Compilar y previsualizar los cambios con `compilar_y_previsualizar`, esperar
  `exitoso: true`, y releer en frío `eventos/170771187-FORM_SCRIPTS.js` (y `form.json` si cambió
  algo estructural) buscando puntualmente las funciones tocadas, no listando el árbol completo.
  Verificado cuando la respuesta de la tool confirma éxito y la relectura muestra el código
  esperado.
  **Resuelto**: `compilar_y_previsualizar` devolvió `exitoso: true`/`compiladoExitosamente: true`.
  No se tocó ningún control (solo JS de eventos ya existentes), así que no hay `ID` estructural
  nuevo que verificar en `form.json`/`form.html`; se confirmó que `#horasPorSemanaChart` sigue
  presente en `form.html`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar (o crear si no existe)
  `playwright/specs/dashboardDetallexDesarrollador.spec.js` agregando un caso que abra el
  formulario como admin, seleccione un desarrollador en `COMBO_DESARROLLADOR`, y verifique que el
  panel "Horas por semana" renderiza el gráfico sin usar los valores mockeados anteriores (por
  ejemplo, interceptando la llamada a `WebserviceJKMT.Ejecutar` con nombre
  `PROC_LIST_HORAS_AGENDA_SEM` y confirmando que se dispara con el `COD_DESARROLLADOR`
  seleccionado).
  **Resuelto**: test "el panel 'Horas por semana' invoca PROC_LIST_HORAS_AGENDA_SEM..." —
  intercepta la llamada vía `esperarLlamadaHoras()`, valida datasets contra la respuesta real y
  la negrita de la semana actual. También se agregó `PROC_LIST_HORAS_AGENDA_SEM` a
  `METODOS_PERMITIDOS` del test de "ningún panel hardcodeado invoca...". Dominio: con el
  `COMBO_DESARROLLADOR` ya migrado a `COD_USUARIO`, el parámetro verificado es `COD_USUARIO`, no
  `COD_DESARROLLADOR`.
- [x] 5.2 Agregar un caso que, tras cambiar `COMBO_DESARROLLADOR` a otro desarrollador, confirme
  que el gráfico se recalcula (nueva llamada al webservice con el `COD_DESARROLLADOR` nuevo).
  **Resuelto**: test "cambiar la selección del combo recalcula el panel 'Horas por semana'...".
  **Ejecutado y verificado**: `npm test -- specs/dashboardDetallexDesarrollador.spec.js -g "Horas
  por semana"` — 4/4 passed (los 2 tests nuevos de 5.1/5.2 + 2 preexistentes que matchean el
  filtro). Durante la corrida se ajustó: (a) desenvolver la respuesta cruda del webservice con
  `filasDesdeRespuestaWs()` (helper agregado por el desarrollador en paralelo, la respuesta HTTP
  viene como `{resultado:{Table:[...]}}`, no un array plano) en los dos tests nuevos; (b) la
  verificación de negrita de la semana actual no podía leer `ticks.font` como función una vez que
  Chart.js resuelve sus opciones scriptable (`TypeError: ... is not a function`) — se expuso
  `window.horasPorSemanaIndiceSemanaActual` en `renderizarGraficoHorasPorSemana()` y el test
  verifica ese valor en vez de inspeccionar las opciones internas de Chart.js.

## 6. Verificación manual

- [x] 6.1 Confirmar visualmente (con el desarrollador, captura si es posible) que la etiqueta de
  la semana actual se ve en negrita en el gráfico y que el resto de los paneles del dashboard
  (stat cards, "En que se fue el tiempo", etc.) siguen sin cambios, mostrando sus valores de
  ejemplo de siempre.
  **Resuelto**: confirmado por el desarrollador, probado en vivo.
