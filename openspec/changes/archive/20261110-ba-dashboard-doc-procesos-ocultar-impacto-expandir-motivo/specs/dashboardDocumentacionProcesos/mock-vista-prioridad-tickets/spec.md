## REMOVED Requirements

### Requirement: Paneles de impacto y motivo
**Reason**: El layout de dos paneles lado a lado (impacto col-md-8 + motivo col-md-4) se reemplaza
por un único panel visible a ancho completo; el panel "Impacto de lo documentado" queda oculto
mientras se define su fuente de datos real en una tarea futura.
**Migration**: No aplica — no hay API pública ni consumidores externos de este layout.

Debajo de la grilla de prioridad, en una fila nueva, la vista SHALL mostrar dos paneles con datos
mock, usando el mismo componente de panel (título) ya usado en otros dashboards: "Impacto de lo
documentado" (`HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`, con un texto secundario bajo el título: "tickets
en los 30 dias antes y despues de publicar", con clases/estilo tipo `me-auto` + muted + small), con
`RESPONSIVE col-md-8`, y "Motivo de los tickets" (`HTMLBOX_PANEL_MOTIVO_TICKETS`), con `RESPONSIVE
col-md-4`, ambos lado a lado en la misma fila.

El panel "Impacto de lo documentado" SHALL mostrar los 3 procesos de ejemplo (Cierre de caja diario,
Arqueo y rendición de cobradores, Plan de pagos de deuda) como bloque estático, **en una misma fila,
lado a lado** (no apilados verticalmente): SHALL NOT incluir ningún carrusel, flechas de navegación
(`carousel-control-prev`/`carousel-control-next`) ni indicadores (`ol.carousel-indicators`), y SHALL
NOT hacer scroll o slide automático ni manual entre los procesos.

#### Scenario: Paneles visibles en la vista "Prioridad por tickets"
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** debajo de la grilla se muestran los paneles "Impacto de lo documentado" (con su subtítulo
  "tickets en los 30 dias antes y despues de publicar") y "Motivo de los tickets", ambos con datos mock

#### Scenario: Paneles visibles lado a lado debajo de la grilla
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** debajo de la grilla se muestra una fila con "Impacto de lo documentado" a la izquierda
  (col-md-8) y "Motivo de los tickets" a la derecha (col-md-4), ambos con datos mock

#### Scenario: Impacto de lo documentado sin carrusel
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** el panel "Impacto de lo documentado" muestra los 3 procesos de ejemplo en una misma fila,
  lado a lado, como bloque fijo, sin flechas de navegación ni indicadores, y sin disparar ningún
  scroll o slide automático

## ADDED Requirements

### Requirement: Panel "Motivo de los tickets" a ancho completo
Debajo de la grilla de prioridad, en una fila nueva, la vista SHALL mostrar únicamente el panel
"Motivo de los tickets" (`HTMLBOX_PANEL_MOTIVO_TICKETS`), con `RESPONSIVE col-12`, ocupando el ancho
completo de la fila. El panel "Impacto de lo documentado" (`HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`) SHALL
NOT mostrarse al usuario final — queda oculto/comentado (sin eliminar el control de la base de datos)
mientras se define su fuente de datos real en una tarea futura.

#### Scenario: Panel "Motivo de los tickets" visible a ancho completo
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** debajo de la grilla se muestra una fila con el panel "Motivo de los tickets" ocupando el
  ancho completo (`col-12`), con sus datos mock

#### Scenario: Panel "Impacto de lo documentado" oculto
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** el panel "Impacto de lo documentado" no es visible en pantalla
