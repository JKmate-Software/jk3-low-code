## 1. Base de datos

- [x] 1.1 Escribir el script del nuevo stored procedure `PROC_GET_CUMPLIM_DASH_X_DES` en
      `db-scripts/dashboard_detallex_desarrollador/pendientes/proc_get_cumplim_dash_x_des.sql`
      (contrato `P_COD_USUARIO` → `RESULTADO`/`MENSAJE_ERROR` + `PCT_CUMPLIMIENTO`,
      `TAREAS_CUMPLIDAS`, `TAREAS_CON_COMPROMISO`, `TAREAS_VENCIDAS`, `TICKETS_SIN_RESPUESTA_2D`,
      ver `design.md` - Decisions para el detalle de cada cálculo). Verificar completitud leyendo
      el `.sql` generado y confirmando que cubre los 3 casos de la spec (cumplida a tiempo,
      vencida, ticket sin respuesta +2 días) y el caso de usuario no encontrado
      (`RESULTADO = 0`).
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
      ejecutarlo (regla de seguridad de datos del repo, `CLAUDE.md`). Verificar: confirmación
      explícita registrada en la conversación antes de pasar a 1.3.
- [x] 1.3 Tras la confirmación, ejecutar el script (vía `query_database` si el agente puede
      hacerlo) y mover el archivo a
      `db-scripts/dashboard_detallex_desarrollador/aplicados/<AAAAMMDD>-proc_get_cumplim_dash_x_des.sql`.
      Si el agente no puede ejecutarlo, pedirle al desarrollador que lo corra manualmente y mover
      el archivo recién cuando confirme que lo aplicó. Verificar: el procedure existe en la base
      (`extract_ddl` o `query_database` sobre `RDB$PROCEDURES`) y el archivo quedó en `aplicados/`.

## 2. Webservice

- [x] 2.1 Crear el webservice autogenerado con `crear_webservice_desde_procedure` pasando
      `nombreProcedure: "PROC_GET_CUMPLIM_DASH_X_DES"`, linkeado al formulario
      `abm/dashboardDetallexDesarrollador` en la misma llamada. Verificar: la respuesta de la tool
      confirma la creación (o `reutilizado: true` si ya existía) y el link al formulario.
- [x] 2.2 Agregar la entrada del webservice nuevo a
      `JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/dependencias/dependencias.json`
      (sección `webservices`) y su `.md` de detalle en
      `dependencias/webservices/PROC_GET_CUMPLIM_DASH_X_DES.md` (mismo formato que
      `PROC_GET_BACKLOG_DASH_X_DES.md`). Verificar: releyendo `dependencias.json` y confirmando
      que el nuevo `.md` existe con el DDL real del procedure ya aplicado.

## 3. Eventos (JavaScript)

- [x] 3.1 Agregar la función `cargarPanelCumplimiento(codUsuario)` en
      `eventos/170771187-FORM_SCRIPTS.js` (mismo patrón que `cargarPanelTicketsResponsable`/
      `cargarPanelTareasBacklog` ya existentes en ese archivo): invoca
      `WebserviceJKMT.Ejecutar('PROC_GET_CUMPLIM_DASH_X_DES', { P_COD_USUARIO: codUsuario }, ...)`,
      valida `resultados[0].RESULTADO`, y en caso de error/`RESULTADO != 1` deja los 3 campos en
      `"-"` (sin `BSAlert` bloqueante, siguiendo la regla de "no romper el resto del dashboard" de
      la spec). En caso de éxito, pinta `#cumplimiento-pct` (porcentaje), `#cumplimiento-pct-detalle`
      ("X de Y tareas"), y usa `pintarStatCard()` para `cumplimiento-tareas-vencidas` y
      `cumplimiento-tickets-sin-responder` (mismo helper que ya usan las stat-cards de "Sus tareas
      del backlog"). Verificar: lectura del archivo editado confirmando la función y su firma.
- [x] 3.2 Agregar la llamada `cargarPanelCumplimiento(_usuario.COD_USUARIO);` en
      `eventos/170771187-FORM_onLoad.js`, junto a las demás llamadas de carga inicial de paneles.
      Verificar: la línea aparece en el archivo, en el mismo bloque que las otras 3 llamadas
      `cargarPanelX`.
- [x] 3.3 Agregar la llamada `cargarPanelCumplimiento(value);` en
      `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js`, junto a las demás llamadas
      de refresco al cambiar de desarrollador. Verificar: la línea aparece en el archivo, en el
      mismo bloque que las otras 4 llamadas `cargarPanelX`.
- [x] 3.4 Confirmar que las 2 stat-cards del panel (`cumplimiento-tareas-vencidas`,
      `cumplimiento-tickets-sin-responder`) ya tienen los atributos `data-stat-metrica` en el HTML
      del control `HTMLBOX_CUMPLIMIENTO` (deberían, por la spec ya vigente antes de este change);
      si falta alguno, agregarlo con `modificar_control` sobre `HTMLBOX_CUMPLIMIENTO`. Verificar:
      lectura de `form.json` confirmando el atributo en el markup del control.

## 4. Compilación y verificación

- [x] 4.1 Si la tarea 3.4 requirió `modificar_control`, correr `compilar_y_previsualizar` y
      esperar `exitoso: true`. Verificar: releer `form.json`/`form.html` en frío (buscar
      `HTMLBOX_CUMPLIMIENTO`/`PANEL_CUMPLIMIENTO`) y confirmar que el markup renderizado coincide
      con lo esperado.
- [x] 4.2 Probar manualmente que, al seleccionar distintos desarrolladores en `COMBO_DESARROLLADOR`,
      el panel "Cumplimiento" muestra valores reales distintos (o `"-"` si el desarrollador no
      tiene tareas con `FECHA_COMPROMISO`). Verificar: observación directa en la vista previa del
      formulario, sin ningún valor fijo tipo "92%"/"11 de 12 tareas" remanente.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar (o crear si no existe)
      `playwright/specs/dashboardDetallexDesarrollador.spec.js` con un caso que, tras seleccionar
      un desarrollador de prueba, verifique que el panel "Cumplimiento" muestra valores numéricos
      (o `"-"`) obtenidos de la respuesta real del webservice `PROC_GET_CUMPLIM_DASH_X_DES` (via
      intercepción de la llamada o verificación de que el DOM ya no contiene los valores
      hardcodeados "92%"/"11 de 12 tareas"/"1"/"0"). Verificar: el spec corre en verde contra la
      instancia local.
- [x] 5.2 Agregar un caso que cubra el cambio de desarrollador en `COMBO_DESARROLLADOR` y confirme
      que el panel "Cumplimiento" se repinta con nuevos valores. Verificar: el spec corre en verde
      contra la instancia local.
