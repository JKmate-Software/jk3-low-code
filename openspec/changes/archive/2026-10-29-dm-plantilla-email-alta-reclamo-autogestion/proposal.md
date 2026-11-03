## Why

Cuando un cliente registra una solicitud desde autogestión (`abm/ingreso_reclamo`), hoy solo ve un
`BSAlert` en pantalla; no recibe ninguna confirmación por email. Se necesita una plantilla de
notificación de tipo email, configurable por base, que el servicio de notificaciones pueda usar para
avisarle al cliente que su solicitud quedó registrada y que se va a analizar a la brevedad, y que esa
notificación se encole automáticamente al dar de alta la solicitud.

## What Changes

- Nuevo stored procedure `PROC_GET_DATOS_NOTIF_RECLAMO(P_COD_RECLAMO)` que, a partir del reclamo,
  devuelve el dataset de reemplazo de marcadores de la plantilla: nombre y email del cliente,
  categoría principal (la hoja que eligió el cliente, tomada del **primer** mensaje del reclamo),
  su categoría padre directa, un `TIPO_SOLICITUD` ya armado y la fecha en formato `dd/mm/aaaa`.
- Nuevo webservice `PROC_GET_DATOS_NOTIF_RECLAMO` que expone ese procedure (es el
  `COD_METODO_WEBSERVICE` que usa la plantilla).
- Nuevo script de configuración por base que da de alta (o actualiza) la plantilla con
  `EVENTO = 'ALTARECLAMOAUTG'` en `PLANTILLAS_NOTIFICACIONES` (tipo `EMAIL`, sin reporte, sin
  precompilador) y su parámetro `P_COD_RECLAMO` en `PARAMS_PLANTILLAS_NOTIF`. Es idempotente por
  `EVENTO`, no usa códigos fijos y no inserta nada si el webservice no existe en la base.
- No se usa `PROC_CREAR_PLANTILLA_NOTIF` (hardcodea el webservice `11174859`, genera un `EVENTO`
  aleatorio y un único parámetro `COD_SEMI_CONTRATO_NOTIF`).
- Nuevo stored procedure `PROC_PROGRAMAR_NOTIF_RECLAMO(P_COD_RECLAMO, P_COD_CLIENTE)` con contrato
  `RESULTADO`/`MENSAJE_ERROR`, que encola la notificación: una fila en `EVENTOS_NOTIFICACIONES`
  (plantilla resuelta por `EVENTO = 'ALTARECLAMOAUTG'`, sin códigos fijos) y una en
  `PARAMS_EVENTOS_NOTIF` (`ORDEN = 1`, `NOMBRE = 'P_COD_RECLAMO'`). No encola si la plantilla no
  existe o está inactiva, si el reclamo no existe o no es de ese cliente, si el cliente no tiene email
  o si el reclamo ya tiene un evento encolado.
- Nuevo webservice `PROC_PROGRAMAR_NOTIF_RECLAMO`, linkeado al formulario `abm/ingreso_reclamo`.
- `PROC_INSERT_RECLAMO_ARCHIVO` (existente) agrega la columna de salida `COD_RECLAMO`, tomada de
  `COD_RECLAMO_RES` de `PROC_INSERT_MENSAJE_RECLAMO`, que hoy descarta. Misma entrada y mismas
  salidas previas.
- En `CONTROL_FORM_100201508_CLICK` de `abm/ingreso_reclamo` (alta de solicitud con texto libre y
  adjunto), después del OK de `PROC_INSERT_RECLAMO_ARCHIVO`, se llama al webservice nuevo con el
  `COD_RECLAMO` devuelto, sin bloquear al usuario: si el encolado falla, el reclamo queda grabado y el
  mensaje de éxito es el mismo.

Fuera de alcance:
- Filtrar qué categorías notifican (flag `CAT_MENSAJE.ENVIA_MAIL_INICIO_SAC`).
- Notificar desde `informacionUtil()` (respuesta "resultó útil / no resultó útil"): no es un inicio
  de solicitud.
