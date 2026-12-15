# notificaciones-no-bloqueantes Specification

## Purpose

Define que todos los mensajes de error y confirmación del formulario emisionreclamo se muestren con `BSNotify` (no bloqueante) en vez de `BSAlert` (modal bloqueante), preservando la navegación post-guardado que hoy dispara el callback de `BSAlert`.

## Requirements

### Requirement: Mensajes del formulario vía BSNotify amarillo
Todas las funciones de `eventos/170421171-FORM_SCRIPTS.js` que hoy muestran un mensaje con `BSAlert` (`validarparamentrada`, `hayAdjuntoPendiente`, `guardarProcesoTicketCliente`, `agregarArchivoDesdeAdjunto`, `verAdjuntoEnGrilla`, `borrarAdjuntoEnGrilla`, `guardarAdjuntosReclamo`, `obtenerCodResultadoReclamoObligatorio`) SHALL mostrar ese mensaje con `BSNotify(mensaje, "warning")` en su lugar.

#### Scenario: Mensaje de error de validación
- **WHEN** `validarparamentrada()` detecta un campo obligatorio faltante
- **THEN** el mensaje de error se muestra mediante `BSNotify` en amarillo, no mediante `BSAlert`

#### Scenario: Ningún BSAlert queda en uso
- **WHEN** se revisa `eventos/170421171-FORM_SCRIPTS.js` tras el cambio
- **THEN** no existe ninguna llamada a `BSAlert(...)` en el archivo

### Requirement: Navegación post-guardado preservada tras BSNotify
En `guardarProcesoTicketCliente()`, el guardado exitoso del reclamo SHALL seguir navegando a `misTickets`/`dashboardTicketsCliente` después de mostrarse el `BSNotify` de confirmación, aun cuando `BSNotify` no soporte un callback `onClose` equivalente al que usaba `BSAlert`.

#### Scenario: Guardado exitoso navega igual que antes
- **WHEN** el reclamo se guarda correctamente y se muestra el `BSNotify` de confirmación en lugar del `BSAlert` de éxito
- **THEN** el formulario navega a la misma URL (`misTickets` o `dashboardTicketsCliente`, según corresponda) a la que navegaba el callback `onClose` del `BSAlert` original
