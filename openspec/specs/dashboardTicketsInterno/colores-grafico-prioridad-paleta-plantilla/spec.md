# colores-grafico-prioridad-paleta-plantilla Specification

## Purpose

Los colores del gráfico de distribución de tickets por prioridad del dashboard interno deben
representar visualmente la misma identidad de color que el resto del sistema ya usa para cada
prioridad, en vez de un mapeo propio del formulario.

## Requirements

### Requirement: Colores del pie chart de prioridades alineados a la paleta centralizada
Los colores de relleno y borde de cada segmento del gráfico `grafico-prioridades` (módulo
`GraficoPrioridades` en `170421174-FORM_SCRIPTS.js`, formulario `abm/dashboardTicketsInterno`) SHALL
resolverse a partir de la paleta de prioridad centralizada expuesta por `plantilla.js` (Plantilla
"Portal de Tickets": `getEstiloPrioridad`/`getColorBadgeCss`/`colorStatCardPrioridad`), en vez de un
mapeo de colores hex definido de forma independiente en el propio formulario.

#### Scenario: Segmento de una prioridad con identidad de color ya definida
- **WHEN** el gráfico de distribución de tickets por prioridad renderiza el segmento correspondiente
  a una prioridad con identidad de color ya definida en la paleta centralizada (`CRITICA`, `URGENTE`,
  `ALTA`, `MEDIA`, `BAJA` o `SIN ASIGNAR`)
- **THEN** el color de relleno y de borde de ese segmento coincide con el color de esa misma
  prioridad en la paleta centralizada de `plantilla.js`, no con un valor hex propio del dashboard

#### Scenario: Agregar o modificar el color de una prioridad
- **WHEN** se agrega una prioridad nueva o se modifica el color de una prioridad existente en la
  paleta centralizada de `plantilla.js`
- **THEN** el gráfico de distribución de tickets por prioridad refleja ese color sin requerir cambios
  en el código del formulario `abm/dashboardTicketsInterno`
