# stat-cards-no-clickeables Specification

## Purpose

Las stat-cards del dashboard de tickets interno son elementos puramente informativos: no deben
disparar ninguna navegación al interactuar con ellas.

## Requirements

### Requirement: Stat-cards sin interacción de click
Las stat-cards de `CONTROL_FORM_17042119` en `abm/dashboardTicketsInterno` (las que hoy traen
`data-stat-estado` o `data-stat-metrica`) SHALL NOT ejecutar ninguna navegación ni redirección al
hacer click, y SHALL NOT mostrar cursor de elemento clickeable (`cursor: pointer`).

#### Scenario: Click en una stat-card de estado
- **WHEN** el usuario hace click sobre una stat-card que representa un `ESTADO` puntual (por
  ejemplo, "Finalizados", con `data-stat-estado="FINALIZADO"`)
- **THEN** no ocurre ninguna navegación ni cambio de URL, y el cursor sobre la card es el cursor por
  defecto (no `pointer`)

#### Scenario: Click en una stat-card de métrica agregada
- **WHEN** el usuario hace click sobre una stat-card que representa una métrica agregada (por
  ejemplo, "Total" o "Sin asignar", con `data-stat-metrica`)
- **THEN** no ocurre ninguna navegación hacia `/abm/misTicketsInterno` ni hacia ningún otro destino
