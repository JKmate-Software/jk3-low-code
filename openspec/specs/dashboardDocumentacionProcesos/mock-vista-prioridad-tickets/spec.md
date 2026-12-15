# mock-vista-prioridad-tickets Specification

## Purpose

Completa la vista "Prioridad por tickets" con los indicadores y paneles de contexto que, en esta
etapa, se muestran con datos de ejemplo mientras se define su fuente de datos real en una tarea
futura.

## Requirements

### Requirement: Stat cards de la vista "Prioridad por tickets"
La vista "Prioridad por tickets" SHALL mostrar 4 stat cards con el estilo de `dashboardDesarrollo`,
con datos reales obtenidos del procedure `PROC_GET_STATS_PRIORIDAD_DASHD` (vía webservice
`DATASET_PROCEDURE` invocado con `WebserviceJKMT.Ejecutar()` desde `170771186-FORM_onLoad.js`), para
un período fijo de 30 días, con los siguientes textos:
- "Tickets en el periodo": valor + subtexto "N procesos con al menos un ticket"
- "Procesos con tickets sin guia": valor + subtexto "Sin guia de usuario publicada: X% de los
  procesos con tickets"
- "Consultas de uso evitables": valor + subtexto "X% de las consultas de uso caen en procesos sin
  guia publicada"
- "Guias publicadas este mes": valor + subtexto "X de usuario y Y tecnica * Z en borrador esperando
  revision"

Los valores SHALL coincidir con el resultado de las queries equivalentes ejecutadas directamente
contra `RECLAMOS`, `TIPOS_TICKET`, `ARTICULOS_HELPDESK` y `ARTICULOS_HELPDESK_VERSIONES` para el
mismo período.

#### Scenario: Carga de la vista "Prioridad por tickets"
- **WHEN** el usuario entra a la vista "Prioridad por tickets"
- **THEN** se muestran los 4 stat cards, cada uno con su título y subtexto exactos, con valores
  obtenidos de `PROC_GET_STATS_PRIORIDAD_DASHD` para los últimos 30 días

#### Scenario: Valores de las stat cards consistentes con la base
- **WHEN** se compara el valor de cada stat card contra el resultado de ejecutar manualmente la
  query equivalente sobre `RECLAMOS`/`ARTICULOS_HELPDESK`/`ARTICULOS_HELPDESK_VERSIONES` para el
  mismo período de 30 días
- **THEN** los valores coinciden

### Requirement: Panel "Motivo de los tickets" a ancho completo
Debajo de la grilla de prioridad, en una fila nueva, la vista SHALL mostrar únicamente el panel
"Motivo de los tickets" (`HTMLBOX_PANEL_MOTIVO_TICKETS`), con `RESPONSIVE col-12`, ocupando el ancho
completo de la fila. El panel "Impacto de lo documentado" (`HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`) SHALL
NOT mostrarse al usuario final — queda oculto/comentado (sin eliminar el control de la base de datos)
mientras se define su fuente de datos real en una tarea futura.

El panel "Motivo de los tickets" ya NO muestra datos mock: su contenido y comportamiento están
definidos por la capability `dashboardDocumentacionProcesos/panel-motivo-tickets-datos-reales`
(selector de período y distribución real de tickets por tipo).

#### Scenario: Panel "Motivo de los tickets" visible a ancho completo
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** debajo de la grilla se muestra una fila con el panel "Motivo de los tickets" ocupando el
  ancho completo (`col-12`), con datos reales y su propio selector de período

#### Scenario: Panel "Impacto de lo documentado" oculto
- **WHEN** el usuario está en la vista "Prioridad por tickets"
- **THEN** el panel "Impacto de lo documentado" no es visible en pantalla
