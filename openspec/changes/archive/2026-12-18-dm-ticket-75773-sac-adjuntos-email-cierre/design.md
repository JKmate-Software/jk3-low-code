## Context

Ver proposal.md - Why. Estado actual (DESARROLLO, eventos vigentes 359641/359653/359662 y
`FORM_SCRIPTS`):

- `obtenerimagen` / `obtenerimagenAct` leen el archivo en base64 y lo mandan con `$.ajax` a
  `WebapiJKMT.webservice + '/archivos/recibirarchivobase64'` (`FOLDER: 'jkmtweb3'`). Solo hay
  `success`: si la Web API falla o devuelve `codError` distinto de `"0"`, no pasa nada visible. `ext`
  es una global implícita y, sin archivo elegido, `fileToLoad` queda indefinido.
- `CONTROL_FORM_10008120_CLICK`, después de `GuardarTicketSac`, encola cierre e inicio y **después**
  recorre `GRIDADJACT` llamando a `Insertar_Archivo_SAC_Recl` una vez por fila, en paralelo y con
  `alert(error)`.
- `PROC_PROGRAMAR_NOTIF_CIERRE_REC` encola un evento por mensaje (deduplica por
  `P_COD_MENSAJE_CLIENTE`). `PROC_GET_DATOS_NOTIF_CIERRE_REC` no devuelve adjunto y la plantilla
  `CIERREGESTIONSAC` tiene `CAMPO_ADJUNTO` nulo.
- El servicio de notificaciones (fuera de este repo) adjunta **un archivo por email**, leyendo la
  **ruta local del servidor** del campo del dataset que indica `CAMPO_ADJUNTO` (dato del
  desarrollador; `ENVIOCORREOADJUNTO` usa `RUTA`).
- En `medellin-test` (copia de producción del 16/12) las filas de Autogestión guardan
  `RUTA = RUTA_REAL = 'Files/attachments/jkmtweb3/<hash>.<ext>'`. No hay filas del SAC, así que no se
  sabe qué devuelve `resultado.RUTA` en el servidor del cliente.

## Goals / Non-Goals

**Goals:**
- Que ningún adjunto del SAC se pierda sin aviso, y saber por qué hoy no queda ninguno en producción.
- Que el email de cierre lleve los archivos de la respuesta, uno por email.

**Non-Goals:**
- Cambiar el servicio de notificaciones, la Web API o la grabación de Autogestión.
- Pasar la grabación de adjuntos a una sola llamada con `BLOB` (ver Decisión 4).
- Mandar por email las respuestas intermedias.

## Decisions

1. **Diagnóstico antes de reescribir.** La subida nunca se vio funcionar en el cliente. La primera
   tarea es subir un archivo desde el SAC en el servidor del cliente y registrar la respuesta de
   `recibirarchivobase64` (código, `URL`, `RUTA`). Si la falla es del lado del servidor (Web API,
   permisos de carpeta, tamaño), el change se pausa: no se arregla desde el JS.
2. **`WebapiJKMT.llamada` en lugar de `$.ajax`**, con el mismo patrón que ya usa otro formulario
   (`BTNSUBIRARCHIVO_CLICK`, evento 359458): `destino: 'webservice'`, `controlador: 'archivos'`,
   `metodo: 'recibirarchivobase64'`, `tipo: 'POST'`, `mime: 'application/x-www-form-urlencoded;
   charset=ISO-8859-1'`, asíncrono, con `completado` y `error`. Regla del repo (inyecta el token y el
   manejo global de errores). Se valida que la respuesta traiga `URL`; si no, `BSAlert`.
3. **Bandera de subida en curso** (`subiendoAdjuntoSac`, contador) con `$("#spinner").show()/hide()`.
   `btnGrabarIni` y `btnActualizarAct` la consultan al inicio y cortan con `BSAlert`. Alternativa
   descartada: deshabilitar los botones, porque varias rutas de código los re-habilitan.
4. **Adjuntos antes de notificar, sin BLOB.** Se mantiene una llamada a `Insertar_Archivo_SAC_Recl`
   por archivo (son pocos por respuesta y el SP ya existe), pero encadenadas: cuando termina la
   última (bien o mal) se encolan cierre e inicio. Alternativa descartada: un SP nuevo con `BLOB`,
   que agrega un objeto de BD y un webservice más para 1 a 3 archivos. Queda como desvío consciente
   de la convención "no llamar el mismo webservice en loop".
5. **Un evento por adjunto, resuelto en el SP.** `PROC_PROGRAMAR_NOTIF_CIERRE_REC` conserva su firma
   (lo llaman Actualizar y Finalizar trámite) y busca los adjuntos del mensaje en
   `ARCHIVOS_ADJUNTOS_SAC` con `RUTA_REAL` cargada. Inserta un evento por adjunto (o uno con
   `P_COD_ARCHIVO = 0`). La deduplicación sigue siendo por mensaje: si ya hay algún evento de cierre
   para ese mensaje, no encola nada. Alternativa descartada: que el JS encole por archivo, que
   duplica la lógica de "cierra / no cierra" y depende del orden de las llamadas.
   **Revisado el 2026-12-18:** los eventos con adjunto van a la plantilla `CIERREGESTIONSACADJ` y el
   cierre sin adjunto a `CIERREGESTIONSAC` (Decisión 8). Si la plantilla con adjunto falta o está
   inactiva, el SP encola un solo evento sin adjunto. La deduplicación mira las dos plantillas.
