## MODIFIED Requirements

### Requirement: Paneles de impacto y motivo
Debajo de la grilla de prioridad, en una fila nueva, la vista SHALL mostrar dos paneles, usando el
mismo componente de panel (título) ya usado en otros dashboards: "Impacto de lo documentado"
(`HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`, con un texto secundario bajo el título: "tickets en los 30 dias
antes y despues de publicar", con clases/estilo tipo `me-auto` + muted + small), con `RESPONSIVE
col-md-8`, y "Motivo de los tickets" (`HTMLBOX_PANEL_MOTIVO_TICKETS`), con `RESPONSIVE col-md-4`,
ambos lado a lado en la misma fila.

El panel "Impacto de lo documentado" SHALL mostrar los 3 procesos de ejemplo (Cierre de caja diario,
Arqueo y rendición de cobradores, Plan de pagos de deuda) como bloque estático, **en una misma fila,
lado a lado** (no apilados verticalmente): SHALL NOT incluir ningún carrusel, flechas de navegación
(`carousel-control-prev`/`carousel-control-next`) ni indicadores (`ol.carousel-indicators`), y SHALL
NOT hacer scroll o slide automático ni manual entre los procesos. Este panel sigue mostrando datos
mock.

El panel "Motivo de los tickets" ya NO muestra datos mock: su contenido y comportamiento están
definidos por la capability `dashboardDocumentacionProcesos/panel-motivo-tickets-datos-reales`
(selector de período y distribución real de tickets por tipo).

#### Scenario: Paneles visibles en la vista "Prioridad por tickets"
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** debajo de la grilla se muestran los paneles "Impacto de lo documentado" (con su subtítulo
  "tickets en los 30 dias antes y despues de publicar", con datos mock) y "Motivo de los tickets"
  (con datos reales y su propio selector de período)

#### Scenario: Paneles visibles lado a lado debajo de la grilla
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** debajo de la grilla se muestra una fila con "Impacto de lo documentado" a la izquierda
  (col-md-8, datos mock) y "Motivo de los tickets" a la derecha (col-md-4, datos reales)

#### Scenario: Impacto de lo documentado sin carrusel
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** el panel "Impacto de lo documentado" muestra los 3 procesos de ejemplo en una misma fila,
  lado a lado, como bloque fijo, sin flechas de navegación ni indicadores, y sin disparar ningún
  scroll o slide automático
