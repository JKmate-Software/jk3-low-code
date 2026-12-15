## Purpose

Completa la vista "Prioridad por tickets" con los indicadores y paneles de contexto que, en esta
etapa, se muestran con datos de ejemplo mientras se define su fuente de datos real en una tarea
futura.

## ADDED Requirements

### Requirement: Stat cards de la vista "Prioridad por tickets"
La vista "Prioridad por tickets" SHALL mostrar 4 stat cards con el estilo de `dashboardDesarrollo`,
con datos quemados/mock y los siguientes textos:
- "Tickets en el periodo": valor + subtexto "N procesos con al menos un ticket"
- "Procesos con tickets sin guia": valor + subtexto "Sin guia de usuario publicada: X% de los
  procesos con tickets"
- "Consultas de uso evitables": valor + subtexto "X% de las consultas de uso caen en procesos sin
  guia publicada"
- "Guias publicadas este mes": valor + subtexto "X de usuario y Y tecnica * Z en borrador esperando
  revision"

#### Scenario: Carga de la vista "Prioridad por tickets"
- **WHEN** el usuario entra a la vista "Prioridad por tickets"
- **THEN** se muestran los 4 stat cards, cada uno con su título y subtexto exactos, con valores mock

### Requirement: Paneles de impacto y motivo
Debajo de la grilla de prioridad, la vista SHALL mostrar dos paneles con datos mock, usando el mismo
componente de panel (título) ya usado en otros dashboards: "Impacto de lo documentado" (con un texto
secundario bajo el título: "tickets en los 30 dias antes y despues de publicar", con clases/estilo
tipo `me-auto` + muted + small) y "Motivo de los tickets".

#### Scenario: Paneles visibles en la vista "Prioridad por tickets"
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** debajo de la grilla se muestran los paneles "Impacto de lo documentado" (con su subtítulo
  "tickets en los 30 dias antes y despues de publicar") y "Motivo de los tickets", ambos con datos mock
