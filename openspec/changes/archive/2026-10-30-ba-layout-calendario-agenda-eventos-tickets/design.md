## Context

Ver `proposal.md` - Why. El código actual vive en `eventos/170421186-FORM_SCRIPTS.js`, función
`iniciarAgendaEventoTickets`, bloque `_es_cliente` (líneas ~780-794). Ese bloque ya resuelve
`_es_cliente = (_usuario.DE_CREAR == 0)` pero no conoce `_usuario.PROPIO`, y el ancho que aplica hoy
apunta a `#CONTROL_CALENDARIO_MODAL` (control interno de FullCalendar) en vez del panel real
`PANEL - #panelCalendarioAgenda`.

## Goals / Non-Goals

**Goals:**
- Una única función que encapsule "ocultar `#panelAgendas` + `col-12` en `#panelCalendarioAgenda`",
  reutilizada por el caso cliente y el caso operador no-propio (ver `[[feedback_funciones_separadas_notificaciones]]`
  -- encapsular lógica nueva en función propia en vez de inlinearla en el bloque existente).
- Reutilizar `agendaPorCodUsuario`/`seleccionarFilaPorCampo` tal cual existen hoy para la
  preselección del operador no-propio -- no reimplementar ese mecanismo.

**Non-Goals:**
- No se toca la lógica de `PROPIO`/`DE_CREAR` fuera de este bloque puntual.
- No se resuelve ningún otro caso de layout responsive del formulario.

## Decisions

- **Función compartida `aplicarLayoutSinPanelAgendas()`**: declarada en `SCRIPT` junto al resto de
  funciones del formulario, sin parámetros -- ambos casos (cliente y operador no-propio) la llaman
  igual. Alternativa descartada: duplicar las dos líneas de jQuery en cada rama -- se descarta porque
  es exactamente el bug que se está corrigiendo (una de las dos ramas ya quedó desactualizada
  apuntando al selector viejo) y el change explícitamente pide evitar que se repita.
- **Selector real a confirmar contra HTML compilado**: antes de escribir el selector jQuery
  definitivo, confirmar con `obtener_estado_formulario`/lectura de `form.html` que
  `data-nombre_control="PANEL - #panelAgendas"` y `data-nombre_control="PANEL - #panelCalendarioAgenda"`
  resuelven a los contenedores Bootstrap reales (no a `#panelAgendas`/`#panelCalendarioAgenda` como
  ids propios) -- no asumir el formato del selector sin esa verificación.
- **Preselección del operador no-propio ocurre igual aunque el panel esté oculto**: se llama a
  `agendaPorCodUsuario(_usuario.COD_USUARIO)` + `seleccionarFilaPorCampo("GRIDAGENDAS",
  "COD_AGENDA_EVENTO", ...)` sin condicionar a la visibilidad del panel, porque el calendario
  principal igual necesita saber qué agenda mostrar aunque `#panelAgendas` no se vea.

## Risks / Trade-offs

- [Riesgo] El selector jQuery exacto de los `PANEL -` puede no coincidir 1:1 con
  `data-nombre_control` si el HTML compilado usa otro atributo/estructura → Mitigación: confirmar
  contra una lectura fresca de `form.html` después de `compilar_y_previsualizar`, antes de dar la
  tarea por terminada (ya es parte del protocolo obligatorio del repo).
- [Riesgo] Reutilizar la misma función para cliente y operador no-propio podría introducir una
  regresión en el caso cliente si el refactor cambia algo más que el selector → Mitigación: los
  criterios de aceptación de `proposal.md`/`tasks.md` cubren explícitamente que el caso cliente
  mantenga su comportamiento actual salvo el ancho corregido.
