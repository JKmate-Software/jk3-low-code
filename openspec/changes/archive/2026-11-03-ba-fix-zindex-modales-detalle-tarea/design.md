## Context

`abm/misTareas` fija z-index explícitos en un bloque `<style>` inline (HTMLBOX, `form.html`
~líneas 1290-1327): `#modal-tareas-columna` = 1055, `#modal-detalle-tarea` = 1065,
`#modal-agregar-tarea` = 1075 (este último, de la tarea #6587 / change `ba-fix-zindex-modal-agregar-tarea`,
ya archivado). El resto de los modales del formulario no tiene z-index propio, así que Bootstrap los
apila por orden de aparición en el DOM — cuando un modal "hijo" (abierto desde dentro de
`#modal-detalle-tarea`) aparece antes que `#modal-detalle-tarea` en el HTML, queda tapado detrás.

El formulario tiene 13 modales en total. Relevamiento de `form.html` (ver proposal.md - Impact) para
decidir cuáles entran en este change:

| Modal | Trigger encontrado dentro de `#modal-detalle-tarea` | En alcance |
|---|---|---|
| `#modal-adjunto-tarea` | Click en adjunto listado en `#contenedor-adjuntos-ticket` (JS dinámico) | Sí |
| `#modal-elim-adjunto` | Confirmación de borrado, anidado sobre `#modal-adjunto-tarea` | Sí |
| `#modal-adjuntar-archivos-tarea` | `#BUTTON_ADJ_ARCHIVOS` | Sí (alcance original de #6594) |
| `#modal-editar-desc` | `onclick="abrirModalEdicion()"` en panel "Descripcion" | Sí |
| `#modal-derivar` | Botón "Derivar a otro desarrollador" (`#CONTROL_FORM_17042393`) | Sí |
| `#modal-agenda-tarea` | `onclick="abrirModalAgendaTarea()"` en `#btn-ver-agenda` | Sí |
| `#modal-agregar-tarea` | (ya resuelto, change `ba-fix-zindex-modal-agregar-tarea`) | No tocar |
| `#modal-tareas-columna` | (abre `#modal-detalle-tarea` desde sí mismo, no al revés) | No tocar |
| `#modal-iniciar` | No se encontró trigger dentro de `#modal-detalle-tarea` | No (ver Open Questions) |
| `#modal-detener` | No se encontró trigger dentro de `#modal-detalle-tarea` | No (ver Open Questions) |
| `#modal-asignar-ticket` | No se encontró trigger dentro de `#modal-detalle-tarea` | No |
| `#modal-archivados` | No se encontró trigger dentro de `#modal-detalle-tarea` | No |

## Goals / Non-Goals

**Goals:**
- Ningún modal listado como "en alcance" en la tabla de arriba debe quedar tapado por
  `#modal-detalle-tarea` cuando ambos están presentes/activos.
- Preservar el apilamiento relativo entre `#modal-adjunto-tarea` y `#modal-elim-adjunto` (este
  último siempre por encima del primero).

**Non-Goals:**
- No se cambia el z-index ya resuelto de `#modal-tareas-columna`, `#modal-detalle-tarea` ni
  `#modal-agregar-tarea`.
- No se modifica layout, contenido ni lógica de ningún modal — solo z-index/backdrop.
- No se investiga ni se corrige el apilamiento de `#modal-iniciar`, `#modal-detener`,
  `#modal-asignar-ticket` ni `#modal-archivados` salvo que, al implementar, aparezca evidencia
  concreta de que se abren desde `#modal-detalle-tarea` (ver Open Questions).

## Decisions

- **Mismo mecanismo que el fix de #6587**: agregar reglas `#selector { z-index: <N> !important; }`
  en el mismo bloque `<style>` inline del HTMLBOX ya existente, vía `modificar_control` +
  `compilar_y_previsualizar`. Se descarta cualquier alternativa (mover los modales en el DOM,
  reescribir la lógica de apertura) por ser más invasiva para un bug puramente visual de apilamiento.
- **Esquema de z-index**: todos los modales "hoja" que se abren directamente desde
  `#modal-detalle-tarea` (adjunto-tarea, adjuntar-archivos-tarea, editar-desc, derivar,
  agenda-tarea) reciben el mismo z-index, **1075** — igual al ya usado por `#modal-agregar-tarea`,
  porque ninguno de ellos puede estar abierto simultáneamente con otro de este mismo grupo (son
  excluyentes entre sí, cada uno es la única acción activa en un momento dado), así que no hace
  falta diferenciarlos entre sí, solo por encima de `#modal-detalle-tarea` (1065).
  `#modal-elim-adjunto`, que sí puede coexistir con `#modal-adjunto-tarea` (está anidado arriba de
  él), recibe **1085** para garantizar que quede por encima de los 1075.
- **Backdrop**: igual que en el fix de #6587, no se agrega regla aparte para el backdrop — Bootstrap
  apila el backdrop de cada modal inmediatamente debajo del modal que lo generó, así que con los
  modales "hoja" en 1075 su backdrop entra naturalmente entre 1065 y 1075, y análogamente el
  backdrop de `#modal-elim-adjunto` entra entre 1075 y 1085. Si al implementar se observa que el
  backdrop de `#modal-elim-adjunto` tapa a `#modal-adjunto-tarea` (que no es backdrop del mismo, sino
  modal independiente), hay que fijar también `z-index` del backdrop vía un selector más específico
  (ver Bootstrap `.modal-backdrop` + atributo de apilamiento) — queda como ajuste fino a resolver
  con evidencia visual durante la implementación, no cambia el enfoque.

## Risks / Trade-offs

- [El relevamiento de `form.html` puede no reflejar el 100% de los triggers — algunos modales se
  abren vía JS generado dinámicamente (por ejemplo contenido de grilla con `ONPINTARCELDA`) que no
  aparece como `data-target` estático] → Antes de tocar cada modal, confirmar con una lectura fresca
  del formulario (`obtener_estado_formulario` o `form.html` recién compilado) cuál dispara cuál, en
  vez de asumir únicamente lo documentado acá.
- [Igualar varios modales al mismo z-index (1075) podría ocultar un caso real de apilamiento futuro
  si dos de ellos llegaran a coexistir] → Mientras sigan siendo mutuamente excluyentes (ver
  Decisions), no hay riesgo; si una tarea futura habilita que coexistan, esa tarea debe revisar este
  esquema.

## Open Questions

- ¿`#modal-iniciar`, `#modal-detener` y/o `#modal-asignar-ticket` se abren alguna vez desde dentro de
  `#modal-detalle-tarea` (por ejemplo, desde una vista interna del detalle no relevada acá), o
  únicamente desde la grilla/kanban principal? No se encontró trigger en `form.html` que los abra
  desde el detalle, pero tampoco hay certeza completa (ver Risks). Si al implementar se confirma que
  alguno se abre desde el detalle, agregarlo al mismo esquema de z-index (1075) — no cambia el
  enfoque de este design, solo amplía la lista de selectores a tocar.
