## Context

El bloque CSS de `.selector-mostrar-grupo` / `.selector-mostrar-btn` no es un componente
centralizado: está copiado dentro del `<style>` que cada formulario inyecta desde su JS de evento
(`onLoad`/`FORM_SCRIPTS`). Hoy, `.selector-mostrar-btn.active` solo agrega `background:#fff` +
`box-shadow` al botón activo, sin transición de posición. Ver `proposal.md` - Why.

## Goals / Non-Goals

**Goals:**
- Decidir un enfoque único de animación que se pueda replicar igual en cada copia del bloque CSS,
  sin depender de que los botones tengan el mismo ancho.
- Acotar cómo se localizan otras copias del componente antes de dar la tarea por cerrada.

**Non-Goals:**
- No se extrae el CSS a un archivo único compartido entre formularios (ver "Fuera de alcance" en la
  tarea original).
- No se toca el JS que decide qué botón queda activo (el handler de click que cambia de vista).

## Decisions

- **Indicador absoluto + `transform`/`left` con `transition`, en vez de animar el `background` del
  botón activo directamente.** Un elemento indicador posicionado en `absolute` dentro de
  `.selector-mostrar-grupo` (el mismo contenedor, que ya es `position: relative` o puede serlo) se
  mueve y redimensiona hacia el botón activo vía JS en cada click, animado por `transition` de CSS.
  Alternativa descartada: animar `background-position`/clases únicamente por CSS sin JS — no es
  viable porque la posición y el ancho del botón activo varían según el texto de cada tab y no hay
  forma de expresar "la posición del botón con esta clase" en CSS puro sin selectores `:has()` (no
  garantizado en los navegadores objetivo del sistema). El enfoque con JS ya es coherente con que el
  handler de click que cambia la clase `active` también puede leer `offsetLeft`/`offsetWidth` del
  botón recién activado.
- **Mismo patrón replicado en cada copia, no una función JS compartida.** Dado que el bloque ya vive
  duplicado por diseño (ver Context), la función que posiciona el indicador se duplica igual que el
  CSS, en vez de extraerla a un archivo común — consistente con el Non-Goal de no centralizar.

## Risks / Trade-offs

- [Duplicar la lógica de posicionamiento en cada formulario] → Mitigación: usar el mismo fragmento de
  JS/CSS en ambas copias para que una futura extracción a componente compartido (si se decide más
  adelante) sea un copy-paste limpio.
- [No hay forma de garantizar que se encontraron *todos* los formularios con el componente, dado que
  `listar_webservices`/`listar_browsers`/`listar_reportes` no permiten listado completo y este
  componente ni siquiera es un webservice/browser/reporte sino CSS/JS inline] → Mitigación: buscar
  por el texto literal `selector-mostrar-grupo` en los formularios ya montados en esta instancia
  (`search_objects` o grep sobre `JK3-ADA/Forms/*/eventos/`) y, si aparece alguno además de los dos
  ya confirmados, agregarlo a `tasks.md` antes de implementar; si la búsqueda no es concluyente
  (pueden existir formularios no montados en este checkout), dejarlo anotado para confirmar con el
  desarrollador en vez de asumir que no hay más.
