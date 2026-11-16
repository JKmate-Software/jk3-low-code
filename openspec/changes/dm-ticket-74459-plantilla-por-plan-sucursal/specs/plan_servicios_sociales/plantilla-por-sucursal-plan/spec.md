## Purpose

Permite configurar, en el ABM de planes de servicios sociales, qué plantilla de cuota periódica
corresponde a cada plan en cada sucursal donde está habilitado, para que el CRM cotice con esa plantilla.

## ADDED Requirements

### Requirement: Plantilla opcional por plan y sucursal
La grilla "Sucursales" del ABM `abm/plan_servicios_sociales` SHALL permitir elegir, para cada sucursal
asociada al plan, una plantilla de cuota periódica de la lista de plantillas existentes. La plantilla
SHALL ser opcional: una fila sin plantilla SHALL grabarse y leerse sin error.

#### Scenario: Asignar plantilla a una sucursal del plan
- **WHEN** el usuario edita un plan, agrega o modifica una fila de la grilla "Sucursales" eligiendo una
  sucursal y una plantilla, y graba el plan
- **THEN** la fila queda guardada con esa plantilla y, al volver a abrir el plan, la grilla la muestra

#### Scenario: Sucursal sin plantilla
- **WHEN** el usuario graba una fila de la grilla "Sucursales" sin elegir plantilla
- **THEN** la fila se guarda sin plantilla, igual que antes de este cambio

#### Scenario: Planes existentes
- **WHEN** se abre un plan cuyas sucursales fueron cargadas antes de este cambio
- **THEN** la grilla muestra esas sucursales sin plantilla y el plan se puede grabar sin cambios

#### Scenario: Quitar la plantilla
- **WHEN** el usuario borra la plantilla de una fila que la tenía y graba el plan
- **THEN** la fila queda sin plantilla
