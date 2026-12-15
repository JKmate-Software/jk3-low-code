## Context

Ver `proposal.md` (Why) para la motivación. Estado actual relevante para el diseño:

- Todo el panel vive dentro de un único control HTMLBOX (`ID: htmlMisManuales`,
  `COD_TIPO_CONTROL 29`, `RESPONSIVE: col-md-12`) del formulario `1125813953-misManuales`.
- `eventos/1125813953-FORM_onLoad.js` llama a `cargarMisManuales()`, definida en
  `eventos/1125813953-FORM_SCRIPTS.js`, que ejecuta
  `WebserviceJKMT.Ejecutar("PROC_GET_MANUALES_USUARIO", { I_COD_USUARIO: _cod_usuario }, ...)`
  y vuelca `armarHtmlManuales(resultados)` en `#htmlMisManuales` vía `.html()`.
- `PROC_GET_MANUALES_USUARIO` ya devuelve, por fila, todo lo necesario: `COD_MANUAL`,
  `NOMBRE_MANUAL`, `PORC_MANUAL`, `COD_MODULO`, `NOMBRE_MODULO`, `PORC_MODULO`,
  `COD_AYUDA_ASISTIDA_JK3`, `NOMBRE_AYUDA`, `COMPLETADO`, ordenado por
  `COD_MANUAL, ORDEN_MODULO, ORDEN_AYUDA`.
- El mockup de Claude Design (`JKmate Manuales.dc.html`) usa un motor de plantillas propio
  (`sc-for`/`sc-if`/`{{ }}`) que no existe en JK3 — es solo referencia visual/estructural; hay
  que traducirlo a HTML armado por concatenación de strings + jQuery, como ya hace el código
  actual.

## Goals / Non-Goals

**Goals:**
- Reproducir el layout del mockup (anillo de progreso, tally, tarjeta "Seguí por acá", filtros
  visuales, listado agrupado con avatares/badges) reutilizando los datos que ya trae
  `PROC_GET_MANUALES_USUARIO`.
- Mantener el control `htmlMisManuales` como único punto de entrada visual, sin crear
  controles JK3 nuevos ni tocar el SP.

**Non-Goals:**
- Cablear navegación real, filtrado funcional, o marcado de progreso (`PROC_INS_PROGRESO_AYUDA`)
  desde este panel — confirmado fuera de alcance.
- Rediseñar el chrome de la plataforma (barra superior, sidebar) que aparece en el mockup: es
  chrome global de JKmate, no pertenece a este formulario.

## Decisions

### 1. Un único control HTMLBOX, sin cambios estructurales en `form.json`
El layout completo (grid de dos columnas para progreso/continuación, filtros, cards agrupadas)
se arma como markup interno dentro del mismo `#htmlMisManuales`, igual que hoy. Se descarta
partir el panel en varios controles JK3 (ej. un control por sección): no aporta nada ya que todo
el contenido depende de una sola respuesta de `PROC_GET_MANUALES_USUARIO` y se renderiza de
una sola vez; agregar controles solo sumaría llamadas a `crear_control` y complejidad de
sincronización sin beneficio. La regla de `RESPONSIVE`/Bootstrap para anchos (CLAUDE.md) aplica
al control JK3 en sí (`col-md-12`, sin cambios) — el layout interno del HTML generado (grid/flex
de las secciones dentro del HTMLBOX) no es un control JK3 nuevo, por lo que no le aplica esa
restricción.

### 2. Capa de "view model" antes de armar HTML
Se agrega una función intermedia (ej. `armarViewModelManuales(filas)`) que, a partir de la
agrupación ya existente (`agruparManualesConModulosYAyudas`), calcula lo que hoy no existe:
- `overallPct`: promedio de `PORC_MANUAL` sobre todos los manuales (o 0 si no hay manuales).
- `tally`: `{ completados, pendientes, modulos }` contando manuales con `porcentaje === 100`
  vs `< 100`, y la cantidad total de módulos distintos.
- `continueTarget`: el primer manual con `porcentaje < 100` en el orden ya devuelto por el SP
  (mismo orden que usa el listado hoy), con su primer módulo y cantidad de ayudas; `null` si no
  hay ninguno pendiente.
- `filtros`: mismos conteos de `tally.completados`/`tally.pendientes` reutilizados para los
  textos "Pendientes (n)"/"Completados (n)".

