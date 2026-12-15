## Context

Ver `proposal.md` - Why para la motivación. Resumen técnico del estado actual, confirmado leyendo
`eventos/*-FORM_SCRIPTS.js` de los dos formularios y, durante la implementación, contra datos reales
de `ARCHIVOS_ADJUNTOS_SAC` y pedidos `HEAD`/`GET` directos al servidor de adjuntos:

- `adj.RUTA` es una **URL absoluta cross-origin real** respecto al formulario — ej.
  `http://telemedicina.jakemate.net:19081/api/Files/attachments/ticket/uploads/74501/Doc2.docx` —
  no una ruta relativa al dominio de la app como se asumió originalmente. El formulario corre en un
  puerto distinto (`:19090`/`:19091` según instancia) al del servidor de archivos (`:19081`/`:19089`
  según instancia): mismo host, puerto distinto = origen distinto para el navegador. Esto invalida
  la asunción original de la Decisión #1 de la primera versión de este documento (ver abajo).
- El servidor de adjuntos manda `Access-Control-Allow-Origin: *` (confirmado con `curl`/`Invoke-
  WebRequest` reales) — CORS está abierto, lo que sí permite traer el archivo con `fetch` desde el
  JS del formulario.
- El mismo servidor solo sirve por **HTTP**, no HTTPS: confirmado que el puerto 19081 rechaza TLS y
  que el 443 del mismo dominio da 404 para el path de adjuntos. Esto es lo que hace inviable Office
  Online Viewer (ver Decisions, Decisión #2 — abandonada).
- `abrirModalAdjuntos` y `abrirCarouselTodosAdjuntos` existen, con el mismo nombre y misma forma,
  en los dos formularios (`170421168-detalleTicket` y `170421176-detalleTicketInterno`), cada uno
  con su propio archivo `FORM_SCRIPTS.js` — no hay un módulo JS compartido entre formularios en
  este sistema Low-Code, así que la implementación se escribe (y mantiene) por duplicado en cada
  archivo, igual que ya pasa con el resto de la lógica de adjuntos de estos dos formularios (ver
  precedente del change `ba-videos-mensajes-ticket`).
- `toggleVistaPrevia` sigue siendo agnóstica al tipo de archivo — no se tocó, sigue usándose solo
  para PDF (DOCX/DOC ya no tienen Vista previa, ver Decisions).
- `parametrosPdf = "#toolbar=0&navpanes=0&scrollbar=0&view=FitH"` son parámetros del visor nativo
  de PDF del navegador — no aplican a DOCX/DOC, que no tienen visor embebido en esta implementación.

## Goals / Non-Goals

**Goals (final, tras revisión durante la implementación):**
- Acción "Descargar" funcional de verdad para PDF (dispara una descarga real, no solo abre el
  archivo) en los 2 visores × 2 formularios.
- Adjuntos DOC/DOCX simplificados a una única acción "Descargar" — sin Vista previa ni Abrir, dado
  que ninguna de esas dos resultó viable en este entorno (ver Decisions).
- Miniatura de DOC/DOCX en la burbuja de chat (`construirMensaje`) con el mismo formato que PDF
  (ícono + nombre), con ícono azul en vez de rojo.

**Non-Goals:**
- No se implementa conversión/renderizado de DOCX del lado del servidor propio.
- No se toca el tratamiento de imágenes ni de videos.
- No se resuelve el bloqueante de HTTPS del host de adjuntos ni se le agrega `Content-Disposition`
  — son cambios de infraestructura/backend fuera del alcance de este change (JS de formularios
  Low-Code). Quedan documentados como posibles follow-ups si en el futuro se quiere recuperar Vista
  previa de DOCX.

> **Actualización (implementación):** el Non-Goal original "no se cambia qué extensiones puede subir
> el usuario" se revirtió a pedido explícito del desarrollador durante la implementación, para poder
> probar el flujo de DOCX subiendo el archivo directo desde el selector de adjuntos en vez de
> depender de que llegue por otra vía (cotización). Se agregó `docx` y `doc` a
> `extensionesPermitidas`, al `accept` de `#SUBIR_ADJUNTO`/`#SUBIR_ADJUNTOS` y a
> `obtenerMimeTypePorExtension` en ambos formularios (ver tasks.md, sección 8).

## Decisions

### 1. ~~Acción "Descargar": link con atributo `download`~~ — SUPERADA, ver Decisión #4
Plan original: `<a href="${ruta}" download>Descargar</a>`, asumiendo que `ruta` era same-origin.
**Esa asunción resultó falsa** (ver Context) — el atributo `download` es ignorado por el navegador
en links cross-origin, así que "Descargar" se comportaba igual que "Abrir". Reemplazada por la
Decisión #4.

### 2. ~~Vista previa de DOCX vía Office Online Viewer~~ — ABANDONADA
Plan original: armar el `src` del iframe como
`https://view.officeapps.live.com/op/embed.aspx?src=<ruta-absoluta>`. **Abandonada**: Office Online
Viewer exige que la URL de origen sea alcanzable por HTTPS desde los servidores de Microsoft, y el
host de adjuntos de esta instancia solo sirve por HTTP (confirmado, ver Context) — el visor nunca
llega a recibir el archivo ("We're fetching your file..." seguido de error, reproducido en el
entorno real). Tampoco es configurable en español (el endpoint público de Microsoft no tiene
parámetro de idioma documentado). Reemplazada por la Decisión #5 (DOC/DOCX solo Descargar).

### 3. Dónde bifurcar PDF vs. DOC/DOCX vs. otros: por extensión, igual que hoy
Se mantiene el patrón ya usado (`esImagen`/`esPdf` por extensión de archivo), agregando una rama
explícita para DOC/DOCX (`extension === 'docx' || extension === 'doc'`) en vez de dejarlo caer en
el `else` genérico. El `else` genérico queda para cualquier otro tipo de archivo no contemplado.

### 4. Descarga real de PDF: `fetch` + `Blob`, excepción puntual a la regla de red del repo
Con el atributo `download` descartado (Decisión #1), la única forma de forzar una descarga real de
un recurso cross-origin sin cambios de backend es traer los bytes por JS y servirlos desde un
`blob:` URL, que el navegador **siempre** trata como same-origin. Esto requiere `fetch()` — que
`AGENTS.md` prohíbe de forma explícita para JS de eventos ("prohibido usar `fetch()`,
`XMLHttpRequest` o `$.ajax()` directamente", pensado para no perder la inyección de token/manejo de
error de llamadas a webservices de negocio propios).

**Se implementó como excepción puntual, confirmada explícitamente por el desarrollador**, porque
este caso es cualitativamente distinto al que la regla busca prevenir: es un archivo estático
público ya servido por URL, sin lógica de negocio ni token que inyectar — y es viable porque el
servidor de adjuntos manda `Access-Control-Allow-Origin: *` (confirmado), así que el `fetch` no
choca con CORS. La función `descargarArchivo(ruta, nombreArchivo)` (agregada en ambos
`FORM_SCRIPTS.js`, con un comentario explicando la excepción) hace `fetch(ruta)` → `blob()` →
`URL.createObjectURL()` → click sintético de un `<a download>` apuntando al `blob:` URL → revoca el
object URL. Se usa solo para el botón "Descargar" de PDF; Abrir y Vista previa de PDF no cambian.

### 5. DOC/DOCX: una sola acción, "Descargar" (sin Vista previa ni Abrir)
Reemplaza la Decisión #2 abandonada. Sin un visor embebido viable (HTTPS bloqueante) y sin visor
nativo del navegador para `.docx`/`.doc` (a diferencia de PDF), ni "Vista previa" ni "Abrir" pueden
ofrecer algo útil: "Abrir" simplemente dispara una descarga silenciosa indistinguible de clickear
"Descargar" (confirmado: el servidor responde 200 con el `Content-Type` correcto de Word pero sin
`Content-Disposition`). Se decidió no mostrar esos dos botones rotos y dejar únicamente "Descargar"
— que para DOC/DOCX sí funciona con un `<a href="${ruta}" download>` simple (confirmado por el
desarrollador: navegar directo a la URL ya dispara la descarga, a diferencia de PDF que el navegador
renderiza inline). No hizo falta aplicarle la Decisión #4 (fetch+Blob) a DOC/DOCX.

### 6. Miniatura de DOC/DOCX en el chat: mismo bloque que PDF, ícono azul
`construirMensaje()` solo distinguía PDF (bloque ícono+nombre) de "cualquier otra cosa" (`<img>`
genérico, pensado para imágenes). Se agregó `esDocAdjunto` para que DOC/DOCX use el mismo bloque que
PDF en vez de intentar renderizarse como imagen — con `icon-file-text text-primary` (azul) en vez de
`text-danger` (rojo), para diferenciarlo visualmente.

## Risks / Trade-offs (confirmados durante la implementación)

- **Privacidad de enviar DOCX a un visor externo**: ya no aplica — se abandonó el visor externo
  (Decisión #2), así que ningún documento sale hacia Microsoft/Google. La confirmación de
  compliance que se había pedido al desarrollador (ver Open Questions) quedó sin efecto práctico.
- **Backend de adjuntos no es HTTPS**: confirmado, es la causa raíz de por qué se abandonó Office
  Online Viewer. Si en el futuro se quiere recuperar Vista previa de DOCX, este es el primer
  bloqueante a resolver (fuera del alcance de este change).
- **`adj.RUTA` es cross-origin real**: confirmado, resuelto para PDF con la Decisión #4
  (fetch+Blob). Para DOC/DOCX no hizo falta resolverlo porque "Descargar" ya funciona ahí con un
  `<a download>` simple (el navegador no puede renderizar el archivo, así que navega = descarga).

## Open Questions

Todas resueltas o vueltas moot por los cambios de alcance durante la implementación:

- ~~¿Está permitido enviar adjuntos `.docx` a un visor externo de terceros?~~ Resuelto que sí, pero
  **moot**: se abandonó el visor externo (Decisión #2).
- ~~¿El dominio es alcanzable desde internet?~~ Resuelto que sí, pero el bloqueante real resultó ser
  HTTPS, no alcanzabilidad.
- ~~Proveedor final del visor externo (Office Online Viewer vs. Google Docs Viewer)?~~ Moot: no se
  usa ningún visor externo para DOCX en la versión final.
