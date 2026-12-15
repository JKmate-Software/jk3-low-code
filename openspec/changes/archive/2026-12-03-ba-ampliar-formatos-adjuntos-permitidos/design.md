## Context

Ver `proposal.md` - Why. Son cuatro formularios con mecanismos de adjunto independientes
(hardcodeados por copy-paste entre sí en tres de los cuatro casos), sin ninguna capa compartida de
validación de extensión. `misTareas`, `detalleTicket` y `detalleTicketInterno` ya tienen
`extensionesPermitidas` + `obtenerMimeTypePorExtension`, pero con sets distintos entre sí y, en
`misTareas`, tres listas internas de "es imagen" que tampoco coinciden entre sí
(`adjuntoEsImagen` del kanban vs. las dos `esImagen` del carrusel). `emisionReclamo` no tiene
ninguna validación de extensión hoy.

## Goals / Non-Goals

**Goals:**
- Mismo set de extensiones aceptadas en los cuatro formularios.
- Mime type correcto para los formatos nuevos en los cuatro formularios.
- En `misTareas`, que las tres listas de "es imagen" dejen de estar desalineadas entre sí.

**Non-Goals:**
- No se introduce una función/módulo compartido entre formularios (cada `eventos/*-FORM_SCRIPTS.js`
  es independiente por diseño del IDE JK3 — no hay mecanismo de import entre formularios). Cada
  formulario mantiene su propia copia de `extensionesPermitidas` y `obtenerMimeTypePorExtension`,
  solo se alinean sus valores.
- No se agrega `svg` al set de imagen aceptado — hoy aparece en las listas de previsualización de
  `detalleTicket`/`detalleTicketInterno` pero no fue pedido en la tarea ni está en el set de carga
  unificado; se deja exactamente como está (sin cambios) para no ampliar el alcance más allá de lo
  pedido.
- No se agrega un bloque de ícono dedicado nuevo por cada formato de oficina si el fallback
  genérico ya existente alcanza (ver Decisión 3).

## Decisions

### 1. `emisionReclamo` pasa de "sin validación" a validar con el set unificado

Se confirmó en el código (`agregarArchivoDesdeAdjunto`, sin chequeo de extensión; `form.html`, sin
`accept` en `CONTROL_FORM_1704259`) que este formulario hoy acepta cualquier archivo, incluidos
videos. Esto no es un caso de "unificar criterio existente" como asumía la tarea original, sino de
introducir una restricción nueva. Consultado el desarrollador (BAUTISTAR) sobre si corresponde
igual agregarla: **sí** — se agrega la misma validación y el mismo set que los otros tres
formularios, incluyendo la exclusión explícita de video. Alternativa descartada: dejar
`emisionReclamo` fuera del change y sin validación — se descartó porque dejaría ese formulario como
el único punto sin ningún control de formato, contradiciendo el objetivo de unificación.

### 2. Set unificado de extensiones de carga

`jpg`, `jpeg`, `png`, `pdf`, `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`, `pptx`, `ppt`, `gif`,
`bmp`, `webp`. Surge de la unión de lo ya soportado en al menos un formulario (`detalleTicket`/
`detalleTicketInterno` ya tenían `docx`/`doc`; `misTareas` ya tenía `txt`) más los formatos de
oficina y de imagen pedidos explícitamente en la tarea. Se excluye video por pedido explícito, y
se deja `svg` fuera por no haber sido pedido (ver Non-Goals).

### 3. Ícono/preview para los formatos de oficina nuevos: reusar el fallback genérico donde exista

