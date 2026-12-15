# loginAtencionTickets/quitar-captcha-login Specification

## Purpose

Define el comportamiento del formulario `abm/loginAtencionTickets` (login del cliente del portal
de tickets) respecto al widget de reCAPTCHA, que deja de renderizarse por no aportar ninguna
validación efectiva.

## Requirements

### Requirement: Login del portal de tickets sin widget de reCAPTCHA

El formulario `abm/loginAtencionTickets` SHALL renderizar el control HTMLBOX `mensaje`
(`COD_PROCESO_SISTEMA_CONTROL` 170428) sin el placeholder `[RECAPTCHA]`, manteniendo el resto de su
contenido (título de bienvenida, `label#label-error` y el bloque `#alert-login-error` para mensajes
de error de login).

#### Scenario: Carga del formulario de login
- **WHEN** se carga `abm/loginAtencionTickets`
- **THEN** el control `mensaje` no renderiza ningún widget de reCAPTCHA (ni el script ni el `div`
  correspondiente)
- **AND** el resto del contenido del control (título, `label-error`, `alert-login-error`) se sigue
  mostrando igual que antes

#### Scenario: Intento de login con credenciales inválidas
- **WHEN** el usuario hace click en `INICIAR` (evento `CP1_INICIAR_CLICK`, función `sesion()`) con
  credenciales inválidas
- **THEN** el llamado a `WebapiJKMT.llamada` (`controlador: "account"`, `metodo: "getLoginValido"`)
  se sigue realizando sin el parámetro `recaptcha` (ya no se envía, como sucede hoy) y el mensaje de
  error se muestra igual que antes, sin depender de ningún estado de reCAPTCHA
