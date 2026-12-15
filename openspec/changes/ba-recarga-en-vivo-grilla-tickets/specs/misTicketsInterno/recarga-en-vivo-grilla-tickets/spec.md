## Purpose

Hace que `abm/misTicketsInterno` recargue solo sus stat cards y su grilla de tickets, sin F5 y sin
perder los filtros/búsqueda aplicados, cuando llega el broadcast genérico de "ticket modificado"
emitido por `detalleTicket`, `detalleTicketInterno` o `emisionReclamo`.

## ADDED Requirements

### Requirement: Recarga en vivo preservando filtros vigentes
`abm/misTicketsInterno` SHALL engancharse, vía `ControlesChat.ReSend`, al broadcast genérico de
"ticket modificado" (mismo evento fijo que emiten `detalleTicket`/`detalleTicketInterno`/
`emisionReclamo`) y, al recibirlo, SHALL recargar sus stat cards (`cargarConteoBandejas`, y
`cargarConteoMisPendientes` cuando la solapa activa es "mias") y su grilla `GRID_MISTICKETS`
(`cargarTickets`) usando los filtros ya aplicados en `filtrosActivos` (incluido cualquier texto de
búsqueda/número de ticket ya ingresado), sin resetear ningún filtro ni mostrar ningún aviso visible.
La recarga SHALL dispararse para cualquier usuario interno conectado con esta pantalla abierta, sin
importar si está o no asignado al ticket modificado.

#### Scenario: Llega el aviso sin filtros aplicados
- **WHEN** un usuario interno tiene `abm/misTicketsInterno` abierto sin ningún filtro aplicado y
  llega el broadcast de "ticket modificado" (sin importar quién lo disparó ni si está asignado al
  ticket)
- **THEN** las stat cards y `GRID_MISTICKETS` se recargan solas, sin necesidad de F5 y sin ningún
  aviso visible

#### Scenario: Llega el aviso con filtros y búsqueda aplicados
- **WHEN** un usuario interno tiene aplicado un filtro (ej. cliente, prioridad) y/o un número de
  ticket en la búsqueda, y llega el broadcast de "ticket modificado"
- **THEN** `GRID_MISTICKETS` se recarga manteniendo ese mismo filtro y ese mismo número de ticket en
  la búsqueda, sin resetearlos
