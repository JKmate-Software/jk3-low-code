**Ticket JKmate:** #75773 -- AUTOGESTION y SAC no permiten ver los archivos adjuntos

## Why

El ticket 75773 pide que el cliente reciba los archivos que el SAC le adjunta al responder. El cliente
no tiene pantalla en Autogestión para ver respuestas: la respuesta le llega solo por email, con la
notificación de cierre (`CIERREGESTIONSAC`). Hoy ese email no lleva adjuntos, se encola antes de
grabarlos, y la subida de archivos del SAC nunca se vio funcionar en el cliente: en la copia de
producción de Campos de Paz del 16/12 (`medellin-test`) no hay ninguna fila de
`ARCHIVOS_ADJUNTOS_SAC` subida desde el SAC, y un cierre de prueba con "se adjunta archivo de
prueba" quedó sin adjunto. La subida usa `$.ajax` directo y, si falla, el archivo desaparece sin
aviso.

## What Changes

- **Subida de adjuntos del SAC** (solapas Nuevo ingreso y Actualizar Gestión de `abm/sac`):
  diagnóstico en el servidor del cliente y reescritura de `obtenerimagen`/`obtenerimagenAct` con
  `WebapiJKMT.llamada` (en lugar de `$.ajax`), aviso con `BSAlert` si la subida falla o no devuelve
  la ruta, y sin grabar la gestión mientras hay una subida en curso.
- **Grabación de adjuntos antes de notificar**: en `CONTROL_FORM_10008120_CLICK`, las notificaciones
  de inicio y cierre se encolan después de que terminan de grabarse los adjuntos de la grilla
  `GRIDADJACT` (hoy se encolan antes). Un error al grabar un adjunto se avisa con `BSAlert`.
- **Email de cierre con adjuntos**: `PROC_PROGRAMAR_NOTIF_CIERRE_REC` encola un evento de la
  plantilla nueva `CIERREGESTIONSACADJ` por cada adjunto del mensaje que cierra la gestión, o un solo
  evento de `CIERREGESTIONSAC` si no tiene adjuntos. Cada email lleva la respuesta y un archivo. El
  servicio de notificaciones manda un solo archivo por email, tomado de la ruta local del servidor en
  `CAMPO_ADJUNTO`, y falla si esa ruta llega vacía: por eso son dos plantillas.
- `PROC_GET_DATOS_NOTIF_CIERRE_REC` recibe el adjunto del evento (`P_COD_ARCHIVO`) y devuelve su ruta
  (`RUTA_ADJUNTO`) y nombre (`NOMBRE_ARCHIVO`). `CIERREGESTIONSACADJ` es una copia de
  `CIERREGESTIONSAC` en cada base con `CAMPO_ADJUNTO = 'RUTA_ADJUNTO'`; las dos tienen un segundo
  parámetro `P_COD_ARCHIVO`.
- **Código de mensaje correcto**: `PROC_INSERT_MENSAJE_RECLAMO` (webservice `GuardarTicketSac`)
  devuelve el `COD_MENSAJE_CLIENTE` del mensaje recién grabado; hoy puede devolver otro mensaje de la
  gestión, y los adjuntos y los emails quedan colgados de ese.
- Las respuestas intermedias (resultados que no cierran) siguen sin enviar el texto ni los adjuntos:
  decisión del desarrollador.

## Capabilities

### New Capabilities
- `sac/subida-adjuntos-gestion`: subida de archivos adjuntos en las solapas Nuevo ingreso y
  Actualizar Gestión del SAC, con aviso de error y grabación de los adjuntos antes de notificar.

### Modified Capabilities
- `sac/notificacion-email-cierre-gestion`: el encolado pasa a un evento por adjunto, después de grabar
  los adjuntos, y el email de cierre lleva el archivo adjunto.

## Impact

- **Formulario**: `JK3-ADA/Forms/100384960-sac/` (`abm/sac`, "Sistema Atención al Cliente (SAC)").
  Hoy no está montado: hay que tomarlo (`jkmate-form-checkout`).
  - `eventos/100384960-FORM_SCRIPTS.js`: `obtenerimagen`, `obtenerimagenAct`, `guardarrutaIni`,
    `guardarrutaAct` (edición directa del `.js` existente).
  - Evento `CONTROL_FORM_10008120_CLICK` (botón `btnActualizarAct`): orden adjuntos → notificaciones
    (edición directa del `.js` existente).
  - Evento de `btnGrabarIni` (`BTNGRABARINI_CLICK`): mismo bloqueo mientras sube un archivo.
- **Tools MCP**: sin controles nuevos salvo que el formulario no tenga la pantalla de cargando
  (control tipo 38, ID `spinner`): en ese caso `crear_control`. Después, `compilar_y_previsualizar`.
- **Base de datos** (scripts en `db-scripts/sac/`):
  - `ALTER` de `PROC_GET_DATOS_NOTIF_CIERRE_REC` (agrega entrada `P_COD_ARCHIVO` y salidas
    `RUTA_ADJUNTO`, `NOMBRE_ARCHIVO`).
  - `ALTER` de `PROC_PROGRAMAR_NOTIF_CIERRE_REC` (misma firma; un evento por adjunto, eligiendo entre
    las dos plantillas).
  - `ALTER` de `PROC_INSERT_MENSAJE_RECLAMO` (misma firma; devuelve el mensaje insertado).
  - Plantillas: `CIERREGESTIONSAC` sin `CAMPO_ADJUNTO` y alta de `CIERREGESTIONSACADJ` (copia, con
    adjunto), las dos con el parámetro `P_COD_ARCHIVO`. Configuración por base: hay que correrlo
    también en el cliente.
  - En Campos de Paz, `PROC_GET_DATOS_NOTIF_CIERRE_REC` tiene además la salida `EMAILCOPIA`
    (copia a control interno): se despliega con su propia versión.
  - Sin cambios de esquema (tablas).
- **Webservice**: `PROC_GET_DATOS_NOTIF_CIERRE_REC` suma el parámetro `P_COD_ARCHIVO` y se actualiza
  su `SSQL`. Hay que tomarlo antes (`jkmate-dep-checkout`).
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `PROC_PROGRAMAR_NOTIF_CIERRE_REC` (riesgo MEDIO: misma firma, cambia la lógica):
    `abm/sac` `CONTROL_FORM_10008120_CLICK` (`btnActualizarAct`) y `CONTROL_FORM_10039735_CLICK`
    (Finalizar trámite). Finalizar trámite no tiene adjuntos: sigue encolando un solo evento.
  - `PROC_GET_DATOS_NOTIF_CIERRE_REC` (riesgo ALTO: parámetro de entrada nuevo): sin consumidores de
    formularios; lo usa solo la plantilla `CIERREGESTIONSAC` a través de su webservice, que se
    actualiza en este change. Los eventos ya encolados sin `P_COD_ARCHIVO` se envían sin adjunto.
  - `PROC_INSERT_MENSAJE_RECLAMO` (riesgo MEDIO: misma firma, cambia el valor devuelto en
    `COD_MENSAJE_CLIENTE`): webservice `GuardarTicketSac`, usado solo por `abm/sac`
    (`BTNGRABARINI_CLICK`, `CONTROL_FORM_10008120_CLICK` y `CONTROL_FORM_10039735_CLICK`).
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Fuera de alcance**: pantalla de respuestas en Autogestión; email de las respuestas intermedias;
  `abm/admin_sac`; cambios al servicio de notificaciones.
