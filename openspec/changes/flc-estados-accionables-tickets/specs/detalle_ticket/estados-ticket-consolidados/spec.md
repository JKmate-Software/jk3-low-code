## Purpose

Define el catálogo final y completo de estados que un cliente puede ver para su ticket, consolidando los que hoy son indistinguibles en uno solo, para que el estado mostrado comunique algo útil en vez de ser ruido interno.

## ADDED Requirements

### Requirement: Catálogo consolidado de estados visibles para el cliente
El portal cliente (`abm/detalleTicket`, `abm/misTickets`, `abm/dashboardTicketsCliente`) SHALL mostrar, como estado de un ticket, únicamente uno de estos siete valores de `ESTADOS_RECLAMOS.ESTADO`: `EN TRÁMITE`, `PRESUPUESTO PENDIENTE APROBACIÓN`, `PRESUPUESTO APROBADO`, `AGENDADO`, `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE`, `FINALIZADO`, `CANCELADO`. Los valores `INICIADO`, `INICIADO Y EN TRÁMITE` y `A PRESUPUESTAR` dejan de asignarse a tickets nuevos y no deben volver a aparecer como estado de un ticket activo.

#### Scenario: Ticket recién creado o en cualquier etapa interna previa a agenda/presupuesto
- **WHEN** un ticket tiene como último resultado cualquiera de `PARA REVISAR`, `PARA AGENDAR`, `PARA ENVIAR PRESUPUESTO` o `EN GESTIÓN`
- **THEN** el estado que ve el cliente es `EN TRÁMITE` en los tres formularios del portal

#### Scenario: Ticket finalizado, con o sin facturación pendiente
- **WHEN** un ticket tiene como último resultado `FINALIZADO OK`, `CERRADO`, `A FACTURAR` o `FACTURADO`
- **THEN** el estado que ve el cliente es `FINALIZADO` en los tres formularios del portal (la distinción de facturación es interna, no se expone al cliente)

### Requirement: Sin cambios en los procedures que alimentan el portal
`PROC_GET_TICKETS_CLIENTE_PORTAL` y `PROC_GET_INFO_TICKET_PORTAL` SHALL seguir devolviendo `ESTADOS_RECLAMOS.ESTADO` tal cual, sin transformación ni mapeo adicional — la consolidación se logra enteramente por el catálogo de datos (qué estados existen y a qué resultados se asignan tickets nuevos), no por lógica nueva en estos procedures.

#### Scenario: Procedure del portal sin modificar
- **WHEN** se compara la firma y la lógica de `PROC_GET_TICKETS_CLIENTE_PORTAL` antes y después de este change
- **THEN** no hay diferencias — el procedure no fue tocado
