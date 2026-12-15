**Tarea JKmate:** #6647 — misTareas: corregir stacking de modales anidados y refrescar grilla tras cambios

## Why

En `abm/misTareas`, el apilamiento visual entre `#modal-detalle-tarea`, sus sub-modales
(adjuntos, edición de descripción, derivar, agenda) y `modal-tareas-columna` se resuelve hoy con
reglas de z-index en CSS. Ese mecanismo es frágil: el orden de apertura real de los modales no
siempre coincide con el z-index fijado a mano, y algunos sub-modales terminan tapados detrás de
otro modal. Además, agregar un adjunto o editar un dato de la tarea desde el detalle (o sus
sub-modales) no refresca el tablero/grilla — el usuario tiene que refrescar la página a mano para
ver el cambio reflejado.

## What Changes

- Reemplazar el stacking manual por z-index CSS de los modales de `abm/misTareas` por el stacking
  nativo de Bootstrap modal (orden de apertura/anidación en el DOM/backdrop), eliminando las reglas
  de z-index custom que resuelven hoy ese orden.
- Agregar el requisito explícito de que `modal-tareas-columna` se mantenga como el modal de nivel
  más bajo del conjunto (por debajo de `#modal-detalle-tarea` cuando ambos están abiertos),
  formalizando un orden que hoy no está cubierto por ningún spec existente.
- Disparar el refresco automático del tablero/grilla (reutilizando `recargarTareas()`, ya usada por
  el refresco manual y periódico) al agregar un adjunto desde `#modal-adjuntar-archivos-tarea`, y al
  editar cualquier dato de la tarea desde el detalle o sus sub-modales, tras un guardado exitoso.

## Capabilities

### New Capabilities

(ninguna — este change solo modifica comportamiento de capabilities ya existentes)

### Modified Capabilities

- `misTareas/zindex-modales-detalle-tarea`: agrega el requisito de orden entre `modal-tareas-columna`
  y `#modal-detalle-tarea` (el primero debe quedar siempre por debajo del segundo cuando ambos están
  activos), y dejará de depender de z-index CSS como mecanismo — el orden surge del anidamiento real
  de apertura.
- `misTareas/actualizacion-automatica-listado`: agrega el disparo de `recargarTareas()` tras un alta
  de adjunto exitosa (`#modal-adjuntar-archivos-tarea`) y tras una edición exitosa de un dato de la
  tarea desde el detalle o sus sub-modales, además de los disparadores ya existentes (botón manual y
  polling de 5 minutos).

## Impact

- Código/formulario afectado: `JK3-ADA/Forms/170421183-misTareas/` — eventos de apertura de
  `#modal-detalle-tarea`, `#modal-adjuntar-archivos-tarea`, `#modal-editar-desc`, `#modal-derivar`,
  `#modal-agenda-tarea` y `modal-tareas-columna` (carpeta `eventos/`), más las reglas de CSS que
  hoy fijan z-index para estos modales.
- Tools MCP: cambios de estructura (si corresponde reordenar markup/propiedades de los modales) vía
  `modificar_control`; el resto es edición de JS de eventos ya existentes (editable directo en
  `eventos/*.js` según `AGENTS.md`), seguido de `compilar_y_previsualizar` obligatorio.
- Cambios de BD: sin cambios de esquema — no hay DDL ni INSERT involucrados en este change.
- Dependencias nuevas: ninguna — reutiliza `recargarTareas()` y el webservice
  `GET_ASIGNACION_DESARROLLADORES` ya declarados en `dependencias/dependencias.json`.
