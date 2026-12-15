## MODIFIED Requirements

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
