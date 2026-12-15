## Purpose

Hace que `abm/misTickets` (vista cliente) recargue su grilla de tickets, sin F5, cuando llega el
broadcast genérico de "ticket modificado" y el ticket modificado pertenece al cliente logueado en
esa sesión.

## ADDED Requirements

### Requirement: Recarga en vivo solo para tickets propios del cliente
`abm/misTickets` SHALL engancharse, vía `ControlesChat.ReSend`, al broadcast genérico de "ticket
modificado" (mismo evento fijo que emiten `detalleTicket`/`detalleTicketInterno`/`emisionReclamo`) y,
al recibirlo, SHALL comparar el `codCliente` del payload contra `_usuario.COD_CLIENTE` de la sesión:
si coinciden, SHALL recargar su grilla (`cargarTickets`); si no coinciden (el ticket es de otro
cliente), SHALL NOT recargar nada.

#### Scenario: Llega el aviso de un ticket propio
- **WHEN** el cliente logueado tiene `abm/misTickets` abierto y llega el broadcast de "ticket
  modificado" con `codCliente` igual al de su sesión
- **THEN** la grilla se recarga sola, sin necesidad de F5

#### Scenario: Llega el aviso de un ticket de otro cliente
- **WHEN** el cliente logueado tiene `abm/misTickets` abierto y llega el broadcast de "ticket
  modificado" con `codCliente` distinto al de su sesión
- **THEN** no pasa nada -- la grilla no se recarga
