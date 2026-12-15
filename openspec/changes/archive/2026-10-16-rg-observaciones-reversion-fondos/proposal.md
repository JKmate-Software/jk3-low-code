**Tarea JKmate:** #6355 -- Guardar observaciones al revertir movimientos de fondos y mostrarlas en consultas (Tepic)
**Ticket JKmate:** #72579 -- Reversión de cheques

## Why

Al revertir un movimiento de fondos en `abm/RevertirMovimientosFondos`, el usuario puede escribir una
observación en `txtObservaciones`, pero se pierde: el JS solo la envía con el precompilador
`PRJ_MEXICO` y el SP `PROC_SET_REVERTIR_MOV_FONDO_JK3` recibe `POBSERVACIONES` sin usarlo. Por eso
el cheque reinsertado al anular queda siempre con el texto fijo "Reinsertado al Revertir" y no queda
registro del motivo de la reversión, ni en el movimiento ni en las consultas. Tepic (cliente del
ticket #72579) necesita dejar asentado y consultar ese motivo.

## What Changes

- `PROC_SET_REVERTIR_MOV_FONDO_JK3` (misma firma) graba `POBSERVACIONES`:
  - en `MOVIMIENTOS_FONDOS.OBSERVACIONES` del movimiento de reversión (con y sin talonario);
  - en `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` cuando se tilda "Anular cheque";
  - en `CHEQUES.OBSERVACIONES` del cheque reinsertado: `<observación previa> - <texto del usuario>`
    (o solo el texto si no tenía), en lugar de "Reinsertado al Revertir".
  - Sin observación (NULL o vacía), el comportamiento queda idéntico al actual.
- `abm/RevertirMovimientosFondos`: `revertirMovimientoFondo()` envía `POBSERVACIONES` en cualquier
  instalación; con `PRJ_MEXICO` se sigue exigiendo el motivo de cancelación SAT.
- `PROC_GET_MOV_FONDOS_X_CODIGO` y `PROC_MOVIMIENTOS_REVERSION` agregan el campo de salida
  `OBSERVACIONES`.
- `abm/ver_movimientos_fondos`: nuevo campo de solo lectura "Observaciones" en "Resultados de
  Búsqueda".
- `abm/consultas_reversiones`: nueva columna "Observaciones" en la grilla `grillita`.
- Script idempotente para crear las columnas `OBSERVACIONES` en `MOVIMIENTOS_FONDOS` y
  `SEMI_MOVIMIENTOS_FONDOS` si faltan (ya existen en DESARROLLO; hace falta para la base de Tepic).

Fuera de alcance: hacer obligatoria la observación; mostrarla en reportes impresos (comprobante de
reversión, recibos); corregir el pasaje de parámetros de `PROC_SET_REVERTIR_MOV_FONDO` hacia
`PROC_SET_REVERTIR_MOV_FONDO_JK3`; los formularios legados `WFormRevertirMovimientosFondos.aspx` y
`abm/no_usar_revertir_movimientos_fondos`.

## Capabilities

### New Capabilities

- `RevertirMovimientosFondos/observaciones-reversion`: la observación escrita al revertir se envía
  siempre y queda grabada en el movimiento de reversión, en el semi-movimiento y en el cheque
  reinsertado.
- `ver_movimientos_fondos/observaciones-movimiento`: el formulario muestra la observación del
  movimiento consultado.
- `consultas_reversiones/observaciones-listado-reversiones`: la grilla de reversiones muestra la
  observación de cada reversión (capability nueva dentro del dominio existente
  `consultas_reversiones`; no cambia requisitos de `filtro-usuario-sucursal-opcional`,
  `imprimir-reversion-seleccionada` ni `ver-movimiento-original`).

### Modified Capabilities

(ninguna)

## Impact

**Formularios / código**

- `JK3-ADA/Forms/1111210262-RevertirMovimientosFondos/eventos/1111210262-FORM_SCRIPTS.js`
  (función `revertirMovimientoFondo`).
- `abm/ver_movimientos_fondos` (100841265), evento `FORM_SCRIPTS` (función
  `cargarMovimientoFondo`). No está montado en esta instancia: hay que tomarlo con
  `tomar_formulario_inspeccion`.
- `abm/consultas_reversiones` (111741693), evento `CONTROL_FORM_1117412096_CLICK` (botón
  `btnConsultar`). No está montado en esta instancia.

**Tools MCP para el cambio estructural**

- `crear_control` del campo `OBSERVACIONES_RESULT` (tipo 6) dentro de `CONTROL_FORM_100843955`
  (`ver_movimientos_fondos`).
- `agregar_columna_grilla` de `OBSERVACIONES` en `grillita` (1117412098, `consultas_reversiones`).
- `compilar_y_previsualizar` de los tres formularios.

**Base de datos** (scripts en `db-scripts/<Formulario>/pendientes/`)

- `RevertirMovimientosFondos/pendientes/01_add_observaciones_movimientos_fondos.sql`: columnas
  `OBSERVACIONES T_TEXTO`, solo si faltan (sin efecto en DESARROLLO).
- `RevertirMovimientosFondos/pendientes/02_proc_set_revertir_mov_fondo_jk3.sql`: misma firma, cambia
  solo la lógica interna.
- `ver_movimientos_fondos/pendientes/proc_get_mov_fondos_x_codigo_observaciones.sql`: agrega el
  campo de salida `OBSERVACIONES`.
- `consultas_reversiones/pendientes/proc_movimientos_reversion_observaciones.sql`: agrega el campo
  de salida `OBSERVACIONES`.

**Consumidores de los objetos modificados** (`JKMT_DONDE_SE_USA` + `RDB$DEPENDENCIES`)

- `PROC_SET_REVERTIR_MOV_FONDO_JK3`: cambia solo la lógica interna, con la misma firma.
  - `abm/RevertirMovimientosFondos` (riesgo MEDIO): webservice homónimo desde `FORM_SCRIPTS`. Está
    en el alcance.
  - SP `PROC_SET_REVERTIR_MOV_FONDO` (riesgo MEDIO): lo llama sin observación; tiene que seguir
    comportándose igual que hoy.
  - SP `PROC_ANULAR_COMPROBANTE_VENTAS` (riesgo MEDIO): igual que el anterior.
- `PROC_GET_MOV_FONDOS_X_CODIGO`: agrega un campo de resultado.
  - `abm/anular_movimientos_fondos` (riesgo BAJO): webservice `PROC_GET_MOV_FONDOS_X_CODIGO`.
  - `abm/ModificarMovimientoFondo` (riesgo BAJO): ídem.
  - `abm/RevertirMovimientosFondos` (riesgo BAJO): ídem.
  - `abm/ver_movimientos_fondos` (riesgo BAJO, en el alcance): webservice
    `getMovimientoFondosXCodigo`.
  - `abm/no_usar_revertir_movimientos_fondos` (riesgo BAJO, legado):
    `getMovimientoFondosXCodigo`.
  - Ambos webservices usan `SELECT *`, así que el campo nuevo llega sin tocarlos.
- `PROC_MOVIMIENTOS_REVERSION`: agrega un campo de resultado.
  - `abm/consultas_reversiones` (riesgo BAJO): webservice homónimo desde `btnConsultar`, con
    `SELECT *`.

**Dependencias:** sin webservices, browsers ni reportes nuevos que declarar en
`dependencias.json`.
