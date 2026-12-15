## Context

Ver `proposal.md` - Why. `abm/misTareas` ya resuelve este mismo problema con un listener de `paste`
sobre `#textarea-comentario` que delega en la función `agregarArchivoDesdeAdjunto` ya existente en
ese formulario. `abm/detalleTicket` y `abm/detalleTicketInterno` tienen su propia función
`agregarArchivoDesdeAdjunto` equivalente (misma firma conceptual: recibe `{ files: [...] }`, valida
extensión, convierte a base64, agrega fila a su grilla de adjuntos) y su propio `#modal-adjuntar-archivos`.

## Goals / Non-Goals

**Goals:**
- Replicar el patrón de `misTareas` (listener `paste` → detectar imagen → abrir modal → delegar en
  `agregarArchivoDesdeAdjunto` existente) en `detalleTicket` y `detalleTicketInterno`.
- En `detalleTicketInterno`, bindear el mismo patrón en los dos textareas de comentario
  (`#textarea-comentario` y `#textarea-comentario-interno`).

**Non-Goals:**
- No se toca la función `agregarArchivoDesdeAdjunto` de ningún formulario (validación de extensión,
  conversión a base64, armado de fila de grilla siguen igual).
- No se extiende el soporte de paste a otros textareas del formulario (ver Fuera de alcance en
  `proposal.md`).
- No se crea ningún control, webservice, browser ni reporte nuevo.

## Decisions

- **Reutilizar `agregarArchivoDesdeAdjunto` tal cual, sin generalizarla**: cada formulario ya tiene
  su propia implementación con su propio ID de grilla y modal; no hay beneficio en extraer una
  función compartida entre formularios (no existe un mecanismo de JS compartido entre eventos de
  distintos formularios en JK3) y hacerlo agregaría indirección sin necesidad.
- **Una función de manejo de paste por textarea, no una genérica parametrizada de más**: siguiendo la
  convención de JK3 JS (funciones camelCase declaradas en `SCRIPT`, eventos solo llaman funciones),
  se agrega una función `manejarPasteComentario` en `detalleTicket` (análoga a la de `misTareas`) y,
  en `detalleTicketInterno`, una función por textarea (o una función con el nombre del
  modal/grilla destino como parámetro simple) ya que ambos casos terminan en la misma grilla/modal
  pero se disparan desde dos elementos DOM distintos — se decide en la tarea de implementación según
  cuál quede más legible, sin que esto cambie el comportamiento observable descripto en los specs.
- **Detección de imagen**: igual que en `misTareas`, se usa `clipboardData.items`, filtrando por
  `item.type.startsWith('image/')` y tomando solo el primer match (ver requirement "Solo la primera
  imagen del portapapeles se precarga" en ambos specs).

## Risks / Trade-offs

- [Riesgo] Que `agregarArchivoDesdeAdjunto` en alguno de los dos formularios tenga una firma o
  efectos colaterales ligeramente distintos a los de `misTareas` (p. ej. validaciones adicionales de
  extensión que rechacen el `Blob` de imagen pegada) → Mitigación: antes de cablear el listener,
  releer la función real en cada formulario (`170421168-FORM_SCRIPTS.js` línea ~1190 y
  `170421176-FORM_SCRIPTS.js` línea ~1739) y confirmar que acepta `{ files: [...] }` con un
  `File`/`Blob` de imagen sin cambios.
- [Riesgo] En `detalleTicketInterno`, bindear paste en dos textareas que comparten la misma grilla de
  adjuntos podría confundir al usuario sobre a qué envío (público o interno) queda asociada la
  imagen pegada → Mitigación: el comportamiento replica exactamente el de adjuntar manualmente hoy
  (ambos textareas ya comparten la misma grilla de adjuntos antes de este cambio), por lo que no se
  introduce ambigüedad nueva respecto al flujo existente.
