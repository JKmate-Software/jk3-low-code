# dashboardTicketsCliente / accesos-rapidos Specification

## Purpose

Reemplaza los bloques embebidos "Mis tickets"/"Mis facturas" del dashboard del cliente por una fila
de accesos directos a los ABMs correspondientes, simplificando la pantalla y evitando duplicar
listados que ya resuelven mejor esos ABMs dedicados.

## Requirements

### Requirement: Fila de accesos rápidos "Qué querés hacer"
El formulario `dashboardTicketsCliente` SHALL mostrar, a nivel raíz del formulario (sin tab
envolvente), un bloque "Qué querés hacer" (título/descripción + 4 cards de acceso, ancho `col-12`)
con 4 cards de acceso (NUEVO TICKET, MIS TICKETS, MIS FACTURAS, MI AGENDA), en reemplazo de los
paneles "Mis tickets" (`CONTROL_FORM_1704244`, grilla `GRID_TICKETS`) y "Facturas recientes"
(`CONTROL_FORM_1704243`, grilla `GRID_FACTURAS`).

#### Scenario: cliente ingresa al dashboard
- **WHEN** el cliente abre `abm/dashboardTicketsCliente`
- **THEN** ve el bloque "Qué querés hacer" con las 4 cards de acceso, y no ve ni la grilla
  `GRID_TICKETS` ni la grilla `GRID_FACTURAS`

### Requirement: Navegación de cada acceso directo
Cada card del bloque "Qué querés hacer" SHALL navegar al ABM que le corresponde.

#### Scenario: click en NUEVO TICKET
- **WHEN** el cliente hace click en la card "NUEVO TICKET"
- **THEN** el navegador redirige a `/abm/ingreso_reclamo`

#### Scenario: click en MIS TICKETS
- **WHEN** el cliente hace click en la card "MIS TICKETS"
- **THEN** el navegador redirige a `/abm/misTickets`

#### Scenario: click en MIS FACTURAS
- **WHEN** el cliente hace click en la card "MIS FACTURAS"
- **THEN** el navegador redirige a `/abm/misFacturas`

#### Scenario: click en MI AGENDA
- **WHEN** el cliente hace click en la card "MI AGENDA"
- **THEN** el navegador redirige a `/abm/agendaEvento`

### Requirement: Remoción del botón "Nuevo ticket" suelto
El formulario `dashboardTicketsCliente` SHALL eliminar el botón "Nuevo ticket"
(`CONTROL_FORM_1704214`) de la parte superior de la pantalla, dado que su función queda cubierta por
la card "NUEVO TICKET" del bloque "Qué querés hacer".

#### Scenario: cliente abre el dashboard
- **WHEN** el cliente abre `abm/dashboardTicketsCliente`
- **THEN** no ve ningún botón "Nuevo ticket" fuera del bloque "Qué querés hacer"

### Requirement: Remoción del panel "Presupuestos"
El formulario `dashboardTicketsCliente` SHALL eliminar el panel "Presupuestos"
(`CONTROL_FORM_17042335`, con sus badges "Pendientes de aprobación"/"Aprobados este mes" y el botón
"Ver Presupuestos"). **Decisión tomada en vivo durante la implementación, contradice el Non-Goal
original de la propuesta** ("no se toca el panel Presupuestos") -- pedido explícito del desarrollador
tras ver el resultado real; no se generó un ticket/change separado por tratarse de la misma sesión de
implementación.

#### Scenario: cliente abre el dashboard
- **WHEN** el cliente abre `abm/dashboardTicketsCliente`
- **THEN** no ve ningún panel "Presupuestos" en la pantalla

### Requirement: El bloque "Novedades" no cambia
El formulario `dashboardTicketsCliente` SHALL mantener sin cambios el bloque "Novedades y noticias"
(`CONTROL_FORM_1704231`).

#### Scenario: cliente abre el dashboard
- **WHEN** el cliente abre `abm/dashboardTicketsCliente`
- **THEN** el bloque "Novedades y noticias" sigue mostrando el carrusel de novedades sin cambios