Esto evita recalcular lo mismo varias veces en distintas funciones de armado de HTML y mantiene
`agruparManualesConModulosYAyudas` sin tocar (menor riesgo de romper el agrupamiento actual).

### 3. Sin interactividad real: sin `cursor: pointer` ni handlers en elementos "de acción"
Dado que "Abrir"/"Repasar"/"Abrir manual"/"Marcar como leído" y los filtros son puramente
visuales (confirmado con el usuario), se van a estilar SIN `cursor: pointer` ni efecto hover que
sugiera que son clickeables, a diferencia del mockup (que sí los muestra interactivos porque ahí
representan una visión a futuro). Esto evita inducir al usuario a esperar una acción que no
existe. Si en una iteración futura se decide cablear la funcionalidad real, ahí sí se agrega
`cursor: pointer` + handler.

### 4. Reutilizar `escaparHtml` para todo texto interpolado
Los nombres (`NOMBRE_MANUAL`, `NOMBRE_MODULO`, `NOMBRE_AYUDA`) vienen de datos de usuario/config
y ya se escapan hoy con `escaparHtml()` antes de insertarse en el HTML armado a mano. Se
mantiene ese mismo helper para todo el texto nuevo (nombre en la tarjeta de continuación,
iniciales del avatar, etc.), sin introducir una librería de templating nueva.

### 5. Iniciales del avatar por manual
Regla simple y determinística: si `NOMBRE_MANUAL` tiene 2+ palabras, iniciales = primera letra
de las primeras dos palabras en mayúscula (ej. "E2E Alcance Empresa" → "EA"); si es una sola
palabra, las primeras dos letras en mayúscula (ej. "Funeraria" → "FU"). Se calcula en JS, sin
persistir nada nuevo.

### 6. Atributos `data-*` estables para testing, independientes de las clases visuales
`playwright/specs/mis_manuales.spec.js` ya tiene specs que dependen de clases CSS actuales
(`.card`, `li.list-group-item`, `.badge`, `.progress-bar.bg-success`) para verificar nombre de
manual/módulo, badge de estado por ayuda y ancho de la barra de progreso. Como el rediseño
cambia esas clases, se agregan atributos `data-*` estables sobre los elementos que los tests
necesitan ubicar (ej. `data-manual="<NOMBRE_MANUAL>"` en la card de manual, `data-ayuda="<NOMBRE_AYUDA>"`
en cada fila de ayuda, `data-estado-badge` en el badge, `data-barra-progreso-modulo`/
`data-barra-progreso-manual` en las barras), para que los tests dejen de depender de clases de
estilo y no se rompan en un futuro ajuste visual. Los tests existentes se actualizan para usar
estos atributos en vez de las clases Bootstrap actuales.

### 7. Cards de manual colapsables (agregado tras revisión visual del desarrollador)
Cada card de manual (`.mm-manual-card`) es colapsable: un click en su header
(`.mm-manual-header`) alterna la clase `mm-colapsado` sobre la card vía un handler delegado
en `#htmlMisManuales` (registrado una vez, sobrevive a los re-renders de `.html()` porque
delega sobre el contenedor, no sobre el contenido reemplazado). `mm-colapsado` oculta
`.card-body` por CSS y rota un chevron (`▾`) en el header. Un manual con `porcentaje === 100`
arranca con esa clase ya puesta al renderizar (colapsado por defecto), evitando que los
manuales completos ocupen espacio de pantalla; uno pendiente arranca expandido. A diferencia
de los elementos "de acción" (Decisión 3), este toggle SÍ es interactividad real (no
simulada) — por eso `cursor: pointer` en el header es intencional acá y no contradice esa
decisión.

### 8. Ajuste de estilos tras leer el mockup real (`JKmate Manuales.dc.html`)
La primera pasada de estilos (Decisiones 1-7) se hizo sin poder ver el mockup real de Claude
Design — el desarrollador reportó que el resultado "se veía viejo" comparado con él. Se importó
el proyecto (`claude.ai/design/p/69bbd798-...`) vía el MCP de Claude Design y se leyó
`JKmate Manuales.dc.html` directamente para corregir la brecha visual, manteniendo intactos los
datos/comportamiento ya especificados (nombres mostrados, `data-*` de testing, ausencia de
acciones reales). Cambios de estilo aplicados a partir del mockup:
- Tarjeta "Seguí por acá" pasa de fondo celeste claro a fondo azul marino (`#16233f`), como en
  el mockup — no celeste como en la Decisión 3 original.
