**Tarea JKmate:** #6029 -- Quitar captcha de validación en login del cliente (página de tickets)

## Why

El formulario `abm/loginAtencionTickets` (login del cliente para el portal de tickets) sigue
mostrando el widget de reCAPTCHA, pero el llamado al webservice `account/getLoginValido` ya tiene
comentado el envío del token (`//recaptcha: $('#g-recaptcha-response').val()` en
`170421166-FORM_SCRIPTS.js`). El widget quedó como resabio visual sin función real, generando
fricción innecesaria en el login sin aportar ninguna validación efectiva.

## What Changes

- Quitar el widget de reCAPTCHA (placeholder `[RECAPTCHA]`) del control HTMLBOX `mensaje`
  (`COD_PROCESO_SISTEMA_CONTROL` 170428) del formulario `abm/loginAtencionTickets`, dejando el resto
  del `TEXTO` de ese control (mensajes de error de login) intacto.
- No se toca el JS del evento `CP1_INICIAR_CLICK` / función `sesion()` — el envío del `recaptcha` ya
  está comentado, así que el llamado a `account/getLoginValido` queda igual.

## Capabilities

### New Capabilities
- `loginAtencionTickets/quitar-captcha-login`: el formulario de login del cliente para el portal de
  tickets deja de renderizar el widget de reCAPTCHA.

### Modified Capabilities
(ninguna — no existe capability previa documentada para este formulario)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421166-loginAtencionTickets` (`abm/loginAtencionTickets`),
  control HTMLBOX `mensaje` (`COD_PROCESO_SISTEMA_CONTROL` 170428).
- **Tools MCP**: `modificar_control` sobre el control 170428 (propiedad `TEXTO`), seguido de
  `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema (no hay DDL ni INSERT involucrado).
- **Dependencias nuevas**: ninguna — no se agrega ni quita ningún webservice/browser/reporte de
  `dependencias/dependencias.json`.
