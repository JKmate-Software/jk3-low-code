## REMOVED Requirements

### Requirement: Botón "Ver todas las notificaciones" como placeholder sin funcionalidad
**Reason**: El formulario de destino (`abm/notificaciones`) ya existe -- el botón deja de ser un
placeholder y pasa a navegar a él.
**Migration**: Ver el nuevo requirement "Botón 'Ver todas las notificaciones' navega a
abm/notificaciones" en esta misma capability.

#### Scenario: Click en "Ver todas las notificaciones" no hace nada
- **WHEN** el usuario hace click en el botón "Ver todas las notificaciones" del dropdown
- **THEN** no ocurre ninguna navegación ni acción visible (placeholder sin funcionalidad)

## ADDED Requirements

### Requirement: Botón "Ver todas las notificaciones" navega a abm/notificaciones
El dropdown SHALL mostrar un link "Ver todas las notificaciones" al pie del listado, con la ruta
fija a `abm/notificaciones` (sin lógica en JS, ya que el destino nunca varía en runtime).

#### Scenario: Click en "Ver todas las notificaciones" navega al formulario
- **WHEN** el usuario hace click en "Ver todas las notificaciones" del dropdown
- **THEN** el navegador va a `abm/notificaciones`
