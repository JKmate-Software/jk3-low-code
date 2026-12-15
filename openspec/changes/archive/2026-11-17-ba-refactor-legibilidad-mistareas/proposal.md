**Tarea JKmate:** #6817 -- Refactor de legibilidad y malas prácticas en misTareas (etiquetas y naming abreviado)

## Why

El JS de eventos del formulario `misTareas` (170421183) acumuló deuda de legibilidad a lo
largo de su evolución: nombres de función que quedaron desactualizados tras una migración de
datos, un sufijo abreviado sin documentar repetido en decenas de identificadores, uso extendido
de `var`, estado global implícito vía `window.*` y restos de `console.log` de debug. Nada de
esto afecta el comportamiento actual, pero dificulta mantener y extender el formulario.

## What Changes

- Renombrar las 4 funciones de etiquetas que todavía dicen "Personal/Personales" (herencia de
  cuando el catálogo era por-usuario) para reflejar que hoy es un catálogo GLOBAL:
  `listarEtiquetasPersonales` → `listarEtiquetas`, `renderizarEtiquetasPersonales` →
  `renderizarEtiquetas`, `crearEtiquetaPersonal` → `crearEtiqueta`, `eliminarEtiquetaPersonal` →
  `eliminarEtiqueta`, actualizando todos los call-sites.
- Investigar qué representa el sufijo `AEA` (hipótesis: modal de Alta/Edición de
  Asignación/tarea) y renombrar las variables e IDs de control que lo usan a nombres
  autoexplicativos en español, sin abreviar.
- Reemplazar `var` por `let`/`const` en todo el formulario, documentando con un comentario corto
  cualquier caso puntual donde deba mantenerse `var`.
- Revisar cada asignación a `window.*` usada como estado global implícito (ej.
  `window.kanbanPaginacion`, `window.kanbanObservers`) y, donde no haga falta ese alcance
  global, moverla a una variable de módulo/scope normal; donde sí haga falta, dejarlo explícito
  y documentado.
- Eliminar los `console.log` de debug detectados (sin tocar los `console.error` de manejo de
  errores real).
- Relevar el resto de `eventos/*.js` del formulario buscando el mismo tipo de problemas
  (abreviaturas, `var`, globales implícitas, debug logging) y corregirlos con el mismo criterio.
- Entregar, como comentario en la tarea JKmate #6817, la lista de malas prácticas relevadas en
  el formulario completo, antes de tocar código, para que el reportante (YLUDUENA) confirme el
  alcance final.

Cero cambios de comportamiento observable: es un refactor de mantenibilidad puro, sin impacto en
UI, datos ni contratos de webservice. Por eso este change no declara capabilities (`skip_specs:
true` en `.openspec.yaml`) — no hay ningún requisito de comportamiento que cree o modifique.

## Capabilities

### New Capabilities

(ninguna — refactor puro, sin cambios de comportamiento)

### Modified Capabilities

(ninguna — sin cambios de requisitos; ver `skip_specs: true`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/*.js`, en
  particular `170421183-FORM_SCRIPTS.js` (las 4 funciones de etiquetas, ~170 usos de `var`,
  estado `window.*`, 2 `console.log`), `170421183-170772678-BTN_CREAR_ETIQUETA_CLICK.js`
  (call-sites de las funciones renombradas), `170421183-17042437-CONTROL_FORM_17042437_CLICK.js`
  (3 `console.log`), y el resto de `eventos/*.js` a relevar.
- **Tools MCP**: ninguna de estructura (`crear_control`/`modificar_control`/etc.) — todo el
  cambio es edición directa de JS de eventos ya existentes. Sí corresponde correr
  `compilar_y_previsualizar` después de cada tanda de cambios, como exige el protocolo del
  repo.
- **Cambios de BD**: sin cambios de esquema. Los nombres de columnas/parámetros de BD y de los
  stored procedures (`COD_ETIQUETAS_PERSONALES`, `PROC_LIST_ETIQUETAS_TAREAS`,
  `PROC_INS_ETIQUETA_TAREAS`, `PROC_DEL_ETIQUETA_TAREAS`) quedan fuera de alcance — si hiciera
  falta renombrarlos, es un change de BD aparte.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json` — no
  se agrega ningún webservice/browser/reporte nuevo.
- **Restricción dura**: ninguna llamada a `WebserviceJKMT.Ejecutar(proc, params, onExito,
  onError)` se reemplaza por `try/catch` ni por `async/await`/promesas.
