## 1. Helper de vencimiento

- [x] 1.1 Agregar el helper `esFechaVencida(fecha)` junto a `esFechaHoy` en
  `eventos/170421179-FORM_SCRIPTS.js`, comparando `moment(fecha)` contra `moment()` (ver design.md -
  Decisions). Verificar con casos manuales en consola del navegador: una fecha pasada devuelve
  `true`, una futura devuelve `false`, "hoy pero más tarde en el día" devuelve `false`.

## 2. Color del texto por vencimiento (modo normal)

- [x] 2.1 En `armarFilasGrilla`, reemplazar `claseTituloAgenda`/`claseFechaAgenda`/
  `estiloTextoAgenda` (líneas ~304-312 de `armarFilasGrilla` a la fecha de este change) por el nuevo
  criterio verde/rojo basado en `esFechaVencida(el.AGENDA_FECHA)`, eliminando el coloreado anterior
  por dueño/"vence hoy" del texto. Verificar releyendo el bloque editado y confirmando que ya no
  queda ninguna referencia a `agendaEsMia`/`agendaEsHoyYMia` en la construcción de las clases de
  texto.
- [x] 2.2 Confirmar en el bloque `if (el.AGENDA_FECHA)` (modo normal, dentro del mismo `armarFilasGrilla`)
  que el texto de título y fecha usa las clases nuevas (`text-success`/`text-danger`) y que la rama
  "sin agenda" (`SIN ASIGNAR`) no se ve afectada.

## 3. Dot de pertenencia al usuario actual (modo normal)

- [x] 3.1 Envolver el `<div class="icon-calendar"></div>` existente (modo normal) en un contenedor
  `position-relative` y agregar el `<span>` del dot con posicionamiento absoluto arriba a la derecha,
  usando `agendaEsMia`/`agendaEsHoyYMia` (ya calculados, se mantienen para esto) para decidir entre
  azul / morado / ausente, según design.md - Decisions. Verificar releyendo el HTML armado para una
  fila con agenda propia, una con agenda propia que vence hoy, y una de otro usuario.
- [x] 3.2 Agregar `data-bs-toggle="tooltip"` + `title` al `<span>` del dot con el texto
  correspondiente a cada estado (azul: "Agenda del usuario actual"; morado: "Agenda del usuario
  actual, vence hoy" — o redacción equivalente). Verificar que `renderizarGrillaTickets` sigue
  llamando `$('[data-bs-toggle="tooltip"]').tooltip()` después de pintar la grilla (ya lo hace hoy;
  no debería requerir cambios, solo confirmarlo).

## 4. Dot en modo reducido

- [x] 4.1 En la rama `modoReducido` de `armarFilasGrilla`, agregar el mismo `<span>` del dot (azul /
  morado / ausente) como primer hijo del `<div class="d-flex">` que envuelve las 2 líneas de texto,
  con `align-items-center` para quedar centrado verticalmente (ver design.md - Decisions). Verificar
  releyendo el HTML armado en modo reducido para los mismos 3 casos del punto 3.1.

## 5. Verificación integral

- [x] 5.1 Releer el bloque completo `armarFilasGrilla` (modo normal y reducido) tras 1-4 y confirmar
  que el layout de 2 líneas, el truncado de modo reducido y el "SIN ASIGNAR"/"-" siguen intactos
  (misTicketsInterno/vista-reducida-grilla, requirements no tocados por este change).

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar/crear `playwright/specs/misTicketsInterno.spec.js` con casos: agenda a fecha
  (texto verde), agenda vencida (texto rojo), agenda propia sin vencer hoy (dot azul + tooltip),
  agenda propia que vence hoy (dot morado + tooltip), agenda ajena (sin dot) — en modo normal y en
  modo reducido (`chk_modo_reducido` tildado).

## 7. Verificación manual

- [x] 7.1 Verificación manual con captura (o descripción explícita) del desarrollador sobre la
  instancia real: confirmar que los colores/dot se ven correctamente en los 3 casos de pertenencia de
  usuario y los 2 casos de vencimiento, en ambos modos de vista — layout/color visual no queda
  completamente cubierto por aserciones de Playwright.
