**Tarea JKmate:** #6594 -- Corregir z-index: #modal-adjunto-tarea y #modal-adjuntar-archivos-tarea detrás de #modal-detalle-tarea en abm/misTareas

## Why

En `abm/misTareas`, `#modal-detalle-tarea` tiene z-index 1065 fijado explícitamente (change
`ba-fix-zindex-modal-agregar-tarea`, ya archivado). Varios de los modales que se abren desde
*dentro* de `#modal-detalle-tarea` no tienen z-index propio, así que por orden natural del DOM
quedan tapados detrás de él en vez de mostrarse por encima: la tarea #6594 reportó el caso de
`#modal-adjunto-tarea` y `#modal-adjuntar-archivos-tarea`, y el desarrollador asignado (BAUTISTAR)
pidió ampliar el alcance a `#modal-elim-adjunto` y, en general, a todo modal que se abra desde el
detalle de la tarea, para no tener que resolver este mismo bug modal por modal en tareas sueltas.

## What Changes

- Agregar z-index explícito (por encima de 1065, respetando apilamiento cuando un modal se abre
  arriba de otro) a los modales de `abm/misTareas` que se abren desde dentro de
  `#modal-detalle-tarea` y hoy no tienen z-index propio:
  - `#modal-adjunto-tarea` (ver adjunto del ticket)
  - `#modal-elim-adjunto` (confirmar borrado de adjunto, anidado sobre `#modal-adjunto-tarea`)
  - `#modal-adjuntar-archivos-tarea` (agregar adjunto, ya cubierto por la tarea original)
  - `#modal-editar-desc` (editar descripción)
  - `#modal-derivar` (derivar a otro desarrollador)
  - `#modal-agenda-tarea` (agendar/planificar)
- No se modifica el z-index ya resuelto de `#modal-tareas-columna` (1055), `#modal-detalle-tarea`
  (1065) ni `#modal-agregar-tarea` (1075).
- `#modal-iniciar`, `#modal-detener` y `#modal-asignar-ticket` quedan fuera de este change: no se
  encontró evidencia en `form.html` de que se abran desde dentro de `#modal-detalle-tarea` (sus
  botones "Iniciar"/"Detener" están dentro de esos mismos modales, no son el trigger que los abre).
  Si al implementar aparece evidencia de que alguno sí se abre desde el detalle, se agrega al mismo
  alcance (ver `design.md`).

## Capabilities

### New Capabilities
- `misTareas/zindex-modales-detalle-tarea`: ningún modal abierto desde dentro de
  `#modal-detalle-tarea` debe quedar tapado detrás de él.

### Modified Capabilities
(ninguna — las specs existentes `misTareas/zindex-modal-agregar-sobre-detalle` y
`misTareas/modal-adjuntos-detalle-tarea` no cambian su comportamiento, solo se las referencia como
contexto de diseño.)

## Impact

- Código/formulario afectado: `abm/misTareas` (`JK3-ADA/Forms/abm-misTareas/`), bloque `<style>`
  inline (HTMLBOX) en `form.html` (~líneas 1290-1327) donde ya viven las reglas de z-index de
  `#modal-tareas-columna`/`#modal-detalle-tarea`/`#modal-agregar-tarea`.
- Tools MCP: `modificar_control` sobre el HTMLBOX que contiene ese `<style>` + `compilar_y_previsualizar`
  (nunca editar `form.html` a mano). `form.json`/`form.html` son de solo lectura y se regeneran recién
  al compilar.
- Cambios de BD: sin cambios de esquema (no hay DDL ni INSERT involucrados, es un ajuste de CSS
  inline).
- Dependencias nuevas: ninguna (no se toca ningún webservice/browser/reporte).
