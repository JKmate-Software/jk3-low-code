# nombre-real-asignado-a Specification

## Purpose

Garantiza que el campo "asignado a" del detalle de ticket interno muestre el nombre real de la
persona asignada, en vez de su alias/username, cuando ese nombre está cargado en `USUARIOS`.

## Requirements

### Requirement: Nombre real con fallback a alias en "asignado a"

`PROC_GET_INFO_TICKET_PORTAL` (`COD_METODO_WEBSERVICE 170426`) SHALL devolver el campo `ASIGNADO_A`
aplicando `COALESCE(UD.NOMBRE, UD.ALIAS)` sobre el join ya existente
`UD.COD_USUARIO = D.COD_USUARIO_DESTINO` contra `USUARIOS`, en vez de devolver solo `UD.ALIAS`. El
formulario `detalleTicketInterno` SHALL mostrar ese valor sin transformación adicional.

#### Scenario: Usuario asignado con nombre real cargado
- **WHEN** el ticket tiene un usuario asignado (`COD_USUARIO_DESTINO`) cuyo registro en `USUARIOS`
  tiene `NOMBRE` no vacío
- **THEN** el campo "asignado a" del detalle de ticket interno muestra ese `NOMBRE`, no el `ALIAS`

#### Scenario: Usuario asignado sin nombre real cargado
- **WHEN** el ticket tiene un usuario asignado cuyo registro en `USUARIOS` tiene `NOMBRE`
  vacío/null
- **THEN** el campo "asignado a" muestra el `ALIAS` como fallback, nunca queda vacío
