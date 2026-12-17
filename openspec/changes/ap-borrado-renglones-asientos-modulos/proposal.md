**Tarea JKmate:** #7316 -- Asientos Modulos: eliminar un renglon y guardar no lo borra
**Ticket JKmate:** #73822 -- Reporte para DIOT Infor de Comproba Y Traslado IVA

# Proposal

## Why

En `abm/asientos_modulos`, eliminar un renglón del asiento y guardar no lo borra: la grilla lo marca como eliminado,
el guardado responde "Registro modificado correctamente" y el renglón sigue en `DET_ASIENTOS_MODULOS`. Se encontró al
probar el change `ap-ticket-73822-centro-costo-al-cambiar-cuenta` (asiento 1332101, ítems 31 y 311, el 17/12/2026).
Pasa con o sin distribución de centros de costo y también en una página recién cargada, así que no lo causa ese change.
El usuario cree haber corregido el asiento y queda con renglones de más.

## What Changes

- Diagnosticar primero, sin cambiar nada, por qué el guardado no borra los renglones marcados con `_ESTADO_ 3` en
  `CONTROL_FORM_5541` (tabla asociada `DET_ASIENTOS_MODULOS`): qué viaja en `#GRID_DATA_5540`, cómo arma la
  plataforma el borrado y si otra grilla con tabla asociada sí borra.
- Si la causa es del formulario (claves de la grilla, columna `COD_CUENTA`, eventos), corregirla en el formulario.
- Si la causa es de la plataforma JK3, no se parchea por JS: se documenta y se reporta al equipo de plataforma, y el
  change queda en diagnóstico y reporte. Lo decide el desarrollador con el diagnóstico.
- Verificar que al borrar un renglón distribuido desaparecen sus imputaciones (`IMPUTACIONES_DET_MOD`, borrado en
  cascada) y los demás renglones conservan la suya (ex task 3.3, segunda parte, del change del ticket 73822).

## Capabilities

### New Capabilities

- `asientos_modulos/eliminacion-renglones-asiento`: borrar renglones de un asiento de módulo desde la grilla y que
  el guardado los quite de la base junto con su distribución, sin tocar los demás.

### Modified Capabilities

(ninguna)

## Impact

- Formulario `abm/asientos_modulos` (1111111530): grilla `CONTROL_FORM_5541` y, según el diagnóstico, sus columnas
  o eventos.
- Tablas `DET_ASIENTOS_MODULOS` e `IMPUTACIONES_DET_MOD` (FK `FK_IMPUTACIONES_DET_MOD3`, `ON DELETE CASCADE`): solo
  lectura para verificar; no se prevén scripts de BD.
- Si la causa es de plataforma: un reporte al equipo de plataforma; el arreglo queda fuera de este repo.