`misTareas` y `detalleTicket`/`detalleTicketInterno` ya tienen un bloque `else` genérico en su
lógica de carrusel que resuelve cualquier extensión no contemplada (ícono genérico + nombre +
"Descargar", sin intento de `<img>`) — confirmado en `misTareas` (línea ~2750). Se reusa ese
fallback para `xlsx`/`xls`/`csv`/`pptx`/`ppt` en los tres formularios en vez de escribir un bloque
`esXlsx`/`esCsv`/etc. dedicado por formato, salvo que al implementar se detecte que el fallback no
cubre bien algún caso (por ejemplo, un ícono demasiado genérico) — en ese caso, agregar un bloque
dedicado queda a criterio del desarrollador, ya que no cambia el comportamiento observable descrito
en los specs (que solo exigen "ícono acorde" + "Descargar", no un ícono específico por formato).
`emisionReclamo` no tiene carrusel ni distinción visual por tipo de archivo (su UI es una grilla
simple con "Ver"/"Descargar" vía `data:` URL) — ahí no aplica ningún trabajo de ícono, solo el mime
type correcto en `obtenerMimeTypePorExtension`.

### 4. Unificación de las tres listas "es imagen" de `misTareas`

El thumbnail de kanban (`adjuntoEsImagen`) reconoce menos extensiones que el carrusel (`esImagen`
x2). Se unifican las tres al mismo set de imagen (`jpg`, `jpeg`, `png`, `gif`, `bmp`, `webp`) en
vez de dejar la inconsistencia, porque de lo contrario un adjunto `.bmp`/`.webp` se vería como
imagen en el carrusel pero como ícono genérico en la card del kanban — una regresión de
consistencia visual que el mismo change ya está tocando.

### 5. Bug encontrado en verificación manual: `subirArchivoBase64AServidor` sin callback `error` en `emisionReclamo`

Al verificar en vivo el nuevo set unificado en `emisionReclamo`, se detectó que `.xlsx` se aceptaba
y subía bien pero `.xls`/`.csv` dejaban la UI "colgada" (sin redirect, sin aviso de error) y el
ticket quedaba creado sin el adjunto. Causa: `subirArchivoBase64AServidor` (que llama a
`WebapiJKMT.llamada` contra el endpoint `recibirarchivobase64`, controlador `archivos`) no pasaba
el callback `error` — si el backend rechaza el archivo (`codError !== 0`, contrato ya definido en
`cWebapiJKMT.js`), ni `completado` ni ningún `catch` se disparaban, dejando la promesa colgada para
siempre. El backend tiene su propia whitelist de formatos (no vive en este repo, no se pudo
inspeccionar), distinta de `extensionesPermitidas` del cliente.

Decisión (confirmada explícitamente por el desarrollador, fuera del alcance original del
proposal): no se investiga ni se intenta alinear la whitelist del backend (es server-side, fuera
de este VFS) — se corrige el manejo de error del lado cliente para que deje de colgarse:
- `subirArchivoBase64AServidor` ahora pasa `error: function(mensaje) { reject(new Error(mensaje || ...)) }`.
- Se reordena `guardarProcesoTicketCliente`: la subida del/los adjunto(s) al servidor
  (`subirAdjuntosPendientes`, antes parte de `guardarAdjuntosReclamo`) ahora ocurre **antes** de
  `PROC_INSERT_MENSAJE_RECLAMO_JK3`. Si falla, se avisa el error puntual (mensaje del backend vía
  `BSNotify`) y el ticket **no se crea**. El guardado del registro en BD
  (`guardarRegistrosAdjuntosEnBd`, antes parte de `guardarAdjuntosReclamo`) sigue yendo después de
  crear el ticket, porque necesita `COD_MENSAJE_CLIENTE`.
- Esto solo aplica a `emisionReclamo`: los otros tres formularios no suben el archivo por este
  mismo endpoint HTTP (`recibirarchivobase64`) — persisten el `BASE64` directo como parámetro de un
  stored procedure (`SET_ARCHIVO_ASIGNACION` y equivalentes), sin esta capa de subida previa.

### 6. Bug encontrado en verificación manual: `accept` del input y label desactualizados (reportado por el desarrollador: ".xls" rechazado por el picker nativo, extensiones no visibles al elegir archivo en detalleTicket, screenshot del selector de Windows)

