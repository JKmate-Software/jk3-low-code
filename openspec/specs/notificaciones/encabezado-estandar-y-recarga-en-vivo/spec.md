# encabezado-estandar-y-recarga-en-vivo Specification

## Purpose

Da a `abm/notificaciones` el mismo encabezado (título + breadcrumb) y la misma inicialización de
campanita en vivo que ya tienen el resto de los formularios `abm/*` del Portal de Tickets, y hace que
la grilla `GRID_NOTIFICACIONES` se refresque sola ante una notificación nueva de cualquier tipo.

## Requirements

### Requirement: Título y breadcrumb estándar
`FORM_onLoad` de `abm/notificaciones` SHALL invocar `setBreadcrumb([...])` con la misma estructura
(array de tramos navegables) que usan el resto de los formularios `abm/*` del sistema, mostrando el
título "Notificaciones" consistente con `NOMBRE` del proceso (`Notificaciones Portal`).

#### Scenario: Carga del formulario
- **WHEN** `abm/notificaciones` termina de cargar
- **THEN** el encabezado muestra título y breadcrumb con el mismo patrón visual que, por ejemplo,
  `abm/misTareas`

### Requirement: Inicializado de campanita en el onLoad
`FORM_onLoad` SHALL invocar `inicializarCampanaNotificaciones()` (función ya definida en
`plantilla.js`, reutilizada por el resto de los formularios del Portal de Tickets) al inicio de su
ejecución, antes de cargar la grilla.

#### Scenario: Campanita inicializada al cargar
- **WHEN** `abm/notificaciones` termina de cargar
- **THEN** `inicializarCampanaNotificaciones()` fue invocada y el badge de la campanita refleja el
  conteo real de pendientes del usuario/cliente actual

### Requirement: Recarga automática de la grilla ante notificación nueva de cualquier tipo
`abm/notificaciones` SHALL engancharse al mismo canal en vivo que usa la campanita
(`ControlesChat.ReSend` sobre `onNotifMsjTicketRecibido_U<COD_USUARIO>` y, si aplica,
`onNotifMsjTicketRecibido_C<COD_CLIENTE>`) vía `window.alRecibirNotificacionPropia` (definido en el
evento `FORM_SCRIPTS`) y, al recibir una notificación nueva de cualquier `TIPO_NOTIF`, SHALL volver a
invocar `notifCargarGrilla()` respetando los filtros vigentes en ese momento (ver
`notificaciones/panel-filtros`) -- no un refresco sin filtros, ni solo la actualización del badge de
la campanita.

#### Scenario: Llega un mensaje nuevo sin filtros activos
- **WHEN** el usuario tiene `abm/notificaciones` abierto sin ningún filtro aplicado y llega una
  notificación de `TIPO_NOTIF = 1` por su canal
- **THEN** `GRID_NOTIFICACIONES` se recarga sola, sin necesidad de F5, mostrando la notificación
  nueva

#### Scenario: Llega una notificación nueva con filtros activos
- **WHEN** el usuario tiene aplicado un filtro de tipo (`TIPO_NOTIF = 2`) y llega una notificación de
  `TIPO_NOTIF = 2` por su canal
- **THEN** `GRID_NOTIFICACIONES` se recarga sola manteniendo ese mismo filtro de tipo aplicado

#### Scenario: Llega una notificación de un tipo distinto al filtrado
- **WHEN** el usuario tiene aplicado un filtro de tipo (`TIPO_NOTIF = 1`) y llega una notificación de
  `TIPO_NOTIF = 2` por su canal
- **THEN** `GRID_NOTIFICACIONES` igual se recarga (la detección de notificación nueva no filtra por
  tipo), pero la fila nueva no aparece en el resultado visible porque el filtro de tipo sigue
  aplicado server-side
