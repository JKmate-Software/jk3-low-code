## Context

Ver `proposal.md` (Why) para la motivación completa. Punto de partida técnico, confirmado contra el
estado real del formulario con `obtener_estado_formulario` (`-11185`):

- El modal vive en el control `CONTROL_CALENDARIO_MODAL` (HTMLBOX, propiedad `TEXTO`), dentro de
  `#modalNuevoEvento` → `#formNuevoEvento`. Hoy trae 3 columnas fijas `col-md-4` en una misma `.row`:
  `ddlAgendaPrincipal` (requerido) y dos `<select>` fijos `ddlAsistente1`/`ddlAsistente2`, cada uno
  con una única opción hardcodeada `<option value="">Sin asistente</option>` — las opciones reales
  (agendas disponibles) se completan por JS al abrir el modal, igual que `ddlAgendaPrincipal`.
- El formulario ya tiene los 2 eventos relevantes creados (`FORM_onLoad`, `FORM_SCRIPTS`,
  confirmado por `obtener_estado_formulario`), pero **este checkout local no tiene su código
  proyectado** (`eventos/eventos.json` vacío pese a que ambos eventos existen en base) — no asumir
  el contenido de esos dos archivos a partir de este `design.md`; releerlo en el momento de aplicar
  (ver Riesgos).
- El change previo (`flc-agendaeventotickets`, archivado 2026-09-24) ya resolvió y dejó como
  convención vigente: los procedures de guardado se llaman **una sola vez por operación** (nunca en
  loop desde el JS) mandando un CSV (`P_AGENDAS` para `PROC_CHECK_DISPONIB_AGENDAS`, `P_ASISTENTES`
  para `PROC_INS_EVENTO_ASISTENTES`) — este change no cambia esa convención, solo generaliza cómo se
  arma el CSV en el JS (de 2 combos fijos a N filas dinámicas).
- Confirmado con `jk3-javascript-conventions`: DOM exclusivamente con jQuery (prohibido
  `document.getElementById`/`querySelector`), HTML dinámico con plantillas de marcador
  `[MARCADOR]` + `.replace()`, funciones declaradas en `SCRIPT`/`FORM_SCRIPTS` con nombres camelCase,
  layout por `RESPONSIVE` con clases Bootstrap (nunca estilos en línea).

## Goals / Non-Goals

**Goals:**
- Reemplazar los 2 `<select>` fijos por una lista de filas dinámicas (0..N), agregable de a una con
  un botón y quitable de a una, sin tope numérico artificial nuevo.
- Generalizar la construcción de `P_AGENDAS`/`P_ASISTENTES` y la precarga desde
  `PROC_GET_EVENTO_ASISTENTES` para iterar sobre esas N filas, sin asumir un máximo de 2.
- Mantener la convención de "una sola llamada por procedure batch" ya vigente — este change no la
  reintroduce en loop.

**Non-Goals:**
- No se agrega ninguna validación nueva no pedida por la propuesta (ej. impedir seleccionar la misma
  agenda en dos filas). Si esa validación ya existe hoy sobre `ddlAsistente1`/`ddlAsistente2`, se
  generaliza junto con el resto; si no existe, no se inventa en este change.
- No se cambia `PROC_CHECK_DISPONIB_AGENDAS`, `PROC_INS_EVENTO_ASISTENTES`,
  `PROC_GET_EVENTO_ASISTENTES`, `PROC_GRABAR_EVENTO` ni `PROC_MODIFICAR_EVENTO` — ya aceptan/
  devuelven listas de largo variable.
- No se toca `agendaEvento` (formulario compartido, no relacionado con este modal).

## Decisions

### 1. Filas dinámicas generadas por plantilla JS + jQuery, no N controles JK3 fijos
Se reemplazan `ddlAsistente1`/`ddlAsistente2` (HTML estático dentro de `TEXTO` de
`CONTROL_CALENDARIO_MODAL`) por: un contenedor vacío `<div id="asistentesContainer">` + un botón
`<button type="button" id="btnAgregarAsistente">+ Agregar asistente</button>`, ambos dentro de
`#formNuevoEvento`. Cada fila se inyecta en runtime con una plantilla de marcador:

```js
var TEMPLATE_FILA_ASISTENTE =
  '<div class="row asistente-row mb-2">' +
    '<div class="col-md-10"><select class="form-control ddlAsistenteDinamico">[OPCIONES]</select></div>' +
    '<div class="col-md-2"><button type="button" class="btn btn-outline-danger btn-sm btnQuitarAsistente">Quitar</button></div>' +
  '</div>';
```

`[OPCIONES]` se reemplaza con el mismo HTML de `<option>` ya usado para poblar `ddlAgendaPrincipal`
(cacheado en una variable JS al resolver la lista de agendas, con un `<option value="">Sin
asistente</option>` antepuesto) — no se pide la lista de agendas de nuevo por cada fila.

**Alternativa descartada**: crear N controles JK3 reales (`crear_control` por fila, con
visibilidad condicional). Requiere fijar un máximo de antemano para crear los controles de
antemano, lo cual contradice el requirement ("sin tope numérico fijo bajo") y vuelve a acoplar la UI
a un número arbitrario — exactamente el problema que motiva este change.

### 2. Listener delegado en el contenedor, bindeado una sola vez
Agregar/quitar fila no bindea un handler por fila (se perdería al clonar/remover nodos). Se bindea
una sola vez, en la misma inicialización donde hoy vive el resto del armado del modal
(`FORM_SCRIPTS`):

