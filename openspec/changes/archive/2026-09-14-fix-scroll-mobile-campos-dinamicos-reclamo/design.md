## Context

`FRAMEFORMGEN_cargarItemsFormulario` es una función global del core de JK3 (no vive en los `eventos/`
de este formulario ni está documentada en `skills/`), invocada desde `mostrarOpcionesCatMensaje`
cuando la categoría seleccionada tiene `MACRO_FORMULARIO`. No hay visibilidad de si popula su
contenedor de forma síncrona o si hace su propio llamado async internamente antes de insertar los
campos — no se puede inspeccionar su código desde este repo, y la consulta al manual de JakeMate
para confirmarlo devolvió error 502 (no descartado, solo no disponible en este momento). Ver
proposal.md - Why.

**Corrección post-implementación**: la primera versión de este design asumía que el contenedor real
era `#formulariogen`, por ser el selector que ya usaba el propio `mostrarOpcionesCatMensaje` en un
`$("#formulariogen").show("")` preexistente. Validación en un navegador real (consola,
`document.getElementById('formulariogen')`) confirmó que ese ID **no existe en el DOM** — es
vestigial, y ese `.show()` siempre fue un no-op. El contenedor real que `mostrarOpcionesCatMensaje`
efectivamente oculta/muestra (`$("#info_reclamos").hide()/.show()`) y donde terminan renderizados los
campos de `FRAMEFORMGEN_cargarItemsFormulario` es `#info_reclamos`. Las decisiones de abajo quedan
igual; solo cambia el selector.

## Goals / Non-Goals

**Goals:**
- Decidir un mecanismo de disparo del scroll que funcione sin depender de si
  `FRAMEFORMGEN_cargarItemsFormulario` es síncrona o asíncrona internamente.
- Acotar el cambio al evento existente `mostrarOpcionesCatMensaje`, sin tocar el core.

**Non-Goals:**
- No se busca modificar o envolver `FRAMEFORMGEN_cargarItemsFormulario` en sí.
- No se aplica el mismo tratamiento a otros contenedores dinámicos del formulario (`#asistente`)
  fuera del alcance descrito en el proposal.

## Decisions

**Mecanismo de disparo: `MutationObserver` sobre `#info_reclamos`, no `setTimeout` fijo.**

Como no hay un callback de "campos ya insertados" expuesto por `FRAMEFORMGEN_cargarItemsFormulario`,
un `setTimeout` fijo (ej. 300ms) sería una apuesta a un tiempo de red/render que puede variar. En su
lugar, justo antes de invocar `FRAMEFORMGEN_cargarItemsFormulario`, se instala un `MutationObserver`
sobre `document.getElementById('info_reclamos')` que dispara el scroll suave la primera vez que
detecta hijos agregados en su subtree, y se desconecta a sí mismo inmediatamente después (una sola
ejecución por apertura de formulario dinámico). Esto es correcto tanto si el renderizado es síncrono
(el observer igual captura la mutación en el mismo tick) como si es asíncrono.

**Detección de mobile: mismo breakpoint responsive que ya usa el formulario (Bootstrap `col-md-*`),
vía `window.matchMedia`, no `navigator.userAgent`.** Consistente con la regla del proyecto de que el
layout se controla por clases Bootstrap (`RESPONSIVE`), no por detección de dispositivo — se
reutiliza el mismo corte (`md`, 768px) para decidir si corresponde el scroll automático.

## Risks / Trade-offs

- [Riesgo] Si `FRAMEFORMGEN_cargarItemsFormulario` reemplaza el contenido de `#info_reclamos` en
  varios pasos (ej. limpia y vuelve a poblar más de una vez) el observer podría disparar el scroll
  en una mutación intermedia antes de que estén todos los campos → Mitigación: validar
  empíricamente contra el formulario compilado (`compilar_y_previsualizar` + vista previa,
  seleccionando una subcategoría con `MACRO_FORMULARIO` real) antes de dar la tarea por cerrada; si
  se observa ese patrón, ajustar a un pequeño debounce dentro del propio callback del observer en
  vez de descartar el enfoque.
- [Riesgo] Otra subcategoría con `MACRO_FORMULARIO` puede abrirse sin recargar la página (el usuario
  vuelve atrás y elige otra) → Mitigación: el observer se crea de nuevo en cada llamada a
  `mostrarOpcionesCatMensaje`, no es un listener global persistente, así que no se acumulan
  observers de aperturas anteriores.
