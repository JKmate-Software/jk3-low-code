## MODIFIED Requirements

### Requirement: Panel "Cumplimiento"
El formulario SHALL mostrar un panel titulado "Cumplimiento", sin ningún `SELECT` de rango de
periodo, con padding interno visible (sin contenido pegado a los bordes del panel). El panel SHALL
mostrar 3 estadísticas, obtenidas invocando `WebserviceJKMT.Ejecutar()` sobre el webservice del
stored procedure `PROC_GET_CUMPLIM_DASH_X_DES` (recibe `P_COD_USUARIO` como parámetro, resuelve
internamente `COD_DESARROLLADOR`), con los valores reales del desarrollador seleccionado:
- el porcentaje de tareas (`ASIGNACION_JK3`) con fecha de compromiso al cliente (`FECHA_COMPROMISO`
  no nula) cumplidas a tiempo, con detalle "X de Y tareas" (Y = total de tareas del desarrollador
  con `FECHA_COMPROMISO` no nula; X = de esas, las finalizadas en o antes de su
  `FECHA_COMPROMISO`), que conserva su presentación actual (no es una stat-card);
- la cantidad de tareas pendientes (no `FINALIZADA` ni `FINALIZA DESARROLLO`) con
  `FECHA_COMPROMISO` anterior a la fecha actual, mostrada como stat-card;
- la cantidad de tickets donde el desarrollador es responsable, el cliente espera respuesta (mismo
  criterio de "último mensaje no es del desarrollador" que ya usa `PROC_GET_TICK_RESP_DASH_X_DES`
  para `ESPERAN_RESPUESTA`), y pasaron más de 2 días desde ese último mensaje sin responder,
  mostrada como stat-card.

Las 2 stat-cards de este panel ("tareas vencidas", "tickets sin respuesta +2 días") SHALL seguir el
mismo patrón visual/markup que las stat-cards del panel "Tickets donde es responsable" de este
mismo formulario, y SHALL obtener su color mediante `data-stat-metrica` +
`COLORES_METRICA_STATCARD` / `aplicarColoresStatCardsDesdeDataAttrs()` (mismo mecanismo
centralizado, proveniente de la plantilla "Portal de Tickets"), en vez de una barra de progreso.
Mientras el webservice todavía no respondió, o el procedure no encuentra el usuario/desarrollador,
el panel SHALL manejar el caso sin romper el resto del dashboard, mostrando `"-"` en las 3
estadísticas en vez de un valor hardcodeado o una excepción visible. Al cambiar el desarrollador
seleccionado en `COMBO_DESARROLLADOR`, el panel SHALL recalcularse con los datos reales de ese
desarrollador.

#### Scenario: Sin selector de periodo en el panel
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Cumplimiento" no muestra ningún `SELECT` de rango de periodo

#### Scenario: Padding interno del panel
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** su contenido tiene padding interno visible, sin quedar pegado a los bordes del panel

#### Scenario: Render del panel con datos reales
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice de
  `PROC_GET_CUMPLIM_DASH_X_DES` con el `P_COD_USUARIO` preseleccionado, y el panel "Cumplimiento"
  muestra el porcentaje de cumplimiento con su detalle "X de Y tareas", la cantidad de tareas
  vencidas y la cantidad de tickets sin respuesta hace más de 2 días con los valores reales
  devueltos

#### Scenario: Tareas vencidas como stat-card
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** la cantidad de tareas pendientes con `FECHA_COMPROMISO` anterior a la fecha actual se
  muestra como stat-card, no como barra de progreso, con color obtenido vía `data-stat-metrica` +
  `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Tickets sin respuesta +2 días como stat-card
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** la cantidad de tickets donde el desarrollador es responsable, el cliente espera
  respuesta y pasaron más de 2 días sin responder se muestra como stat-card, no como barra de
  progreso, con color obtenido vía `data-stat-metrica` + `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Porcentaje de cumplimiento sin cambios
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** el porcentaje de tareas cumplidas a tiempo (con detalle "X de Y tareas") sigue
  mostrándose con su presentación actual, sin convertirse en stat-card ni en barra de progreso,
  pero con el valor real devuelto por `PROC_GET_CUMPLIM_DASH_X_DES`

#### Scenario: Sin dato todavía o usuario no encontrado, se muestra guion
- **WHEN** el webservice de `PROC_GET_CUMPLIM_DASH_X_DES` todavía no respondió, o el procedure no
  encuentra el usuario/desarrollador (`RESULTADO = 0`)
- **THEN** las 3 estadísticas del panel "Cumplimiento" muestran `"-"`, y el resto del dashboard
  sigue funcionando sin interrupción

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Cumplimiento" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `PROC_GET_CUMPLIM_DASH_X_DES` y repinta sus 3 estadísticas con los valores reales del
  desarrollador recién seleccionado

## REMOVED Requirements

### Requirement: Sin conexión a datos reales en este alcance
**Reason**: El panel "Cumplimiento" -- última excepción que describía este requirement -- pasa a
conectarse a datos reales mediante `PROC_GET_CUMPLIM_DASH_X_DES` (ver requirement "Panel
'Cumplimiento'" actualizado). Con eso, los 5 paneles y las stat cards de resumen del formulario
`abm/dashboardDetallexDesarrollador` obtienen sus datos de un webservice real; ya no queda ningún
control mostrando datos de ejemplo hardcodeados, por lo que el requirement queda vacío.
**Migration**: No aplica -- no hay comportamiento de reemplazo, el requirement simplemente deja de
tener contenido que describir.
