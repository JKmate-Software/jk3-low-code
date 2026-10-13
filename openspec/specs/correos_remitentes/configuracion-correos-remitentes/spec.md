# correos_remitentes/configuracion-correos-remitentes Specification

## Purpose

Permite administrar desde el formulario `abm/correos_remitentes` las cuentas de correo remitentes
(`CORREOS_REMITENTES`) que el sistema usa para enviar mails, sin recurrir a SQL directo.

## Requirements

### Requirement: Captura de todos los campos de CORREOS_REMITENTES
El formulario `abm/correos_remitentes` SHALL exponer un control enlazado por `CAMPO` a cada columna
de `CORREOS_REMITENTES` salvo la clave `COD_CORREO`: `DESCRIPCION`, `ACTIVO`, `EMAIL_ORIGEN`,
`ENVIO_SMTP_HABILITADO`, `MOSTRAR_MSJ_ERROR_EMAIL`, `FILAS_PAGINACION`, `SMTP_HOST`, `SMTP_PORT`,
`SMTP_USUARIO`, `SMTP_USUARIO_PASSWORD`, `SMTP_ENCRIP_SSL_TSL`, `REQUIERE_SSL`, `REQUIERE_TSL`,
`SMTP_REQUIERE_AUTENT`, `SMTP_USUARIO_AUTENT`, `SMTP_PASSWORD_AUTENT` y `OBSERVACION`.

#### Scenario: Consulta de un remitente existente
- **WHEN** el usuario abre en el formulario el registro `COD_CORREO = 2` de `CORREOS_REMITENTES`
- **THEN** cada control muestra el valor de su columna (p. ej. `SMTP_HOST` = `mail.jkmatesoftware.com.ar`, `SMTP_PORT` = `587`, `FILAS_PAGINACION` = `1000`) y los checks `ACTIVO`, `SMTP_REQUIERE_AUTENT`, `REQUIERE_TSL` y `ENVIO_SMTP_HABILITADO` aparecen tildados

#### Scenario: Modificación de un remitente
- **WHEN** el usuario cambia `SMTP_PORT` de un registro existente y graba
- **THEN** `CORREOS_REMITENTES` refleja el nuevo valor en ese mismo `COD_CORREO`, sin crear un registro nuevo

### Requirement: Alta con código generado
El alta de un remitente SHALL generar `COD_CORREO` con el trigger `CRE_CORREOS_REMITENTES`
(`GEN_CORREOS_REMITENTES`); el usuario no lo ingresa.

#### Scenario: Alta de un remitente nuevo
- **WHEN** el usuario completa `DESCRIPCION` y los datos SMTP de un remitente nuevo y graba
- **THEN** se inserta una fila en `CORREOS_REMITENTES` con un `COD_CORREO` nuevo tomado de `GEN_CORREOS_REMITENTES`

### Requirement: Descripción obligatoria
El control de `DESCRIPCION` SHALL ser requerido, consistente con su `NOT NULL` en la tabla.

#### Scenario: Grabar sin descripción
- **WHEN** el usuario intenta grabar un remitente con `DESCRIPCION` vacía
- **THEN** el formulario marca el campo como requerido y no graba

### Requirement: Contraseñas enmascaradas
Los controles de `SMTP_USUARIO_PASSWORD` y `SMTP_PASSWORD_AUTENT` SHALL mostrar su contenido
enmascarado (`INPUT PASSWORD`), nunca como texto legible.

#### Scenario: Visualización de contraseñas
- **WHEN** el usuario abre un remitente con contraseñas cargadas
- **THEN** los controles de `SMTP_USUARIO_PASSWORD` y `SMTP_PASSWORD_AUTENT` se renderizan como `<input type="password">`

### Requirement: Indicadores como casillas de verificación
Las columnas 0/1 `ACTIVO`, `ENVIO_SMTP_HABILITADO`, `MOSTRAR_MSJ_ERROR_EMAIL`, `REQUIERE_SSL`,
`REQUIERE_TSL` y `SMTP_REQUIERE_AUTENT` SHALL editarse con casillas de verificación que graban `1`
tildada y `0` destildada.

#### Scenario: Deshabilitar el envío SMTP
- **WHEN** el usuario destilda `ENVIO_SMTP_HABILITADO` de un remitente y graba
- **THEN** `CORREOS_REMITENTES.ENVIO_SMTP_HABILITADO` queda en `0` para ese `COD_CORREO`
