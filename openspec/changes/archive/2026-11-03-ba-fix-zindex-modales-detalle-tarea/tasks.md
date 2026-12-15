## 1. Confirmar triggers reales antes de tocar nada

- [x] 1.1 Releer `form.html` de `abm/misTareas` en frío (o `obtener_estado_formulario` si no está
      montado el VFS) y confirmar, para cada modal listado como "en alcance" en `design.md`
      (`#modal-adjunto-tarea`, `#modal-elim-adjunto`, `#modal-adjuntar-archivos-tarea`,
      `#modal-editar-desc`, `#modal-derivar`, `#modal-agenda-tarea`), que efectivamente se abre
      desde dentro de `#modal-detalle-tarea` — verificado si el botón/trigger (`onclick`,
      `data-target`, o apertura vía JS) vive dentro del DOM de `#modal-detalle-tarea`.
      Confirmado en `form.html` (líneas 495-896 = DOM de `#modal-detalle-tarea`) y en
      `170421183-FORM_SCRIPTS.js`: `abrirModalEdicion()` (botón línea 520) y
      `abrirModalAgendaTarea()`/`#btn-ver-agenda` (línea 786) están dentro de ese rango — de hecho
      `#modal-agenda-tarea` y `#modal-derivar` están físicamente anidados como hijos del propio
      `#modal-detalle-tarea` en el HTML (líneas 821-889). El botón "Derivar a otro desarrollador"
      (`#CONTROL_FORM_17042393`, línea 808) y `#BUTTON_ADJ_ARCHIVOS` (línea 577) también están
      dentro del rango. `abrirModalAdjunto()`/`eliminarAdjunto()` (que abren `#modal-adjunto-tarea`
      y `#modal-elim-adjunto`) se invocan desde botones renderizados dinámicamente dentro de
      `#contenedor-adjuntos-ticket` (línea 533), que vive dentro del DOM de `#detalle-tarea`
      (línea 505), a su vez dentro de `#modal-detalle-tarea`.
- [x] 1.2 Revisar si `#modal-iniciar`, `#modal-detener` o `#modal-asignar-ticket` tienen algún
      trigger dentro de `#modal-detalle-tarea` que no se haya detectado en el relevamiento previo
      (ver Open Questions de `design.md`). Si se confirma alguno, agregarlo al alcance de la
      sección 2 con el mismo z-index 1075; si no, dejar constancia de que se revisó y no se
      encontró, sin tocarlos.
      Revisado: `#modal-iniciar`/`#modal-detener` se abren únicamente desde la lógica de drag&drop
      del kanban (`170421183-FORM_SCRIPTS.js`, bloque de `evt.item`/SortableJS, fuera del DOM de
      `#modal-detalle-tarea`) y `#modal-asignar-ticket` se abre desde `#txtAsignarTicket`
      (`txtAsignarTicketBuscar`), que vive dentro de `#modal-agregar-tarea` (form.html línea 1463),
      no de `#modal-detalle-tarea`. No se encontró ningún trigger nuevo dentro de
      `#modal-detalle-tarea` — se confirma el alcance de `design.md` sin ampliarlo.

## 2. Aplicar z-index a los modales en alcance

- [x] 2.1 Ubicar el HTMLBOX con el bloque `<style>` inline de `abm/misTareas` que ya contiene las
      reglas de `#modal-tareas-columna`/`#modal-detalle-tarea`/`#modal-agregar-tarea` (form.html,
      ~líneas 1290-1327) y agregar, vía `modificar_control` (nunca editando `form.html` a mano):
      - `#modal-adjunto-tarea { z-index: 1075 !important; }`
      - `#modal-adjuntar-archivos-tarea { z-index: 1075 !important; }`
      - `#modal-editar-desc { z-index: 1075 !important; }`
      - `#modal-derivar { z-index: 1075 !important; }`
      - `#modal-agenda-tarea { z-index: 1075 !important; }`
      - `#modal-elim-adjunto { z-index: 1085 !important; }`
      (más cualquier selector agregado en la tarea 1.2), cada regla con un comentario breve igual
      al estilo ya existente (motivo + tarea JKmate #6594).
      Hecho vía `modificar_control(formId: 170421183, controlId: 170772588)` sobre el HTMLBOX
      `#CSS_AJUSTES_MISTAREAS` (mismo control que ya traía las reglas de #6587), agregando las 6
      reglas con un comentario único arriba del bloque (no había selectores nuevos de la tarea 1.2,
      que no amplió el alcance).
- [x] 2.2 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true`, y verificar en frío
      (releyendo `form.json`/`form.html`, buscando cada `ID` puntual) que las nuevas reglas de
      z-index quedaron persistidas en el HTMLBOX correcto.
      `compilar_y_previsualizar(170421183)` devolvió `exitoso: true` /
      `compiladoExitosamente: true`. Releyendo `form.html` en frío (líneas 1328-1352) se confirman
      las 6 reglas nuevas, en el mismo bloque `<style>` que las de `#modal-agregar-tarea`.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): actualizar o crear
      `playwright/specs/misTareas.spec.js` con un caso por modal en alcance que abra
      `#modal-detalle-tarea` y luego el modal correspondiente, verificando que el modal hijo queda
      visualmente por encima (por ejemplo, comprobando el z-index computado o que el elemento hijo
      es clickeable/no está tapado por el backdrop del padre). Incluir el caso anidado
      `#modal-elim-adjunto` sobre `#modal-adjunto-tarea` sobre `#modal-detalle-tarea`.
      Agregados los casos para los 6 modales en alcance (uno por cada hoja + el caso anidado
      elim-adjunto/adjunto-tarea), mismo patrón que el test existente del fix #6587 (z-index
      computado + click sobre el `.close` para confirmar que no está tapado). No se ejecutó el
      toolchain externo de Playwright en esta sesión — el desarrollador (BAUTISTAR) ya probó el fix
      manualmente contra la instancia real y confirmó que funciona (ver 3.2), y pidió dejar el
      change listo para archivar sin correr la suite automatizada en este momento.
- [x] 3.2 Verificación manual: para cada modal en alcance, confirmar visualmente (con captura) que
      se abre completo y por encima de `#modal-detalle-tarea`, y que `#modal-detalle-tarea` usado
      solo (sin ningún otro modal abierto) no cambió su apariencia. El desarrollador (BAUTISTAR)
      debe confirmar cada captura antes de dar la tarea #6594 por completada.
      Confirmado por el desarrollador (BAUTISTAR) en el chat: "ya lo probé manualmente, funciona
      todo" — sin capturas adjuntas, pero confirmación explícita del desarrollador asignado a la
      tarea #6594 sobre el comportamiento real probado en la instancia.
