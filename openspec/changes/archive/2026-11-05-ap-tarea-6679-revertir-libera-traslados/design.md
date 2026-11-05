# Design

## Context

Ver proposal.md - Why. Cómo se marcan hoy las cuotas trasladadas:

| Traslado | Lo genera | Marca |
|---|---|---|
| Anticipo de cliente | `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` / `PROC_GEN_MOV_TRASL_ANT_CLI` | `CUOTAS.COD_MOVIMIENTO_TRAS_ANT`, `CUOTAS_PERIODICAS.COD_MOVIMIENTO_TRAS_ANT` |
| Anticipo de proveedor | `PROC_GEN_MOV_TRASL_ANT_PROV` / `PROC_GEN_TRASL_ANT_PROV_JK3` (Tepic) | `CUOTAS_PROVEEDORES.COD_MOVIMIENTO_TRAS_ANT` |
| IVA de compras | `PROC_GEN_MOVI_FONDOS_IVA_TRAS` (`TRASLADO_IVA = 1`) | `CUOTAS_PROVEEDORES.COD_MOVIMIENTO_TRAS_IVA` |

`PROC_SET_REVERTIR_MOV_FONDO_JK3` revierte el movimiento: crea el movimiento inverso, marca el original con `COD_MOVIMIENTO_REVERTIDO`, desimputa cuotas y llama a `PROC_SET_REVERTIR_MOV_FOCUO_JK3`. No toca las marcas de traslado. La anulación (`PROC_UPD_ANULAR_MOVIMIENTO_JK3`) sí limpia `COD_MOVIMIENTO_TRAS_ANT` en `CUOTAS` y `CUOTAS_PERIODICAS`, y la eliminación (`PROC_ELIMIAR_MOV_ANT_CLI`/`_PROV`) en `CUOTAS` o `CUOTAS_PROVEEDORES`.

El traslado de IVA de ventas (`PROC_GEN_MOV_FONDOS_ASOC_VENTAS`) no marca cuotas, solo `COD_MOVIMIENTO_FONDO_ASOC`, así que no entra.

## Goals / Non-Goals

**Goals:**
- Que la reversión libere las tres marcas de traslado, igual que la anulación.
- Corregir los datos ya afectados en la base del cliente con un script reejecutable.

**Non-Goals:**
- Desvincular `COD_MOVIMIENTO_FONDO_ASOC`: la reversión conserva el movimiento original y su vínculo, igual que con cualquier otro movimiento revertido.
- Cambiar `PROC_SET_REVERTIR_MOV_FOCUO_JK3` o `PROC_UPD_ANULAR_MOVIMIENTO_JK3`.

## Decisions

**D1. El cambio va en `PROC_SET_REVERTIR_MOV_FONDO_JK3`, no en `PROC_SET_REVERTIR_MOV_FOCUO_JK3`.**
`FOCUO` también lo llama la anulación, que ya limpia las marcas después de llamarlo. Tocarlo cambiaría el comportamiento de la anulación sin necesidad. `REVERTIR_MOV_FONDO_JK3` tiene un solo consumidor (`RevertirMovimientosFondos`).

**D2. Cuatro `UPDATE` set-based, sin condición por tipo de movimiento.**
`UPDATE ... SET <marca> = NULL WHERE <marca> = :COD_MOVIMIENTO_FONDO_ORIG` sobre `CUOTAS`, `CUOTAS_PERIODICAS` y `CUOTAS_PROVEEDORES` (`COD_MOVIMIENTO_TRAS_ANT`) y `CUOTAS_PROVEEDORES` (`COD_MOVIMIENTO_TRAS_IVA`). Si el movimiento revertido no es un traslado, no hay filas que apunten a él y no cambia nada. Alternativa descartada: detectar el tipo de traslado (`TRASLADO_IVA`, concepto, tipo de comprobante) antes de actualizar. Agrega lógica frágil sin ningún beneficio.
Van después de `FOCUO` y antes de `RESULTADO = 1`, para no dejar marcas liberadas si `FOCUO` devuelve error y el SP sale antes.

**D3. Corrección de datos por criterio, no por lista de claves.**
El script de corrección limpia toda marca que apunte a un movimiento con `COD_MOVIMIENTO_REVERTIDO` informado, excluyendo los casos en que la reversión fue a su vez revertida. Así cubre también los casos que aparezcan en producción después de la copia del 2026-10-13. Es idempotente: una segunda ejecución no encuentra filas.
El respaldo (`rollback/`) se arma con la foto de la copia `tepic` y, como en producción puede haber más filas, el script trae al principio un `SELECT` de verificación para correr y guardar antes de ejecutarlo.

**D4. El script de corrección lo corre el desarrollador a mano en la base del cliente.**
Como en el precedente `01-corregir-cuotas-prov-plenitud.sql` de este mismo formulario: va en `pendientes/` con un encabezado que lo identifica como corrección de datos de cliente. El agente no lo ejecuta y no pasa a `aplicados/`.

## Risks / Trade-offs

- [Que en producción haya filas afectadas que no estén en la foto de la copia] → `SELECT` de verificación al principio del script; el desarrollador guarda su resultado antes de correr el `UPDATE`.
- [Revertir un anticipo original ya trasladado sigue dejando la cuota desimputada con el traslado vigente] → Fuera de alcance (proposal.md); el escenario "Reversión del anticipo original" del spec deja explícito que no cambia.
- [Si después se revierte la reversión, el traslado vuelve a estar vigente pero las cuotas ya quedaron sin marca] → Caso raro, que hoy no tiene ningún tratamiento. No se cubre: re-marcar las cuotas requeriría saber cuáles eran. La corrección de datos sí excluye esos casos para no tocarlos.
- [Un trigger de `UPDATE` sobre las cuotas] → La anulación ya hace el mismo `UPDATE` en producción sin problemas; se verifica en DESARROLLO al probar.

## Migration Plan

1. Respaldo y corrección de datos en la base del cliente (a mano, desarrollador).
2. Respaldo del SP y `CREATE OR ALTER` en DESARROLLO (`jkmate-apply`, con confirmación).
3. Prueba en DESARROLLO: generar un traslado, revertirlo y verificar que las cuotas quedan libres.
4. Pasaje del SP a clientes por el circuito habitual de migraciones.

Rollback: `rollback/` del SP (DDL actual) y de los datos (`UPDATE` inverso con la foto).
