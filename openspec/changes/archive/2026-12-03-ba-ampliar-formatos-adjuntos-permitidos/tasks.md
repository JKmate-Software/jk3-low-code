## 1. misTareas (170421183)

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js`, actualizar `extensionesPermitidas` (línea ~3121)
      al set unificado (`jpg`, `jpeg`, `png`, `pdf`, `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`,
      `pptx`, `ppt`, `gif`, `bmp`, `webp`) y verificar que un `.xlsx`/`.gif` de prueba se acepte al
      adjuntar en el modal de una tarea.
- [x] 1.2 Unificar las tres listas de "es imagen" (`adjuntoEsImagen` línea ~978, `esImagen`
      carrusel línea ~2684, `esImagen` local línea ~2875) al mismo set (`jpg`, `jpeg`, `png`,
      `gif`, `bmp`, `webp`) y verificar que un adjunto `.bmp`/`.webp` se muestre como imagen tanto
      en el thumbnail de kanban como en el carrusel.
- [x] 1.3 Extender `obtenerMimeTypePorExtension` (línea ~3018) con el mime type correcto de
      `xlsx`, `xls`, `csv`, `pptx`, `ppt`, y verificar que la descarga de cada uno use ese mime
      type (no `application/octet-stream`).
- [x] 1.4 Confirmar que el bloque `else` genérico del carrusel (línea ~2750) cubre correctamente
      los formatos de oficina nuevos (ícono + nombre + "Descargar", sin `<img>`); si no alcanza,
      agregar un bloque dedicado equivalente al de `esDocx` (línea ~2686).
- [x] 1.5 Compilar: correr `compilar_y_previsualizar` sobre `misTareas` y releer en frío
      `form.json`/`form.html` buscando el control de adjuntos puntual (no listar todo el árbol),
      confirmando `exitoso: true`.

## 2. detalleTicket (170421168)

- [x] 2.1 En `eventos/170421168-FORM_SCRIPTS.js`, actualizar `extensionesPermitidas` (línea
      ~1519) al mismo set unificado y verificar que un `.xlsx`/`.gif`/`.bmp`/`.webp` de prueba se
      acepte al adjuntar.
- [x] 2.2 Extender `obtenerMimeTypePorExtension` (línea ~1728) con el mime type correcto de
      `xlsx`, `xls`, `csv`, `pptx`, `ppt`.
- [x] 2.3 Confirmar que el bloque `else` genérico ya existente en el carrusel cubre los formatos
      de oficina nuevos con ícono + "Descargar"; si no alcanza, agregar un bloque dedicado
      análogo a `esDocx` (líneas ~752, ~1399).
- [x] 2.4 Compilar: correr `compilar_y_previsualizar` sobre `detalleTicket` y releer en frío
      `form.json`/`form.html` buscando el control puntual, confirmando `exitoso: true`.

## 3. detalleTicketInterno (170421176)

- [x] 3.1 En `eventos/170421176-FORM_SCRIPTS.js`, actualizar `extensionesPermitidas` (línea
      ~2113) al mismo set unificado y verificar que un `.xlsx`/`.gif`/`.bmp`/`.webp` de prueba se
      acepte al adjuntar.
- [x] 3.2 Extender `obtenerMimeTypePorExtension` (línea ~2271) con el mime type correcto de
      `xlsx`, `xls`, `csv`, `pptx`, `ppt`.
- [x] 3.3 Confirmar que el bloque `else` genérico del carrusel cubre los formatos de oficina
      nuevos con ícono + "Descargar"; si no alcanza, agregar un bloque dedicado análogo al de
      `detalleTicket`.
- [x] 3.4 Compilar: correr `compilar_y_previsualizar` sobre `detalleTicketInterno` y releer en
      frío `form.json`/`form.html` buscando el control puntual, confirmando `exitoso: true`.

## 4. emisionReclamo (170421171)

- [x] 4.1 En `eventos/170421171-FORM_SCRIPTS.js`, agregar `extensionesPermitidas` (nuevo,
      inexistente hoy) con el set unificado, y validar la extensión dentro de
      `agregarArchivoDesdeAdjunto` (línea ~267) antes de agregar la fila a la grilla, rechazando
      con `BSNotify` (mismo patrón ya usado en este archivo para otros errores de adjunto) si no
      corresponde.
- [x] 4.2 Verificar que un archivo de un formato fuera del set unificado (ej. `.mp4`) sea
      rechazado y uno del set unificado (ej. `.xlsx`, `.gif`) sea aceptado.
- [x] 4.3 Extender `obtenerMimeTypePorExtension` (línea ~366) con el mime type correcto de
      `docx`, `doc`, `txt`, `xlsx`, `xls`, `csv`, `pptx`, `ppt`, `gif`, `bmp`, `webp`, y verificar
      que `verAdjuntoEnGrilla` abra cada uno con el mime type correcto en el `data:` URL.
- [x] 4.4 Compilar: correr `compilar_y_previsualizar` sobre `emisionreclamo` y releer en frío
      `form.json`/`form.html` buscando el control puntual, confirmando `exitoso: true`.
- [x] 4.5 (Fuera del alcance original, confirmado con el desarrollador durante verificación manual)
      `subirArchivoBase64AServidor` no pasaba el callback `error` de `WebapiJKMT.llamada` -- si el
      backend rechazaba el archivo (confirmado en vivo con `.xls`/`.csv`, `.xlsx` sí subía bien), la
      promesa quedaba colgada para siempre: se creaba el ticket sin adjunto y sin aviso de error. Se
      agrega el callback `error` y se reordena `guardarProcesoTicketCliente` para subir el adjunto
      ANTES de crear el reclamo -- si falla, se avisa el error puntual y no se crea el ticket. Ver
      design.md, Decisión 5. Recompilado (`compilar_y_previsualizar` exitoso).

## 4-bis. Bugs encontrados en verificación manual (fuera del alcance original, confirmados con el desarrollador)

- [x] 4-bis.1 (reportado por el desarrollador: ".xls" rechazado por el picker nativo en
      `detalleTicket`) `detalleTicket` y `detalleTicketInterno` seteaban por JS un `accept` en el
      input de archivo con los mime types viejos, independiente de `extensionesPermitidas` — el
      selector nativo de archivos del SO filtraba los formatos nuevos por defecto. Extendido el
      `accept` con los mime types de xlsx/xls/csv/pptx/ppt/gif/bmp/webp en ambos formularios.
      `misTareas`/`emisionReclamo` no seteaban `accept`, sin este problema. Recompilado
      (`compilar_y_previsualizar` exitoso) en los dos formularios tocados.
- [x] 4-bis.2 Los cuatro formularios tenían el `TITULO` del input de adjunto con el texto
      desactualizado "Formatos permitidos: JPG, PNG, PDF, TXT". Actualizado a "Permitidos:
      imagenes, Office, PDF, TXT" vía `modificar_control` en los cuatro formularios (el campo
      trunca en server para un texto más largo con la lista completa de extensiones). Recompilados
      y verificado en frío el label nuevo en `form.html` de los cuatro.
- [x] 4-bis.3 (reportado por el desarrollador con captura: ícono de imagen rota al adjuntar `.ppt`)
      `construirBloqueAdjunto` (miniatura inline de la burbuja de chat, distinta del carrusel de
      "todos los adjuntos" ya cubierto en 2.x/3.x) en `detalleTicket` y `detalleTicketInterno` solo
      contemplaba `pdf`/`docx`/`doc`/`txt` -- cualquier otra extensión caía al `<img>` genérico.
      Agregada la rama `esOfimaticaAdjunto`. `misTareas`/`emisionReclamo` no tienen esta función,
      no les aplica. Ver design.md, Decisión 7. Recompilados ambos formularios y agregado un test
      Playwright por formulario (pptx en burbuja de chat) -- 2/2 verdes.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar o crear `playwright/specs/misTareas.spec.js`,
      `playwright/specs/detalleTicket.spec.js`, `playwright/specs/detalleTicketInterno.spec.js` y
      `playwright/specs/emisionReclamo.spec.js` (el que ya exista por formulario, o crear el que
      falte) cubriendo: adjuntar un archivo `.xlsx` y uno `.gif`/`.bmp`/`.webp` (aceptado) y un
      `.mp4` (rechazado, incluido `emisionReclamo` que hoy no tiene ningún caso de rechazo
      cubierto porque no existía validación). También se agregó un test en `emisionreclamo.spec.js`
      para el bug de la tarea 4.5 (backend rechaza la subida → no crea el ticket).
      Corrido acotado con `-g` (15 tests nuevos, no la suite completa): 13/15 verdes en la primera
      pasada; los 2 que dieron timeout (`detalleTicket` xlsx, `emisionreclamo` mp4) pasaron al
      reintentarlos solos con `--workers=1` -- timeouts por saturación del entorno compartido
      (confirmado con la corrida completa de las 4 specs, que mostró timeouts similares en tests
      preexistentes no relacionados a este change), no errores de lógica. 15/15 verdes.
- [x] 5.2 En el spec de `misTareas`, cubrir además que un adjunto `.bmp`/`.webp` se muestre como
      imagen tanto en el thumbnail de kanban como en el carrusel de "todos los adjuntos".

## 6. Verificación manual

- [x] 6.1 Confirmar con el desarrollador (captura o descripción explícita) que la descarga de un
      `.xlsx`/`.pptx` desde cada uno de los cuatro formularios abre con el mime type esperado en
      el navegador usado (no como archivo "desconocido"). Confirmado en vivo por el desarrollador
      durante la implementación (incluyó además la detección y corrección de los bugs de las
      tareas 4.5 y 4-bis.1/4-bis.2/4-bis.3, ya verificados).