6. **`PROC_GET_DATOS_NOTIF_CIERRE_REC` con `P_COD_ARCHIVO`.** El SP agrega el parámetro de entrada y
   devuelve `RUTA_ADJUNTO` solo si el adjunto pertenece al mensaje (si no, nulo). Suma
   `NOMBRE_ARCHIVO` (parte final de la ruta), que también trae el dataset de `ENVIOCORREOADJUNTO`.
   Como en Firebird un parámetro de entrada nuevo es obligatorio en la llamada, el `SSQL` del
   webservice pasa a `PROC_GET_DATOS_NOTIF_CIERRE_REC(@P_COD_MENSAJE_CLIENTE, @P_COD_ARCHIVO)` y la
   plantilla suma el parámetro `ORDEN = 2`.
7. **Scripts de plantilla acotados.** Solo `UPDATE` de `CAMPO_ADJUNTO` y `UPDATE OR INSERT` del
   parámetro `ORDEN = 2`, ubicando la plantilla por `EVENTO`. En Campos de Paz la plantilla está
   personalizada (asunto "Autogestión Campos de Paz-Respuesta a tu PQRS-F N° [COD_RECLAMO]", otro
   cuerpo, intervalos 5/30): reescribirla entera, como el script del 29/10, pisaría eso. Alternativa
   descartada: reusar el script completo.
8. **Dos plantillas: con y sin adjunto** (2026-12-18). Al pasar a Medellín, con
   `CAMPO_ADJUNTO = 'RUTA_ADJUNTO'` en `CIERREGESTIONSAC`, el servicio de notificaciones falló en los
   cierres sin archivo con "No se puede dejar vacío el nombre de la ruta de acceso": adjunta siempre
   que la plantilla tiene `CAMPO_ADJUNTO`. `CIERREGESTIONSAC` vuelve a `CAMPO_ADJUNTO` nulo y se crea
   `CIERREGESTIONSACADJ` copiando la existente en cada base (conserva la personalización de Campos de
   Paz), con `CAMPO_ADJUNTO = 'RUTA_ADJUNTO'`. El mismo patrón que `ENVIOCORREOADJUNTO`. El código de
   la plantilla nueva sale de `MAX + 1`: `GEN_PLANTILLAS_NOTIFICACIONES` está atrasado en DESARROLLO
   (27 contra 31) y en Campos de Paz (3 contra 17). Alternativa descartada: que el servicio ignore la
   ruta vacía (no está en este repo y habría que desplegarlo en cada cliente).
9. **`PROC_INSERT_MENSAJE_RECLAMO` devuelve el mensaje recién grabado** (2026-12-18). Su `FOR` final
   usaba la salida `COD_MENSAJE_CLIENTE` como variable de recorrido, así que `GuardarTicketSac`
   devolvía otro mensaje de la gestión (el último recorrido, sin orden). El SAC usa ese código para
   grabar los adjuntos y encolar las notificaciones: los adjuntos podían quedar en otro mensaje y el
   email de cierre no encontrarlos. Se usa una variable local; misma firma, único consumidor `abm/sac`
   (Grabar inicio, Actualizar y Finalizar trámite: riesgo MEDIO).

## Risks / Trade-offs

- [El servicio falla con `RUTA_ADJUNTO` vacío en una plantilla con `CAMPO_ADJUNTO`] → confirmado en
  Medellín el 2026-12-18; resuelto con dos plantillas (Decisión 8).
- [`RUTA_REAL` puede ser relativa o de otro servidor, y el servicio no la encuentra] → el diagnóstico
  (Decisión 1) registra qué devuelve `resultado.RUTA`; antes de tocar SQL se confirma con el
  desarrollador que esa ruta es legible por el servicio en el cliente. Si no lo es, pausa.
- [Eventos ya encolados sin `P_COD_ARCHIVO`] → todos están enviados (`FECHA_HORA_NOTIFICACION`
  cargada en `medellin-test`); igual el SP trata el parámetro faltante como 0.
- [Varios emails por cierre] → es lo pedido (un archivo por email); el cliente recibe N emails con la
  misma respuesta.
- [Webservice tomado] → modificar el webservice exige tomarlo; si lo tiene otro, la tarea se bloquea.

## Migration Plan

1. DESARROLLO: scripts de `db-scripts/sac/pendientes/` (rollback antes), webservice, formulario.
2. Cliente: subir el formulario `abm/sac` y el webservice. Orden en la base del cliente: SP de datos
   (versión de Campos de Paz con `EMAILCOPIA`, `docs/explorations/75773-medellin-proc-get-datos-notif-cierre-rec-adjunto.sql`)
   y webservice seguidos; `PROC_INSERT_MENSAJE_RECLAMO`; script de las dos plantillas; por último
   `PROC_PROGRAMAR_NOTIF_CIERRE_REC` (si va antes que las plantillas, un cierre sin archivo podría
   caer en una plantilla con adjunto).
3. Rollback: scripts de `rollback/` (SPs y plantilla) y volver a la versión anterior del formulario.
