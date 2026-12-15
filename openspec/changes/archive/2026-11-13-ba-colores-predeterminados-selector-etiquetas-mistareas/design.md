## Context

Formulario `170421183-misTareas`. El change previo `ba-etiquetas-color-hex-picker` (archivado,
`openspec/changes/archive/2026-11-13-ba-etiquetas-color-hex-picker`) quitó 7 círculos de color
predefinidos de `SELECTOR_COLOR_ETIQUETA` y los reemplazó por un picker hex libre (popover de
Bootstrap, canvas sat/luz + barra de hue). Esta tarea no revierte esa decisión: reintroduce círculos
predeterminados como atajo, pero conservando el mecanismo de hex libre como única fuente de verdad
del color guardado (ver proposal.md § Why).

El handler de click para `.circulo-color-etiqueta` ya existe en
`eventos/170421183-FORM_SCRIPTS.js` (delegado vía `$(document).on('click', '#SELECTOR_COLOR_ETIQUETA
.circulo-color-etiqueta', ...)`, línea ~3492) — quedó del diseño original con 7 colores y hoy no
tiene ningún elemento `.circulo-color-etiqueta` en el markup para dispararlo. Este change reutiliza
ese handler sin reescribirlo: solo agrega el markup (`modificar_control` sobre el HTMLBOX) con los 8
`data-color` nuevos.

`SELECTOR_COLOR_ETIQUETA` es un HTMLBOX (tipo de control 29) y no admite eventos propios del VFS —
el click de los círculos se maneja por delegación jQuery en `FORM_SCRIPTS.js`, no vía
`crear_evento_control` (mismo patrón ya documentado en el comentario de esa línea).

## Goals / Non-Goals

**Goals:**
- Agregar 8 círculos de color fijo como atajo visual sobre el mismo mecanismo de hex libre.
- Mantener exclusividad de selección: "sin color", un círculo predeterminado y la paleta libre son
  mutuamente excluyentes (seleccionar uno limpia la selección visual de los otros dos).

**Non-Goals:**
- No se reintroduce el mecanismo anterior de clases CSS `badge-<color>`/`text-<color>` — los 8
  círculos predeterminados siguen pintándose y guardándose como hex, igual que la paleta libre.
- No se migra dato histórico ni se toca ningún otro formulario.
- No se definen los 8 valores hex exactos en la spec (a elección del desarrollador); si el
  desarrollador no tiene preferencia, se usan los mismos 7 valores que tenía el selector anterior al
  change `ba-etiquetas-color-hex-picker` más uno adicional, tomados de `plantilla.css`
  (`.badge-<color>`) para mantener continuidad visual con el resto del sistema.

## Decisions

### 1. Reutilizar el handler delegado existente, solo agregar markup
**Decisión**: el click handler de `.circulo-color-etiqueta` ya presente en `FORM_SCRIPTS.js` queda
tal cual; el único cambio de JS es que, al clickear un círculo predeterminado o la paleta libre, hay
que limpiar explícitamente la selección visual de los otros dos (hoy el handler de paleta y el de
"sin color" ya se limpian entre sí — ver `limpiarFormularioEtiqueta()` línea 3391-3393 y el handler
de confirmación de paleta línea 3627 — falta agregar la limpieza simétrica desde el handler de
`.circulo-color-etiqueta` hacia `#BTN_PALETA_ETIQUETA`, que ya existe en el código actual).
**Alternativa descartada**: reescribir el flujo de selección como una máquina de estados explícita
(ej. una sola función `seleccionarColorEtiqueta(origen, hex)`) — más claro en abstracto, pero
reemplaza código ya probado de los otros dos orígenes sin necesidad; innecesario para el alcance de
esta tarea.

### 2. Estructura de los 8 círculos: mismo patrón HTML que el círculo "sin color"
**Decisión**: cada círculo predeterminado es un `<div class="circulo-color-etiqueta"
data-color="#rrggbb" style="background-color:#rrggbb"></div>` dentro de `SELECTOR_COLOR_ETIQUETA`,
entre `.circulo-sin-color` y `#BTN_PALETA_ETIQUETA`, agregado con `modificar_control` sobre el
HTMLBOX existente (no se crea un control nuevo).
**Alternativa descartada**: armar los 8 círculos dinámicamente por JS a partir de un array de hex en
vez de markup fijo — no aporta nada (los colores son fijos, no vienen de datos), y el patrón ya
establecido para "sin color" es markup estático en el HTMLBOX.

## Risks / Trade-offs

- **[Riesgo] Falta de limpieza simétrica entre los 3 orígenes de selección (predeterminado / paleta
  / sin color) deja estados visuales inconsistentes** (ej. un círculo predeterminado y el ícono de
  paleta ambos con clase `seleccionado` a la vez) → Mitigación: tasks.md incluye explícitamente
  limpiar los otros dos orígenes en cada uno de los 3 handlers, no solo agregar el nuevo.
- **[Riesgo] HTMLBOX no se regenera visualmente hasta compilar** → Mitigación: protocolo obligatorio
  `compilar_y_previsualizar` tras el `modificar_control`, con relectura fresca de
  `SELECTOR_COLOR_ETIQUETA` en `form.json`/`form.html`.

## Migration Plan

Sin cambios de esquema ni datos. Un solo formulario, un solo control (`modificar_control` sobre
`SELECTOR_COLOR_ETIQUETA`) más ajustes acotados en `FORM_SCRIPTS.js`. Despliegue:
`compilar_y_previsualizar` tras el cambio estructural; sin rollback más allá de revertir el control
y el `.js` si algo queda mal.