```js
$('#btnAgregarAsistente').on('click', function () { agregarFilaAsistente(); });
$('#asistentesContainer').on('click', '.btnQuitarAsistente', function () {
  $(this).closest('.asistente-row').remove();
});
```

`agregarFilaAsistente(codAgendaPreseleccionada)` (nombre camelCase, declarada en `FORM_SCRIPTS`)
hace el `.replace('[OPCIONES]', ...)` + `.append(...)` y, si recibe un `codAgendaPreseleccionada`
(precarga en edición), lo setea con `.val(...)` sobre el `<select>` recién agregado.

### 3. Armado de `P_AGENDAS`/`P_ASISTENTES`: iterar filas dinámicas, no leer 2 IDs fijos
Se generaliza la función que hoy lee `$('#ddlAsistente1').val()`/`$('#ddlAsistente2').val()` a:

```js
var agendasAsistentes = [];
$('#asistentesContainer .ddlAsistenteDinamico').each(function () {
  var val = $(this).val();
  if (val) agendasAsistentes.push(val);
});
```

Filas dejadas en "Sin asistente" (`val() === ""`) se descartan igual que antes — no es un caso nuevo,
ya existía con los 2 combos fijos opcionales. El resto del armado del CSV (`P_AGENDAS` = principal +
`agendasAsistentes.join(';')`; `P_ASISTENTES` = pares `COD_AGENDA,COD_USUARIO`, resolviendo
`COD_USUARIO` con el mismo mecanismo que ya usa el código actual para `ddlAsistente1`/`ddlAsistente2`
— a confirmar el atributo exacto de datos del `<option>` al releer el JS real en el momento de
aplicar) no cambia de mecanismo, solo de fuente (N filas en vez de 2 variables).

Sigue habiendo **una sola llamada** a `PROC_CHECK_DISPONIB_AGENDAS` y una sola a
`PROC_INS_EVENTO_ASISTENTES` por guardado, sin importar cuántas filas haya.

### 4. Precarga en edición: una llamada a `agregarFilaAsistente` por registro devuelto
Al editar (`PROC_GET_EVENTO_ASISTENTES`), en vez de asignar los primeros 2 registros a
`ddlAsistente1`/`ddlAsistente2` por posición, se limpia `#asistentesContainer` y se llama a
`agregarFilaAsistente(codAgenda)` una vez por cada fila del resultado que no sea la agenda principal
— sin tope de 2.

### 5. Sin tope numérico artificial nuevo
Se elimina la validación que hoy rechaza expresamente un 4to asistente y no se la reemplaza por
ningún otro número fijo (ni 5, ni 10) — coherente con el requirement modificado ("sin tope numérico
fijo bajo"). El único límite práctico que queda es el tamaño de la lista de agendas disponibles
(finita) y el propio criterio del usuario al usar la UI (scroll dentro del `modal-body`, ya con
`overflow` natural del modal Bootstrap).

**Alternativa descartada**: fijar un cap "razonable" (ej. 10) como límite de UX. Se descarta porque
no fue pedido por la propuesta ni por el desarrollador, y agregar uno no solicitado sería una
decisión de producto que no corresponde tomar en este design — si en el futuro se detecta la
necesidad de un límite, es un change nuevo con su propio requirement.

## Risks / Trade-offs

- **[Riesgo] El checkout local no proyecta el código actual de `FORM_onLoad`/`FORM_SCRIPTS`**
  (`eventos/eventos.json` vacío pese a que ambos eventos existen en base, confirmado con
  `obtener_estado_formulario`) → **Mitigación**: en `tasks.md`, la primera tarea de la sección de
  eventos es releer el código real (vía la tool MCP correspondiente, no asumiendo el contenido de
  este `design.md`) antes de generalizarlo — este documento describe el reemplazo esperado, no una
  transcripción del JS actual.
- **[Riesgo] Los tests de Playwright existentes (`playwright/specs/agendaEventoTickets.spec.js`)
  usan selectores fijos `#ddlAsistente1`/`#ddlAsistente2`** (5 referencias, confirmado) → van a
  romper apenas se compile el modal nuevo → **Mitigación**: se reescriben como parte de este change
  (ver `tasks.md`, sección de testing), usando los nuevos selectores por clase
  (`.ddlAsistenteDinamico`) y el flujo de agregar fila con `#btnAgregarAsistente`.
- **[Riesgo] Filas de asistente sin selección** ("Sin asistente" dejado a medio completar) →
  **Mitigación**: mismo criterio que ya existía con los 2 combos opcionales — se descartan al
  construir el CSV, no se envían como asistente vacío.

## Migration Plan

1. Modal (`modificar_control` sobre `CONTROL_CALENDARIO_MODAL`, propiedad `TEXTO`) y eventos
   (`crear_evento_formulario` sobre `FORM_onLoad`/`FORM_SCRIPTS`, mismo nombre para actualizar en el
   lugar) se cambian juntos, en el mismo lote, antes de compilar — un modal nuevo sin el JS
   generalizado (o viceversa) deja el formulario roto a mitad de camino.
2. `compilar_y_previsualizar` + relectura en frío (`obtener_estado_formulario`, dado que este
   checkout no refleja bien `form.html`/`eventos/` — ver Riesgos) antes de dar por terminada la
   sección de estructura/eventos.
3. Sin cambios de BD ni de dependencias — no hay downtime ni pasos de rollback de datos. Rollback de
   código: volver a escribir el `TEXTO` anterior del control y el código anterior de los 2 eventos
   (ambos disponibles en el historial de este mismo change/`archive/2026-09-24-flc-agendaeventotickets`
   como referencia de "cómo era antes").
