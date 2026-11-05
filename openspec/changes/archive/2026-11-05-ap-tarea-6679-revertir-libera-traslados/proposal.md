**Tarea JKmate:** #6679 -- Revertir movimientos de fondos: liberar COD_MOVIMIENTO_TRAS_ANT en cuotas al revertir traslado de anticipo/IVA

# Proposal

## Why

Al revertir desde `RevertirMovimientosFondos` un movimiento de traslado de anticipo o de traslado de IVA, las cuotas siguen apuntando al movimiento revertido (`COD_MOVIMIENTO_TRAS_ANT` / `COD_MOVIMIENTO_TRAS_IVA`), así que el sistema las considera ya trasladadas y no se pueden volver a trasladar. En la copia de Tepic del 2026-10-13 ya hay 8 cuotas, 3 cuotas periódicas y 7 cuotas de proveedores en ese estado.

## What Changes

- Corrección de datos para la base del cliente (la corre el desarrollador a mano): deja en `NULL` `COD_MOVIMIENTO_TRAS_ANT` en `CUOTAS`, `CUOTAS_PERIODICAS` y `CUOTAS_PROVEEDORES`, y `COD_MOVIMIENTO_TRAS_IVA` en `CUOTAS_PROVEEDORES`, cuando el movimiento al que apuntan está revertido (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO IS NOT NULL`) y la reversión no fue a su vez revertida.
- `PROC_SET_REVERTIR_MOV_FONDO_JK3`: al revertir un movimiento, libera esos mismos campos en las cuotas que apuntaban al movimiento original. Mismo criterio que ya aplican `PROC_UPD_ANULAR_MOVIMIENTO_JK3` (anulación) y `PROC_ELIMIAR_MOV_ANT_CLI`/`PROC_ELIMIAR_MOV_ANT_PROV` (eliminación).
- Sin cambios de firma ni visuales. La reversión de movimientos que no son traslados no cambia: los `UPDATE` no encuentran filas.

## Capabilities

### New Capabilities
- `RevertirMovimientosFondos/liberacion-traslados`: qué pasa con las cuotas trasladadas (anticipo e IVA) cuando se revierte el movimiento de traslado.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1111210262-RevertirMovimientosFondos` (sin cambios en el formulario: solo cambia el SP que consume).
- **Tools MCP**: ninguna para estructura; no hay controles ni eventos nuevos.
- **Cambios de BD** (sin cambios de esquema):
  - `CREATE OR ALTER PROCEDURE PROC_SET_REVERTIR_MOV_FONDO_JK3` (misma firma, solo lógica interna).
  - Corrección de datos (`UPDATE`) en la base del cliente Tepic; no se aplica en DESARROLLO.
  - Requiere `CUOTAS_PROVEEDORES.COD_MOVIMIENTO_TRAS_IVA`, ya presente en DESARROLLO y Tepic.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/RevertirMovimientosFondos` (`FORM_SCRIPTS`, webservice `PROC_SET_REVERTIR_MOV_FONDO_JK3`), riesgo **MEDIO**: cambia solo la lógica interna, misma firma.
  - `PROC_SET_REVERTIR_MOV_FOCUO_JK3` no se toca: también lo usa `PROC_UPD_ANULAR_MOVIMIENTO_JK3`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Fuera de alcance**: limpiar `CUOTAS_PROVEEDORES` en `PROC_UPD_ANULAR_MOVIMIENTO_JK3` (anulación), bloquear la reversión del anticipo original cuando ya fue trasladado, y el flag `MOVIMIENTOS_FONDOS.TRASLADADO_CLIENTE` (no existe en DESARROLLO y en Tepic no tiene filas marcadas).
