**Ticket JKmate:** #74430 -- Ajuste módulo de compras 3

# Proposal

## Why

El formulario `abm/plantillas_notificaciones` (1000010210) no expone cuatro columnas de
`PLANTILLAS_NOTIFICACIONES` que el envío ya usa: `PROC_GET_EVENTO_NOTIF_PEND` lee `COD_CORREO`,
`USA_CORREO_USUARIO`, `ENVIA_CC_REMITENTE` y `ENVIA_CCO_REMITENTE` para decidir remitente, CC y CCO.
Hoy esos valores solo se pueden cargar por SQL. Además, los controles `COPIA`,
`CAMPO_DESTINATARIO` y `CAMPO_DESTINATARIO_COPIA` tienen una `LONGITUD` que no coincide con la
columna (VARCHAR(300)). Por ejemplo, `COPIA` corta la carga en 50 caracteres.

La pestaña "Datos generales" acumula 25 controles sueltos, agregados en distintos momentos, sin
agrupación y en un orden que no sigue ninguna lógica. Además, el control "Codigo"
(`100011641`, STATIC) siempre se ve vacío: no tiene `CAMPO` y su `ID` (`cod_plantilla_notificacion`)
no coincide con el `#COD_PLANTILLA_NOTIFICACION` que llena el evento `FORM_ONLOADRECORD`.

## What Changes

- Nuevo combo **Cuenta remitente** (`COD_CORREO`, SELECT AJAX) sobre `CORREOS_REMITENTES`, que
  lista todas las cuentas sin filtrar por `ACTIVO`. Vacío equivale a la cuenta global
  (`COALESCE(P.COD_CORREO,-1)` en el SP).
- Nuevos checks **Usa correo del usuario** (`USA_CORREO_USUARIO`), **Envía CC al remitente**
  (`ENVIA_CC_REMITENTE`) y **Envía CCO al remitente** (`ENVIA_CCO_REMITENTE`).
- Los cuatro controles van al final de la pestaña "Datos generales" (`CONTROL_FORM_111748073`).
- La `LONGITUD` de los controles `COPIA` (`CONTROL_FORM_100012295`), `CAMPO_DESTINATARIO`
  (`CONTROL_FORM_100012344`) y `CAMPO_DESTINATARIO_COPIA` (`CONTROL_FORM_11239775`) pasa a 300.
- La pestaña "Datos generales" se reorganiza en 4 paneles con título: **Identificación**,
  **Destinatarios y remitente**, **Datos y adjuntos** e **Intervalos de envío**. Los 25 controles
  existentes pasan a su panel, con orden y anchos coherentes.
- El control "Codigo" (`100011641`) se enlaza a `COD_PLANTILLA_NOTIFICACION` (`CAMPO` e `ID`), para
  que muestre el código del registro abierto.

Fuera de alcance: `EVENTOS_NOTIFICACIONES` y `PARAMS_EVENTOS_NOTIF`, que son la cola e historial de
envíos y no configuración de la plantilla. `PARAMS_PLANTILLAS_NOTIF`, `PLANTILLAS_NOTIF_REPORTES` y
`TIPOS_NOTIFICACIONES` ya están completas en el formulario.

## Capabilities

### New Capabilities
- `plantillas_notificaciones/campos-remitente`: carga, desde el ABM, de la cuenta remitente y de los
  flags de remitente/CC/CCO de una plantilla de notificación, longitudes de los campos de
  destinatarios alineadas a la tabla, organización en paneles de la pestaña "Datos generales" y
  código de la plantilla visible.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Formulario**: `JK3-ADA/Forms/1000010210-plantillas_notificaciones/` (`abm/plantillas_notificaciones`).
- **Tools MCP**: `crear_control` (×4 controles + ×4 paneles), `modificar_control` (longitudes,
  `CODIGO`, `ORDEN` y `RESPONSIVE`), `mover_control` (×25) y `compilar_y_previsualizar`.
- **Eventos**: `FORM_ONLOADRECORD` no se modifica; con el nuevo `ID` del control "Codigo" su
  `$("#COD_PLANTILLA_NOTIFICACION")` pasa a encontrar el control.
- **BD**: sin cambios de esquema. Las 27 columnas de `PLANTILLAS_NOTIFICACIONES` ya existen en
  DESARROLLO. Solo se lee `CORREOS_REMITENTES` (dataset del combo).
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json` (sin webservices, browsers ni
  reportes).
- **Consumidores de las columnas**: `PROC_GET_EVENTO_NOTIF_PEND` (servicio `cFirebirdListener`) ya
  las lee. No se modifica ningún SP, webservice, browser ni reporte.
