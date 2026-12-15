**Tarea JKmate:** #7034 -- Bug: alerta de inactividad en tarea en curso se reabre cada ~1 min en vez de cada 3hs

## Why

La alerta de inactividad de `170421183-misTareas` (`evaluarInactividadTareaEnCurso`, introducida por
`misTareas/alerta-inactividad-tarea-en-curso`) se disparaba cada ~60 segundos en vez de una única vez
por umbral cruzado: responder "Sí, sigo trabajando" solo liberaba el guard
`tareaConAlertaInactividadAbierta` sin tocar `HORARIO_INICIO` ni ningún otro estado, así que el
siguiente tick de `setInterval` (60000 ms) volvía a cumplir `transcurridoMin > 180` y reabría el
`BSConfirm` de inmediato.

Se implementó un primer fix (registrar la última confirmación por tarea, umbral contado desde ahí en
vez de desde `HORARIO_INICIO`) y se verificó con Playwright, pero al probarlo en la instancia real se
confirmó que el criterio de aceptación real no coincidía con el documentado: la alerta no debía poder
dispararse hasta que transcurrieran 180 minutos **desde que se carga el formulario**, sin importar
cuánto llevaba la tarea `EN_CURSO` antes de esa carga -- no 180 minutos desde `HORARIO_INICIO` (lo
que este proposal y design.md originalmente describían). Corregir esto exigía cambiar la base del
cálculo a algo no cubierto por el análisis original.

## What Changes

- Se invoca la contingencia ya prevista en la versión original de este proposal ("si no es viable
  corregir el comportamiento de forma confiable, evaluar eliminar la funcionalidad completa"): el
  desarrollador decidió eliminar por completo el timer + evento de alerta de inactividad, en vez de
  corregirlo.
- Se elimina todo el código de `misTareas/alerta-inactividad-tarea-en-curso` (constante de umbral,
  estado de timer/confirmaciones, y las funciones que evaluaban y mostraban el `BSConfirm`), sin
  dejar nada comentado.
- Se eliminan los tests de Playwright que cubrían esta capability (el describe completo, 6 casos).
- La capability `misTareas/edicion-manual-horas-tarea` (del mismo feature original #7020) y el
  requirement agregado a `misTareas/visor-historial-horarios-card` **no se tocan** -- son
  independientes de la alerta de inactividad.

## Capabilities

### New Capabilities

(ninguna)

### Removed Capabilities

- `misTareas/alerta-inactividad-tarea-en-curso`: se elimina por completo. El requirement "Alerta de
  confirmación sobre una tarea en curso sin pausar" deja de existir -- la tarea `EN_CURSO` ya no
  dispara ningún `BSConfirm` de inactividad, sin importar cuánto tiempo lleve activa.

## Impact

- **Código/formulario afectado:**
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` -- eliminado el bloque
    completo "ALERTA DE INACTIVIDAD EN TAREA EN CURSO" (constante `UMBRAL_INACTIVIDAD_TAREA_MINUTOS`,
    variables de estado, y las funciones `iniciarTimerInactividad`, `detenerTimerInactividad`,
    `evaluarInactividadTareaEnCurso`, `abrirModalDetenerPorInactividad`, más `debeAlertarInactividad`
    agregada por el fix intermedio).
  - `170421183-FORM_ONLOAD.js` -- eliminada la llamada `iniciarTimerInactividad()`.
  - `170421183-FORM_onUnload.js` -- eliminada la llamada `detenerTimerInactividad()`.
  - `playwright/specs/misTareas.spec.js` -- eliminado el describe `alerta de inactividad de tarea en
    curso (misTareas/alerta-inactividad-tarea-en-curso)` completo.
- **Tools MCP:** ninguna (no había ningún control/columna/evento de estructura asociado a esta
  capability -- era JS puro de eventos ya existentes).
- **Cambios de BD:** sin cambios de esquema.
- **Dependencias:** sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
