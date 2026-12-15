## MODIFIED Requirements

### Requirement: Link a dashboardDesarrollo dentro de la sección
La sección "Dashboards" SHALL contener tres ítems de navegación (`<a>`), con el mismo patrón
markup que los demás items del sidebar (`nav-link d-flex align-items-center` + `sidebar-icon
icon-*` + `span.ocultar-al-contraer`), usando clases `icon-*` ya existentes en el set de íconos de
la plantilla:
- Uno con `href` apuntando a `/abm/dashboardDesarrollo` (texto "Estadisticas de equipo").
- Uno con `href` apuntando a `/abm/dashboardDetallexDesarrollador` (texto "Detalle por
  desarrollador").
- Uno con `href` apuntando a `/abm/dashboardDocumentacionProcesos` (texto "Documentación de
  Procesos").

#### Scenario: El link del item navega al formulario correcto
- **WHEN** un usuario admin hace click en el item "Estadisticas de equipo" de la sección
  "Dashboards"
- **THEN** el navegador navega a `/abm/dashboardDesarrollo`

#### Scenario: El link de Detalle por desarrollador navega al formulario correcto
- **WHEN** un usuario admin hace click en el item "Detalle por desarrollador" de la sección
  "Dashboards"
- **THEN** el navegador navega a `/abm/dashboardDetallexDesarrollador`

#### Scenario: El link de Documentación de Procesos navega al formulario correcto
- **WHEN** un usuario admin hace click en el item "Documentación de Procesos" de la sección
  "Dashboards"
- **THEN** el navegador navega a `/abm/dashboardDocumentacionProcesos`
