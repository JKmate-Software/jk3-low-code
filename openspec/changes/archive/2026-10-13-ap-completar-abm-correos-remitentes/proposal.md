**Ticket JKmate:** #74430 -- Ajuste módulo de compras 3

# Proposal

## Why

El formulario `abm/correos_remitentes` (`111741708`, plantilla ABM `COD_PLANTILLA_JK3 = 1`) ya está
dado de alta sobre la tabla `CORREOS_REMITENTES`, pero no tiene ningún control: hoy no permite ver
ni editar las cuentas de correo remitentes (servidor SMTP, credenciales, opciones de seguridad) que
usan `USUARIOS.COD_CORREO` y `PLANTILLAS_NOTIFICACIONES.COD_CORREO` para el envío de mails. Cualquier
alta o ajuste de una cuenta se tiene que hacer por SQL directo.

## What Changes

- Se agrega un control por cada campo editable de `CORREOS_REMITENTES`, enlazado por la propiedad
  `CAMPO`, agrupados en tres `PANEL`: datos generales, servidor SMTP y autenticación, más la
  observación.
- Las contraseñas (`SMTP_USUARIO_PASSWORD`, `SMTP_PASSWORD_AUTENT`) se capturan con `INPUT PASSWORD`
  (texto enmascarado).
- Los indicadores `SMALLINT` 0/1 (`ACTIVO`, `SMTP_REQUIERE_AUTENT`, `REQUIERE_SSL`, `REQUIERE_TSL`,
  `ENVIO_SMTP_HABILITADO`, `MOSTRAR_MSJ_ERROR_EMAIL`) se capturan con `INPUT CHECK`.
- `DESCRIPCION` queda requerida (es `NOT NULL` en la tabla).
- `COD_CORREO` no se captura: lo genera el trigger `CRE_CORREOS_REMITENTES` (`GEN_CORREOS_REMITENTES`)
  y la clave del registro la maneja la plantilla ABM.
- Se suma el formulario al manifiesto de smoke `playwright/formularios.json` (hoy no figura: el
  manifiesto es del 2026-09-20).

## Capabilities

### New Capabilities
- `correos_remitentes/configuracion-correos-remitentes`: alta, consulta y modificación de cuentas de
  correo remitentes (datos SMTP, autenticación y opciones de envío) desde el formulario.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/111741708-correos_remitentes/` (`abm/correos_remitentes`).
  Hoy sin controles, sin eventos y sin dependencias.
- **Tools MCP**: `crear_control` (3 `PANEL` + 17 controles de campo) y `compilar_y_previsualizar`.
  Sin eventos nuevos.
- **Base de datos**: sin cambios de esquema. Se escribe sobre `CORREOS_REMITENTES` mediante el ABM
  estándar de la plantilla. No se modifica ningún SP, webservice, browser ni reporte, así que no
  corresponde análisis de `JKMT_DONDE_SE_USA`. Lectores existentes de la tabla, sin cambios:
  `PROC_GET_CORREO_REMITENTE`, y las referencias `USUARIOS.COD_CORREO` y
  `PLANTILLAS_NOTIFICACIONES.COD_CORREO`.
- **Dependencias** (`dependencias/dependencias.json`): ninguna nueva.
- **Testing**: `playwright/formularios.json` se regenera para incluir `correos_remitentes`.
- **Seguridad**: las contraseñas SMTP siguen guardadas en texto plano en la tabla (situación previa,
  fuera de alcance). El formulario las enmascara en pantalla pero no las cifra.
