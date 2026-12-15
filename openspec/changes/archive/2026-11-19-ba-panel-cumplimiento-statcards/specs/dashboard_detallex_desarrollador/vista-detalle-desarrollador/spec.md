## MODIFIED Requirements

### Requirement: Panel "Cumplimiento"
El formulario SHALL mostrar un panel titulado "Cumplimiento", sin ningún `SELECT` de rango de
periodo, con padding interno visible (sin contenido pegado a los bordes del panel). El panel SHALL
mostrar 3 estadísticas con valores de ejemplo:
- el porcentaje de tareas con fecha de compromiso al cliente cumplidas a tiempo (con detalle "X de
  Y tareas"), que conserva su presentación actual (no es una stat-card);
- la cantidad de tareas pendientes con fecha de compromiso vencida, mostrada como stat-card;
- la cantidad de tickets donde el desarrollador es responsable, el cliente espera respuesta, y
  pasaron más de 2 días sin responder, mostrada como stat-card.

Las 2 stat-cards de este panel ("tareas vencidas", "tickets sin respuesta +2 días") SHALL seguir el
mismo patrón visual/markup que las stat-cards del panel "Tickets donde es responsable" de este
mismo formulario, y SHALL obtener su color mediante `data-stat-metrica` +
`COLORES_METRICA_STATCARD` / `aplicarColoresStatCardsDesdeDataAttrs()` (mismo mecanismo
centralizado, proveniente de la plantilla "Portal de Tickets"), en vez de una barra de progreso.

#### Scenario: Sin selector de periodo en el panel
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Cumplimiento" no muestra ningún `SELECT` de rango de periodo

#### Scenario: Padding interno del panel
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** su contenido tiene padding interno visible, sin quedar pegado a los bordes del panel

#### Scenario: Tareas vencidas como stat-card
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** la cantidad de tareas pendientes con fecha de compromiso vencida se muestra como
  stat-card, no como barra de progreso, con color obtenido vía `data-stat-metrica` +
  `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Tickets sin respuesta +2 días como stat-card
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** la cantidad de tickets donde el desarrollador es responsable, el cliente espera
  respuesta y pasaron más de 2 días sin responder se muestra como stat-card, no como barra de
  progreso, con color obtenido vía `data-stat-metrica` + `aplicarColoresStatCardsDesdeDataAttrs()`

#### Scenario: Porcentaje de cumplimiento sin cambios
- **WHEN** el panel "Cumplimiento" se renderiza
- **THEN** el porcentaje de tareas cumplidas a tiempo (con detalle "X de Y tareas") sigue
  mostrándose con su presentación actual, sin convertirse en stat-card ni en barra de progreso