Dos problemas adicionales e independientes de `extensionesPermitidas` (que sí estaba bien
actualizado), ambos puramente cosméticos pero causantes de la confusión reportada:

1. **`detalleTicket` y `detalleTicketInterno`** seteaban por JS un atributo `accept` en el input de
   archivo (`$("#SUBIR_ADJUNTO"/"#SUBIR_ADJUNTOS").attr("accept", ...)`, fuera de
   `extensionesPermitidas`) con los mime types viejos (jpg/png/pdf/docx/doc/txt). El selector nativo
   de archivos del SO filtra por ese `accept`, así que los formatos nuevos no aparecían en el filtro
   por defecto (había que elegir "Todos los archivos"). Se extendió el `accept` con los mime types
   de `xlsx`/`xls`/`csv`/`pptx`/`ppt`/`gif`/`bmp`/`webp`. `misTareas` y `emisionReclamo` no seteaban
   ningún `accept` (ni por JS ni en `form.html`), así que no tenían este problema.
2. **Los cuatro formularios** tenían un `TITULO` (label visible arriba del input, fijado por control,
   no por JS) con el texto literal `"Formatos permitidos: JPG, PNG, PDF, TXT"`, desactualizado para
   los tres formularios que ya aceptaban `docx`/`doc` y, en `misTareas`, también `txt` -- y
   directamente nunca reflejó nada en `emisionReclamo` (que no validaba ningún formato hasta este
   change). Se acortó a `"Permitidos: imagenes, Office, PDF, TXT"` vía `modificar_control` en los
   cuatro formularios (el campo `TITULO` trunca en server — un texto más largo con la lista completa
   de extensiones tira `string right truncation`, confirmado al intentarlo).

### 7. Bug encontrado en verificación manual: burbuja de chat (`construirBloqueAdjunto`) en `detalleTicket`/`detalleTicketInterno` mostraba ícono de imagen rota para formatos de oficina

Reportado por el desarrollador con una captura: al adjuntar un `.ppt`, la burbuja del mensaje en el
chat mostraba un ícono de imagen rota con el texto "Adjunto" en vez del bloque ícono + nombre que sí
se usa para PDF/DOCX/TXT. Causa: `construirBloqueAdjunto` (la miniatura inline del chat que se
pinta junto a cada mensaje, función **distinta** del carrusel `abrirCarouselTodosAdjuntos` /
`abrirModalAdjuntos` que sí se había cubierto en las tareas 2.x/3.x) solo contemplaba
`pdf`/`docx`/`doc`/`txt` — cualquier otra extensión caía al `<img>` genérico pensado para imágenes.
Se agregó la rama `esOfimaticaAdjunto` (mismo patrón que el resto del change) en
`construirBloqueAdjunto` de `detalleTicket` y `detalleTicketInterno`. `misTareas` y `emisionReclamo`
no tienen esta función (sin miniatura de adjunto inline por mensaje), así que no les aplica.

## Risks / Trade-offs

- [Cuatro ediciones independientes del mismo criterio] → cada formulario es un archivo JS
  separado sin módulo compartido; el riesgo de que vuelvan a desalinearse en el futuro es
  inherente al mecanismo del IDE JK3, no algo que este change pueda resolver de raíz. Mitigación:
  dejar los cuatro sets textualmente idénticos y documentados en las specs, para que un cambio
  futuro que toque uno los detecte por comparación directa.
- [`emisionReclamo` deja de aceptar formatos que antes sí aceptaba] → es un cambio de
  comportamiento deliberado, confirmado con el desarrollador (Decisión 1). Si algún cliente
  dependía de adjuntar un formato fuera del set unificado (ej. `.zip`), empezará a ser rechazado.
- [Inconsistencia de mensaje de error entre formularios] → no se unifica el *texto* del mensaje de
  rechazo (cada formulario tiene su propia redacción), solo el *set* de extensiones — no formaba
  parte del pedido y no afecta ningún criterio de aceptación.
