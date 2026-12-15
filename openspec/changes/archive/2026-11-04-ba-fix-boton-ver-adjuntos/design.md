## Context

Ver proposal.md - Why. Investigación del código real (3 formularios ya montados):

- `abm/detalleTicket` (`JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`) y
  `abm/detalleTicketInterno`
  (`JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`) ya tienen
  `verAdjuntoEnGrilla` implementada (idéntica en ambos salvo el nombre de grilla,
  `CONTROL_FORM_1704290` y `CONTROL_FORM_17042289` respectivamente), pero la implementación abre un
  URI `data:<mime>;base64,<...>` vía `window.open(...)`. Los navegadores basados en Chromium (Chrome
  desde la v65) bloquean la navegación de un frame de nivel superior a una URL `data:` — por eso
  "Ver" no tiene efecto visible pese a que el handler existe y corre sin excepción.
- `abm/misTareas` (`JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`,
  grilla `CONTROL_FORM_17042422`) tiene el botón marcado con
  `onclick="verAdjuntoEnGrilla(ruta)"` pero la función no está definida en absoluto — el click
  produce `verAdjuntoEnGrilla is not defined` en consola.
- Los tres formularios ya tienen `obtenerIndiceAdjuntoPorRuta` y `borrarAdjuntoEnGrilla`
  funcionando correctamente contra su respectiva grilla; ese patrón no se toca.
- Esta grilla es de *staging*: las filas se agregan únicamente desde `agregarArchivoDesdeAdjunto`
  (selección de archivo local), que siempre completa `BASE64` en memoria antes de insertar la fila
  — no hay un camino en estos tres formularios donde la grilla reciba filas con `RUTA` pero sin
  `BASE64` (eso es distinto del helper `WebapiJKMT.webservice + "/" + RUTA` usado para adjuntos ya
  persistidos en otros componentes, fuera de esta grilla).

## Goals / Non-Goals

**Goals:**
- Que "Ver" abra una pestaña nueva con la imagen, en los tres formularios, sin que el navegador
  bloquee la navegación.
- Agregar en `misTareas` el handler faltante, replicando el patrón ya usado en los otros dos
  formularios (mismo nombre de función, misma lógica, adaptada a `CONTROL_FORM_17042422`).
- Corregir en los tres formularios el mecanismo de apertura (de `data:` URI a `blob:` URL), ya que
  el problema de fondo (bloqueo de navegación a `data:`) es el mismo en los tres.

**Non-Goals:**
- No se cambia el comportamiento para adjuntos PDF/DOC/DOCX en `detalleTicket`/
  `detalleTicketInterno` más allá del beneficio colateral de usar `blob:` en vez de `data:` (sigue
  usando la misma función `obtenerMimeTypePorExtension`); el criterio de aceptación de la tarea solo
  pide garantizar el caso imagen.
- No se toca el botón "Borrar" ni `obtenerIndiceAdjuntoPorRuta`.
- No se agrega soporte para adjuntos ya persistidos sin `BASE64` en memoria (no existe ese caso en
  esta grilla hoy).

## Decisions

- **`data:` URI → `blob:` URL vía `Blob` + `URL.createObjectURL`**: en vez de
  `window.open(\`data:${mime};base64,${fila.BASE64}\`, "_blank")`, decodificar el base64 a un
  `Blob` del mime type correspondiente y abrir `URL.createObjectURL(blob)`. Una URL `blob:` no cae
  bajo la restricción de navegación de top-frame que bloquea `data:`, y no requiere subir nada al
  servidor (sigue siendo 100% client-side, consistente con que el adjunto todavía no se guardó).
  Alternativa descartada: escribir la imagen dentro de un `<img>` en el propio `window.open()` vía
  `document.write` — más código, mismo resultado, y `document.write` está desaconsejado.
- **Portar literalmente el patrón existente a `misTareas`** en vez de escribir una función
  genérica compartida entre los tres formularios: cada formulario ya repite su propia copia de
  `obtenerIndiceAdjuntoPorRuta`/`borrarAdjuntoEnGrilla`/`obtenerMimeTypePorExtension` (no hay
  infraestructura de código compartido entre formularios en este repo), así que mantener el mismo
  patrón de duplicación es consistente con el resto del código y evita introducir una abstracción
  nueva fuera de alcance de esta tarea.

## Risks / Trade-offs

- [Liberar el `blob:` URL] → no se revoca con `URL.revokeObjectURL`; se acepta el leak menor (una
  URL por click en "Ver") porque el ciclo de vida de la pestaña/página del formulario es corto y
  revocar inmediatamente rompería la vista previa recién abierta (la pestaña nueva sigue
  referenciando el blob).
- [PDF/DOCX en detalleTicket/detalleTicketInterno] → al cambiar de `data:` a `blob:` para todos los
  mime types (no solo imagen), se corrige también el mismo bloqueo para esos tipos como efecto
  colateral positivo; no se agrega testing explícito para ellos porque quedan fuera del criterio de
  aceptación de la tarea, pero tampoco se espera que empeoren.
