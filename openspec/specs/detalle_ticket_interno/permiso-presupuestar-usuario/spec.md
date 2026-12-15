# permiso-presupuestar-usuario Specification

## Purpose

Permite marcar qué usuarios internos están habilitados para presupuestar, y usa esa marca para
ocultar el atajo de "Asociar presupuesto" en `abm/detalleTicketInterno` a quien no lo esté.

## Requirements

### Requirement: Campo PUEDE_PRESUPUESTAR en USUARIOS
La tabla `USUARIOS` SHALL tener una columna `PUEDE_PRESUPUESTAR` (`SMALLINT`, `0` o `1`, `DEFAULT
0`) que indica si ese usuario está habilitado para presupuestar. El valor por defecto para
usuarios existentes y nuevos SHALL ser `0` (no habilitado) salvo que se marque explícitamente lo
contrario.

#### Scenario: Usuario nuevo o existente sin marcar
- **WHEN** se consulta `USUARIOS.PUEDE_PRESUPUESTAR` de un usuario al que nunca se le asignó el
  valor explícitamente
- **THEN** el valor es `0`

### Requirement: Ocultar "Asociar presupuesto" sin permiso
El botón `btn-asociar-presupuesto` de `abm/detalleTicketInterno` SHALL permanecer oculto cuando el
usuario logueado (`_usuario`) no tiene `PUEDE_PRESUPUESTAR = 1`, independientemente del estado del
ticket.

#### Scenario: Usuario sin permiso de presupuestar abre un ticket activo
- **WHEN** `_usuario.PUEDE_PRESUPUESTAR !== 1` y el usuario abre `abm/detalleTicketInterno` para un
  ticket en cualquier estado
- **THEN** el contenedor de `btn-asociar-presupuesto` permanece oculto durante toda la sesión en
  ese formulario

#### Scenario: Usuario con permiso de presupuestar abre un ticket activo
- **WHEN** `_usuario.PUEDE_PRESUPUESTAR === 1` y el ticket no está en un estado final
  (`FINALIZADO`/`CANCELADO`)
- **THEN** el contenedor de `btn-asociar-presupuesto` es visible, igual que hoy

#### Scenario: Usuario con permiso de presupuestar abre un ticket finalizado
- **WHEN** `_usuario.PUEDE_PRESUPUESTAR === 1` y el ticket está en estado `FINALIZADO` o
  `CANCELADO`
- **THEN** el contenedor de `btn-asociar-presupuesto` permanece oculto, por la regla existente de
  ocultamiento de acciones en tickets finalizados (`cargarInformacionTicket`) — el permiso no
  reactiva un botón que ya se oculta por estado del ticket
