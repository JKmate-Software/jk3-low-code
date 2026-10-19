# plantillas_notificaciones/campos-remitente Specification

## Purpose

Permitir configurar desde el ABM `abm/plantillas_notificaciones` (1000010210) todas las columnas de
`PLANTILLAS_NOTIFICACIONES` que usa el envío de notificaciones, en especial la cuenta remitente y los
flags de remitente/CC/CCO que lee `PROC_GET_EVENTO_NOTIF_PEND`, con la pestaña "Datos generales"
organizada en paneles y el código de la plantilla visible.

## Requirements

### Requirement: Cuenta remitente de la plantilla
El formulario SHALL ofrecer en la pestaña "Datos generales" (`CONTROL_FORM_111748073`) un combo
SELECT AJAX enlazado a `PLANTILLAS_NOTIFICACIONES.COD_CORREO`, con opciones de
`CORREOS_REMITENTES` (`COD_CORREO` como clave y `DESCRIPCION` como texto), que incluya todas las
cuentas sin filtrar por `ACTIVO`. El combo SHALL ser opcional.

#### Scenario: Asignar una cuenta remitente
- **WHEN** el usuario elige una cuenta del combo `COD_CORREO` y guarda la plantilla
- **THEN** `PLANTILLAS_NOTIFICACIONES.COD_CORREO` queda con el `COD_CORREO` de esa cuenta, y al
  reabrir el registro el combo la muestra seleccionada

#### Scenario: Sin cuenta remitente
- **WHEN** el usuario deja el combo `COD_CORREO` vacío y guarda
- **THEN** `PLANTILLAS_NOTIFICACIONES.COD_CORREO` queda en NULL, y `PROC_GET_EVENTO_NOTIF_PEND`
  devuelve `COD_CORREO = -1` (cuenta global) para esa plantilla

#### Scenario: Cuenta inactiva
- **WHEN** existe en `CORREOS_REMITENTES` una cuenta con `ACTIVO = 0`
- **THEN** esa cuenta aparece igual entre las opciones del combo `COD_CORREO`

### Requirement: Flags de remitente, CC y CCO
El formulario SHALL ofrecer en la pestaña "Datos generales" tres checks enlazados a
`USA_CORREO_USUARIO`, `ENVIA_CC_REMITENTE` y `ENVIA_CCO_REMITENTE` de
`PLANTILLAS_NOTIFICACIONES`, que graben 1 si están tildados y 0 si no.

#### Scenario: Tildar los flags
- **WHEN** el usuario tilda `USA_CORREO_USUARIO`, `ENVIA_CC_REMITENTE` y `ENVIA_CCO_REMITENTE` y guarda
- **THEN** las tres columnas quedan en 1, y al reabrir el registro los tres checks aparecen tildados

#### Scenario: Plantilla existente con flags NULL
- **WHEN** se abre una plantilla con esas columnas en NULL
- **THEN** los tres checks aparecen destildados

### Requirement: Longitud de los campos de destinatarios
Los controles `COPIA` (`CONTROL_FORM_100012295`), `CAMPO_DESTINATARIO` (`CONTROL_FORM_100012344`) y
`CAMPO_DESTINATARIO_COPIA` (`CONTROL_FORM_11239775`) SHALL aceptar hasta 300 caracteres, igual que
sus columnas VARCHAR(300) en `PLANTILLAS_NOTIFICACIONES`.

#### Scenario: Copia oculta de más de 50 caracteres
- **WHEN** el usuario escribe en `COPIA` una lista de direcciones de 120 caracteres y guarda
- **THEN** `PLANTILLAS_NOTIFICACIONES.COPIA` guarda los 120 caracteres completos

#### Scenario: Límite de 300 caracteres
- **WHEN** el usuario intenta escribir más de 300 caracteres en `COPIA`, `CAMPO_DESTINATARIO` o
  `CAMPO_DESTINATARIO_COPIA`
- **THEN** el control no acepta más de 300 caracteres

### Requirement: Organización de Datos generales en paneles
La pestaña "Datos generales" (`CONTROL_FORM_111748073`) SHALL agrupar sus controles en cuatro
paneles con título, en este orden: "Identificación", "Destinatarios y remitente", "Datos y
adjuntos" e "Intervalos de envío". Ningún control de la pestaña SHALL quedar fuera de un panel, y la
reorganización SHALL NOT cambiar qué columna graba cada control.

#### Scenario: Paneles y su contenido
- **WHEN** el usuario abre la pestaña "Datos generales"
- **THEN** ve los cuatro paneles en ese orden: "Identificación" con Codigo, Evento, Nombre, Tipo de
  Notificacion, Activo, Editable y Es carta de reclamo de deuda; "Destinatarios y remitente" con
  Campo destinatario, Campo destinatario (Copia), Copia Oculta, Cuenta remitente y los tres flags de
  remitente; "Datos y adjuntos" con Webservice, Asociar Reporte, CAMPO ADJUNTO, Asociar Integración,
  Genera Archivo Excel y WebService Excel; "Intervalos de envío" con los dos intervalos, sus tipos y
  Cantidad Intervalo

#### Scenario: Grabado sin cambios tras reorganizar
- **WHEN** el usuario abre una plantilla existente y la guarda sin modificar nada
- **THEN** todas las columnas de `PLANTILLAS_NOTIFICACIONES` de ese registro conservan sus valores

### Requirement: Código de la plantilla visible
El control "Codigo" (`100011641`) SHALL mostrar en solo lectura el `COD_PLANTILLA_NOTIFICACION` del
registro abierto.

#### Scenario: Abrir una plantilla existente
- **WHEN** el usuario abre la plantilla con `COD_PLANTILLA_NOTIFICACION = 23`
- **THEN** el control "Codigo" muestra 23 y no se puede editar

#### Scenario: Alta de una plantilla nueva
- **WHEN** el usuario inicia el alta de una plantilla
- **THEN** el control "Codigo" aparece vacío
