## Purpose

Permite al usuario cambiar entre las dos vistas del dashboard de documentación de procesos
("Prioridad por tickets" y "Consultar documentación") sin recargar la página, con el mismo mecanismo
de toggle ya usado en `misTicketsInterno`.

## ADDED Requirements

### Requirement: Encabezado del formulario
El formulario `abm/dashboardDocumentacionProcesos` SHALL mostrar un breadcrumb y un título "Dashboard
documentacion procesos", con el mismo estilo que el resto de las páginas del sistema.

#### Scenario: Carga inicial del formulario
- **WHEN** el usuario abre `abm/dashboardDocumentacionProcesos`
- **THEN** se muestra el breadcrumb correspondiente y el título "Dashboard documentacion procesos"

### Requirement: Toggle de dos vistas
El formulario SHALL ofrecer un selector de dos vistas tipo toggle ("Prioridad por tickets" /
"Consultar documentación"), con un botón activo resaltado, replicando el mismo patrón de marcado y
clases de botón activo/inactivo que usa `misTicketsInterno` para su selector de vistas.

#### Scenario: Cambio de vista sin recarga
- **WHEN** el usuario hace click en el botón "Consultar documentación" estando en la vista "Prioridad
  por tickets"
- **THEN** se muestra el contenido de la vista "Consultar documentación", el botón
  "Consultar documentación" queda marcado como activo, y la página no recarga

#### Scenario: Vista inicial por defecto
- **WHEN** el usuario abre el formulario por primera vez
- **THEN** la vista "Prioridad por tickets" se muestra activa por defecto
