# aprobar-rechazar-presupuesto Specification

## Purpose

Permite que un usuario interno con `USUARIOS.PUEDE_PRESUPUESTAR = 1` apruebe o rechace un
presupuesto pendiente de un ticket directamente desde `abm/detalleTicketInterno`, con la misma
experiencia visual y de confirmación que ya usa el cliente en `abm/detalleTicket`.

## Requirements

### Requirement: Botones de aprobar/rechazar en la tarjeta de presupuesto
En `abm/detalleTicketInterno`, cada presupuesto renderizado por `cargarPresupuesto(datos)` en
`#contenedor-presupuesto` SHALL mostrar el botón "Aprobar" (`.btn-aprobar`) cuando
`pres.PUEDE_APROBAR === 1` y el botón "Rechazar/Consultar" (`.btn-rechazar`) cuando
`pres.PUEDE_RECHAZAR === 1`, pero únicamente si el usuario logueado tiene
`estadoActual.puedePresupuestar === true` (resuelto por `PROC_GET_USUARIOS_PRESUPUESTAN`, ver
capability `permiso-presupuestar-usuario`). Si el usuario no tiene el permiso, la tarjeta se
mantiene igual que hoy (solo lectura).

#### Scenario: Usuario con permiso ve presupuesto pendiente
- **WHEN** `estadoActual.puedePresupuestar === true` y `recargarPresupuesto()` trae un presupuesto
  con `ESTADO_PRESUPUESTO = 'Pendiente de aprobacion'` (`PUEDE_APROBAR = 1`, `PUEDE_RECHAZAR = 1`)
- **THEN** la tarjeta de ese presupuesto en `#contenedor-presupuesto` muestra los botones "Aprobar"
  y "Rechazar/Consultar"

#### Scenario: Usuario sin permiso ve presupuesto pendiente
- **WHEN** `estadoActual.puedePresupuestar !== true` y `recargarPresupuesto()` trae un presupuesto
  con `ESTADO_PRESUPUESTO = 'Pendiente de aprobacion'`
- **THEN** la tarjeta de ese presupuesto no muestra los botones "Aprobar" ni "Rechazar/Consultar"
  (comportamiento actual sin cambios)

#### Scenario: Presupuesto ya resuelto
- **WHEN** `estadoActual.puedePresupuestar === true` y un presupuesto tiene
  `ESTADO_PRESUPUESTO` igual a `'Aprobado'` o `'Rechazado'` (`PUEDE_APROBAR = 0`,
  `PUEDE_RECHAZAR = 0`)
- **THEN** la tarjeta de ese presupuesto no muestra los botones "Aprobar" ni "Rechazar/Consultar"

### Requirement: Modal de confirmación antes de aprobar o rechazar
Al hacer click en "Aprobar" o "Rechazar/Consultar" en `abm/detalleTicketInterno`, el sistema SHALL
abrir un modal de confirmación (`abrirConfirmacionPresupuesto(cod, accion)`) con título y texto
dinámico según la acción elegida, replicando el diseño del modal `#modal-confirmar-presu` de
`abm/detalleTicket`, y SHALL ejecutar la acción solo tras confirmar en ese modal — nunca al primer
click sobre "Aprobar"/"Rechazar/Consultar".

#### Scenario: Click en Aprobar abre el modal
- **WHEN** el usuario con permiso hace click en "Aprobar" de un presupuesto pendiente
- **THEN** se abre el modal de confirmación con título "Aprobar presupuesto <nro. comprobante>" y
  el texto de estado en verde ("Aprobado")

#### Scenario: Click en Rechazar/Consultar abre el modal
- **WHEN** el usuario con permiso hace click en "Rechazar/Consultar" de un presupuesto pendiente
- **THEN** se abre el modal de confirmación con título "Rechazar presupuesto <nro. comprobante>" y
  el texto de estado en rojo ("Rechazado")

#### Scenario: Cerrar el modal sin confirmar no ejecuta ninguna acción
- **WHEN** el usuario abre el modal de confirmación (aprobar o rechazar) y lo cierra sin confirmar
- **THEN** el presupuesto permanece en su estado anterior, sin llamar a ningún webservice de
  aprobación/rechazo

### Requirement: Confirmar ejecuta la aprobación o el rechazo
Al confirmar en el modal, el sistema SHALL invocar `aprobarPresupuesto(cod)` o
`rechazarPresupuesto(cod)` según la acción elegida, llamando respectivamente a los webservices
`PROC_APR_PRES_TICKET_PORTAL` / `PROC_RECH_PRES_TICKET_PORTAL` con `P_COD_USUARIO_APROBO` /
`P_COD_USUARIO_RECHAZO` igual a `_usuario.COD_USUARIO` del usuario interno logueado, y SHALL
refrescar el estado del ticket y del presupuesto (`recargarMensajes()`, `recargarInfoTicket()`,
`recargarPresupuesto()`) igual que hace hoy `abm/detalleTicket`.

#### Scenario: Confirmar aprobación
- **WHEN** el usuario con permiso confirma la acción "aprobar" en el modal
- **THEN** se ejecuta `WebserviceJKMT.Ejecutar("PROC_APR_PRES_TICKET_PORTAL", ...)` con
  `P_COD_USUARIO_APROBO = _usuario.COD_USUARIO`, y si el resultado es `OK === 1` la tarjeta del
  presupuesto pasa a mostrar estado "Aprobado"

#### Scenario: Confirmar rechazo
- **WHEN** el usuario con permiso confirma la acción "rechazar" en el modal
- **THEN** se ejecuta `WebserviceJKMT.Ejecutar("PROC_RECH_PRES_TICKET_PORTAL", ...)` con
  `P_COD_USUARIO_RECHAZO = _usuario.COD_USUARIO`, y si el resultado es `OK === 1` la tarjeta del
  presupuesto pasa a mostrar estado "Rechazado"

#### Scenario: Error del webservice al confirmar
- **WHEN** la llamada a `PROC_APR_PRES_TICKET_PORTAL` o `PROC_RECH_PRES_TICKET_PORTAL` devuelve
  `resultados[0].OK !== 1` o falla la llamada
- **THEN** se muestra un `BSAlert` de error con el mensaje devuelto (o uno genérico si no hay
  `ERROR_MSG`) y el presupuesto permanece en su estado anterior