- Anillo de progreso más grande (116px/88px en vez de 100px/74px) y con un sub-label
  "completado" debajo del porcentaje.
- Tally de progreso general: cuadrado de color + número grande (22px/800) + label, en vez de
  número chico apilado sobre el label.
- Filtros visuales pasan de píldoras redondeadas separadas a un control segmentado con bordes
  internos y el activo en azul marino (no azul `#2563eb`).
- Avatares de manual e íconos de ayuda pendiente pasan de gris/celeste neutro a variantes con
  tinte de color según estado (azul para pendiente, verde para completado) — incluye recolorear
  el badge "Pendiente" de gris a celeste con texto azul, siguiendo el mockup.
- Filas de ayuda dejan de ser un `<li>` de lista Bootstrap plana y pasan a ser cards individuales
  con borde y acento de color a la izquierda (azul/verde según estado), como en el mockup.
- El mockup no tiene barra de progreso a nivel módulo (solo nombre + label "X de Y" + línea
  divisoria) — se mantiene una barra fina (3px) en ese nivel únicamente para no romper el
  atributo `data-barra-progreso-modulo` ya comprometido en la Decisión 6 y en
  `playwright/specs/mis_manuales.spec.js`, pero se la baja de jerarquía visual (línea fina, no
  bloque grueso) para acercarse al espíritu minimalista del mockup.
- El chrome de plataforma del mockup (barra superior "JKmate" y sidebar) se descarta, como ya
  establecían los Non-Goals — no es parte de este formulario.

### 9. Animación suave de expandir/colapsar (agregado tras revisión del desarrollador)
El toggle inicial (Decisión 7) alternaba `display:none` solo por CSS (clase `mm-colapsado`),
lo que hacía que el contenido apareciera/desapareciera de golpe. Se reemplaza por
`jQuery.slideToggle(200)` sobre `.mm-manual-body` (con `.stop(true, true)` antes para evitar que
clicks rápidos encolen animaciones), manteniendo la clase `mm-colapsado` en paralelo solo para
rotar el chevron. El estado colapsado inicial (manual completo) ahora se fija con
`style="display:none"` inline en el render en vez de depender de una regla CSS, para que
`slideToggle` arranque desde el estado correcto la primera vez que se hace click.

## Risks / Trade-offs

- [Riesgo] Los filtros/botones visuales sin acción pueden generar tickets de soporte de
  usuarios que esperan que hagan algo → [Mitigación] no darles `cursor: pointer` ni hover
  (Decisión 3), dejando claro visualmente que son solo indicadores.
- [Riesgo] `armarHtml*` crece en tamaño dentro de un único archivo `.js` → [Mitigación] se
  acepta como trade-off: es el mismo patrón que ya usa el formulario (plantillas por
  concatenación de strings), no se introduce un motor de templates nuevo solo para esta
  pantalla.
- [Riesgo] Cálculo de `overallPct` como promedio simple de `PORC_MANUAL` puede diferir de un
  cálculo ponderado por cantidad de ayudas por manual → [Mitigación] aceptable para este
  alcance visual; si en el futuro se pide que el anillo pondere por ayudas totales, es un
  cambio de criterio de negocio fuera de este change (visual-only).

## Migration Plan

Sin migración de datos. Pasos de despliegue:
1. Editar directamente `eventos/1125813953-FORM_SCRIPTS.js` (evento ya existente, no requiere
   `crear_evento_*`).
2. Si algún ajuste de `RESPONSIVE`/propiedades del control `htmlMisManuales` resultara
   necesario (no previsto), usar `modificar_control` y luego `compilar_y_previsualizar`.
3. Aun sin cambios estructurales, correr `compilar_y_previsualizar` al final para forzar que
   `form.html` sirva la versión más reciente del JS (ver nota de la skill `add_event.md`/
   convención del formulario).
4. Verificar visualmente con `capturar_vista_previa_formulario` contra los casos: usuario con
   manuales pendientes y completados mixtos, usuario con todo completo (sin tarjeta "Seguí por
   acá"), usuario sin manuales asignados (mensaje vacío actual).
Rollback: revertir el contenido de `eventos/1125813953-FORM_SCRIPTS.js` al estado anterior (sin
cambios de BD ni de control, el rollback es solo de código de evento).
