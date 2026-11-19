## Context

Ver proposal.md - Why. Estado actual relevante en `JK3-ADA/Forms/170421179-misTicketsInterno/`:

- Contenedor de filtros: `CONTROL_FORM_17042222` (padre común de los filtros siempre visibles, de
  `btn-mas-filtros` y de `panel-mas-filtros`).
- `BTN_LIMPIAR` (17042224) es hijo de `CONTROL_FORM_17042223` ("contenedor badges", `col-md-12`,
  clase `border-bottom`, ORDEN 1 dentro de 17042222), junto a `selector-mostrar-abiertos-cerrados`
  (ORDEN 3 dentro de 17042223). El badge `.contador-filtros` se le agrega a `#BTN_LIMPIAR` en
  runtime vía `.append()` (FORM_SCRIPTS.js), así que viaja con el control al moverlo.
- `btn-mas-filtros` (170772603) es hijo directo de 17042222, ORDEN 6, `RESPONSIVE: "col-auto
  align-self-center"`.
- `panel-mas-filtros` (170772604) es hijo directo de 17042222, clase `collapse row g-3`, y contiene
  a `CONTROL_FORM_1704278` ("Ordenar por", ORDEN 1 dentro del panel) junto a los demás filtros
  ocultos.
- El toggle del panel (`$('#panel-mas-filtros').collapse('toggle')`) usa el mecanismo nativo de
  Bootstrap collapse, que agrega/quita la clase `show` y dispara `shown.bs.collapse` /
  `hidden.bs.collapse` sobre el panel.

## Goals / Non-Goals

**Goals:**
- Fijar la posición final de `BTN_LIMPIAR` y `CONTROL_FORM_1704278` dentro de 17042222 (valores de
  ORDEN concretos) para que `mover_control` se pueda ejecutar sin ambigüedad.
- Definir el texto exacto del botón "Más filtros" en sus 4 combinaciones (abierto/cerrado x con/sin
  filtros ocultos activos).

**Non-Goals:**
- No se rediseña el resto del panel de filtros ni se cambian los filtros que agrupa (Prioridad, Tipo
  sistema, Agendado a, las 3 fechas).
- No se persiste el estado abierto/cerrado del panel entre sesiones (se mantiene el comportamiento
  actual: arranca cerrado).

## Decisions

- **Posición de `BTN_LIMPIAR`**: se reubica como hijo directo de 17042222 con ORDEN inmediatamente
  posterior a `btn-mas-filtros` (ej. ORDEN 6, pasando `btn-mas-filtros` a ORDEN 5 o renumerando el
  resto en +1 según corresponda al ejecutar `mover_control`), con el mismo `RESPONSIVE: "col-auto
  align-self-center"` que ya usa. Al ser ambos `col-auto` dentro del mismo `row`, caen en la misma
  fila visual (lado a lado) en pantallas que entren; en mobile (`col-12` de los demás filtros fuerza
  wrap) pueden terminar en líneas distintas, lo cual sigue cumpliendo "al lado o debajo". Alternativa
  descartada: envolver ambos en un contenedor propio (`col-auto d-flex gap-2`) -- más robusto para
  forzar que nunca se separen, pero agrega un control contenedor nuevo para un ajuste puramente
  visual; se deja como ajuste de implementación si al verificar el compilado (`form.html`) quedan
  separados de forma inaceptable.
- **Posición de `CONTROL_FORM_1704278` ("Ordenar por")**: se reubica como hijo directo de 17042222,
  con el mismo `RESPONSIVE: "col-12 col-md-3 col-xl-2"` que ya tiene (consistente con los demás
  filtros siempre visibles del mismo contenedor). ORDEN sugerido: antes de `btn-mas-filtros`/
  `BTN_LIMPIAR` (ej. ORDEN 5, empujando el resto), para que quede agrupado con los filtros principales
  en vez de pegado a los botones de acción.
- **Texto del botón "Más filtros"**: se combina estado (abierto/cerrado) y cantidad en un solo
  `.text()`, sin textos separados -- reutiliza `actualizarBotonMasFiltros()` ya existente, solo
  agregándole la base según `$('#panel-mas-filtros').hasClass('show')`:
  - Cerrado, sin filtros ocultos activos: "Más filtros"
  - Cerrado, con N filtros ocultos activos: "Más filtros (N)"
  - Abierto, sin filtros ocultos activos: "Ocultar filtros"
  - Abierto, con N filtros ocultos activos: "Ocultar filtros (N)"
  Se dispara también en `shown.bs.collapse`/`hidden.bs.collapse` de `#panel-mas-filtros`, además de
  los disparadores existentes (`filtros:changed`). Alternativa descartada: togglear el texto solo en
  el handler de click de `#btn-mas-filtros` -- se descarta porque el panel también se cierra desde
  otro lado del código (`$(".collapse.show").collapse("hide")` en `FORM_onLoad.js`), y ese cierre no
  pasaría por el handler de click, dejando el label desincronizado.
- **Value de reset de "Ordenar por" en `BTN_LIMPIAR_CLICK`**: cambia de `'5'` a `'6'`, igual al
  default de carga inicial ya vigente (línea ~556-560 de `FORM_SCRIPTS.js`). Se reemplaza también el
  comentario que citaba una decisión de `design.md` ya no vigente.

## Risks / Trade-offs

- [Mover `CONTROL_FORM_1704278` fuera del `collapse` podría alterar el ancho/wrap de la fila de
  filtros siempre visibles en pantallas chicas] → Verificar visualmente el `form.html` compilado
  (`compilar_y_previsualizar`) tras el `mover_control`, como ya exige el protocolo de compilación del
  formulario.
- [El índice real de columna que usa DataTables (`.order()`) no está confirmado contra runtime, según
  nota ya existente en `FORM_SCRIPTS.js` línea ~522 -- no es parte de este change, pero conviene no
  confundir ese riesgo preexistente con uno nuevo introducido acá] → Sin acción en este change, ya
  está señalado en tasks.md de verificación general post-compilación.
