Tarea JKmate: FLEHMANN, prioridad 3, 2hs estimadas, sin ticket de cliente asociado (pedido interno).

## Why

El botón "Limpiar" de `abm/misTicketsInterno` deja el combo "Ordenar por" en "Más tiempo sin
movimiento primero" en vez del default vigente "Última actualización más reciente" (quedó
desactualizado cuando ese default cambió el 2026-10-22). Además, "Limpiar" está ubicado lejos de
"Más filtros" (agrupado con el switch Abiertos/Cerrados), "Más filtros" no indica si el panel está
abierto o cerrado, y "Ordenar por" solo es visible cuando ese panel está desplegado, pese a no ser
un filtro oculto (ya no cuenta como tal en `obtenerCantidadFiltrosOcultosActivos()`).

## What Changes

- `BTN_LIMPIAR_CLICK` (evento ya existente) deja de resetear "Ordenar por" a value `5` ("Más tiempo
  sin movimiento primero") y lo resetea a value `6` ("Última actualización más reciente"), igual que
  el default de carga inicial.
- `BTN_LIMPIAR` se reubica (tool `mover_control`) para ser hijo directo del contenedor de filtros
  (`17042222`), al lado o debajo de `btn-mas-filtros`, en vez de hijo del contenedor "badges"
  (`CONTROL_FORM_17042223`) junto al switch Abiertos/Cerrados.
- `CONTROL_FORM_1704278` ("Ordenar por") se reubica (tool `mover_control`) para ser hijo directo del
  contenedor de filtros (`17042222`), fuera de `panel-mas-filtros`, quedando siempre visible.
- El label de `btn-mas-filtros` (evento `FORM_SCRIPTS`, función `actualizarBotonMasFiltros`) pasa a
  reflejar también si el panel está abierto o cerrado ("Más filtros" / "Ocultar filtros"), además de
  la cantidad de filtros ocultos activos que ya mostraba.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `mis_tickets_interno/panel-mas-filtros`: cambia qué controles agrupa el panel colapsable (sale
  "Ordenar por"), el comportamiento de "Limpiar" sobre "Ordenar por", y el label de "Más filtros"
  según su estado abierto/cerrado.

## Impact

- Código/formulario: `JK3-ADA/Forms/170421179-misTicketsInterno/` (`abm/misTicketsInterno`).
  - `eventos/170421179-17042224-BTN_LIMPIAR_CLICK.js`: edición directa del evento existente (corrige
    el value de reset de "Ordenar por" y el comentario desactualizado).
  - `eventos/170421179-FORM_SCRIPTS.js`: edición directa del evento existente (`actualizarBotonMasFiltros`
    y su disparo ante `shown.bs.collapse`/`hidden.bs.collapse` de `#panel-mas-filtros`).
- Tools MCP de estructura: `mover_control` sobre `BTN_LIMPIAR` (17042224, nuevo padre `17042222`) y
  sobre `CONTROL_FORM_1704278` (nuevo padre `17042222`, sale de `panel-mas-filtros`/170772604).
  Requiere `compilar_y_previsualizar` después de aplicarlos.
- Base de datos: sin cambios de esquema (no hay script en `db-scripts/`).
- Dependencias (`dependencias/dependencias.json`): sin cambios, no se agrega ningún webservice/
  browser/reporte nuevo.