- Notificar desde `guardarFormulario()` (alta por el asistente con ítems de formulario,
  `guardarResultadoReclamo`).
- La validación de identidad del cliente en el backend (hoy `COD_CLIENTE` llega desde el JS); se está
  resolviendo estructuralmente aparte.
- El resto del JS de `abm/ingreso_reclamo`, incluido el bug de `nom_cat_seleccionada` redeclarado
  con `var` dentro de `mostrarOpcionesCatMensaje`, que deja `DESCRIPCION` como `"Formulario de "`.

## Capabilities

### New Capabilities
- `ingreso_reclamo/notificacion-email-alta-solicitud`: plantilla de notificación email de alta de
  solicitud de autogestión, su dataset de datos del reclamo/cliente, su configuración portable por
  base y el encolado de la notificación al dar de alta la solicitud.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado**: `abm/ingreso_reclamo` (`COD_PROCESO_SISTEMA 1002011566`), solo el
  evento existente `eventos/1002011566-100201508-CONTROL_FORM_100201508_CLICK.js` (se edita el
  `.js`). `guardarFormulario()` de `eventos/1002011566-FORM_SCRIPTS.js` queda como estaba antes del
  change. Ningún control nuevo.
- **Tools MCP para el cambio estructural**: `crear_webservice_desde_procedure` para los webservices
  `PROC_GET_DATOS_NOTIF_RECLAMO` y `PROC_PROGRAMAR_NOTIF_RECLAMO` (una vez aplicado cada SP),
  `linkear_webservice_formulario` para el segundo y `compilar_y_previsualizar` después del JS. El
  webservice `PROC_INSERT_RECLAMO_ARCHIVO` (`SELECT * FROM ...`) no cambia: la columna nueva sale sola.
- **Cambios de BD**:
  - DDL: `CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_RECLAMO` y
    `CREATE OR ALTER PROCEDURE PROC_PROGRAMAR_NOTIF_RECLAMO` (objetos nuevos), y
    `CREATE OR ALTER PROCEDURE PROC_INSERT_RECLAMO_ARCHIVO` (existente, agrega una salida; respaldo
    en `db-scripts/ingreso_reclamo/rollback/`).
  - Datos: alta/actualización de una fila en `PLANTILLAS_NOTIFICACIONES` y una en
    `PARAMS_PLANTILLAS_NOTIF`, vía script por base. En ejecución, el SP de encolado inserta en
    `EVENTOS_NOTIFICACIONES` y `PARAMS_EVENTOS_NOTIF`.
  - Sin cambios de esquema (no se crean ni alteran tablas). Los scripts van en
    `db-scripts/ingreso_reclamo/pendientes/` y se ejecutan solo con confirmación explícita del
    desarrollador.
  - Objeto existente modificado: `PROC_INSERT_RECLAMO_ARCHIVO`. `JKMT_DONDE_SE_USA` (como SP y como
    webservice) lista un solo consumidor, `abm/ingreso_reclamo` → `CONTROL_FORM_100201508_CLICK`.
    Riesgo BAJO: agregar un campo de resultado.
- **Dependencias nuevas a declarar en `dependencias.json`**: `PROC_PROGRAMAR_NOTIF_RECLAMO` (lo
  llama el formulario). `PROC_GET_DATOS_NOTIF_RECLAMO` no se declara: lo consume el servicio de
  notificaciones vía `PLANTILLAS_NOTIFICACIONES.COD_METODO_WEBSERVICE`, no un formulario.
  `PROC_INSERT_RECLAMO_ARCHIVO` ya lo usa el formulario pero no figura en `dependencias.json`
  (faltante previa); se linkea solo con confirmación del desarrollador.
- **Orden de despliegue por base**: SP de datos → su webservice → script de plantilla → SP de
  encolado → su webservice → `PROC_INSERT_RECLAMO_ARCHIVO` modificado → JS del formulario. Si el script de plantilla corre sin el webservice,
  no inserta nada (se detecta con el `SELECT` de verificación); si el JS llega sin la plantilla, el
  SP de encolado devuelve `RESULTADO = 0` y el alta no se ve afectada.
