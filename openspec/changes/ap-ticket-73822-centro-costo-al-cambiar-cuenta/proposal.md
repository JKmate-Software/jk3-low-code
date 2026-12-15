**Tarea JKmate:** #7257 -- Permitir asignar centros de costo al cambiar la cuenta de un renglon en Asientos Modulos (generador de asientos de compras)
**Ticket JKmate:** #73822 -- Reporte para DIOT Infor de Comproba Y Traslado IVA

# Proposal

## Why

Tepic no puede corregir el centro de costo cuando cambia la cuenta de un renglón del asiento de compras (lo que
llama "edición de alícuota"). Hoy el botón "C.C" y el modal leen solo lo ya grabado y usan criterios distintos para
decidir si una cuenta asigna centros de costo, así que el botón desaparece o el modal responde "La cuenta no tiene
centros de costos asociados". En `tepic-prod` hay 18 cuentas con esa configuración inconsistente, entre ellas
Construcción (Criptas), que usan sus facturas de obra.

## What Changes

- Al cambiar la cuenta de un renglón ya grabado y confirmar la fila, el botón "C.C" aparece según la cuenta nueva y
  el modal permite distribuirla sin guardar el asiento ni volver a entrar.
- El botón y el modal usan un único criterio: la cuenta asigna centros de costo si tiene centros asignados
  (`ASIGNACION_CENTROS_CUENTAS`) o la marca `CUENTAS.ASIGNA_CENTRO_COSTO`.
- Si la cuenta tiene la marca pero ningún centro asignado, el mensaje dice qué falta configurar y en qué cuenta.
- Grabar la distribución ya no recarga la página: se conservan los demás cambios sin guardar del asiento.
- Al guardar el asiento, no se conserva la distribución de la cuenta anterior de un renglón ni la de un renglón
  eliminado.
- Se quita el alta "al vuelo" del renglón desde el botón "C.C", que nunca se ejecutó por un error de tipeo
  (`resultados.legth`).

**Fuera de alcance**

- Corregir datos en `tepic-prod`: la contadora define qué hacer con cada cuenta, con la lista
  `docs/tickets/73822-cuentas-centros-costo-tepic.xlsx`.
- Limpiar en forma masiva las distribuciones huérfanas ya grabadas (435 filas en 432 asientos de `tepic-prod`).
- Asignar centros de costo a un renglón nuevo antes de guardarlo: se guarda el asiento y después se asigna, como hoy.
- Cambios en `abm/frame_centro_costos_asientos_modulos`, `abm/generadorAsientosCompras` y en la generación masiva.

## Capabilities

### New Capabilities

- `asientos_modulos/centro-costo-renglon-asiento`: cuándo un renglón del asiento de módulo lleva centro de costo, cómo
  se distribuye y qué pasa con la distribución al cambiar la cuenta.

### Modified Capabilities

Ninguna.

## Impact

- **Formulario afectado**: `abm/asientos_modulos` (`JK3-ADA/Forms/1111111530-asientos_modulos/`), evento
  `FORM_SCRIPTS` (`centroCostos_Click`, `FrameGrabarCentroCosto_Callback`). Se usa también desde
  `abm/generadorAsientosCompras` y `abm/administradorAsientosVentas`, que lo abren en un modal.
- **Tools MCP**: ningún cambio de controles ni de columnas. Se edita un evento existente y se cierra con
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. Se modifican tres procedures con la misma firma, con respaldo en
  `db-scripts/asientos_modulos/rollback/`:

  | Procedure | Consumidor | Riesgo |
  |---|---|---|
  | `PROC_GET_RESULTO_IMP_CC` (`getResolucionImputacion`) | `abm/asientos_modulos`, `abm/frame_asientos_modulos` | MEDIO |
  | `PROC_GET_DIST_CENTROS` (`getDistCentros`) | `abm/asientos_modulos`, `abm/frame_centro_costos_asientos_modulos`, `abm/movimientosfondos` (lo tiene linkeado, sin uso directo en su código) | MEDIO |
  | `PROC_GET_DIST_CENTROS` | Delphi: `modulocontabilidad\DialogoCentrosCostos.pas` / `TFormDialogoCentrosCostos.CargarDatos` (línea 171) | MEDIO |
  | `PROC_IMPUTAC_DET_MOD_DESDESEMI` | `abm/asientos_modulos` (`FORM_ONAFTERINSERTRECORD`, `FORM_ONAFTERUPDATERECORD`) | MEDIO |

  En Delphi el diálogo va a listar también los centros de las cuentas sin la marca. Como la firma no cambia, no hace
  falta recompilar ni redistribuir.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
