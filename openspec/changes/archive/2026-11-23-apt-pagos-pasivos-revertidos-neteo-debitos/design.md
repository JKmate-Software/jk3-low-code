# Design

## Context

Ver proposal.md (Why). Los dos SPs arman el pendiente igual: recorren `DET_MOVIMIENTOS_FONDOS` al haber de cuentas
con `GENERA_PAGO_PASIVO = 1`, excluyen comprobantes 'Reversión de fondos' y restan `PAGOS_PASIVOS` de pagos no
revertidos. Sólo miran el haber: un débito en la misma cuenta que no sea un pago registrado no baja el pendiente.
`PROC_LLENAR_SEMI_PAGOS_PAS_JK3` es la versión del form JK3 (con filtros por fechas, documento y cuenta, y contrato
`RESULTADO`/`MENSAJE_ERROR`); `PROC_LLENAR_SEMI_PAGOS_PASIVO` es la del form anterior, sin parámetros.

La PK de `DET_MOVIMIENTOS_FONDOS` es (`COD_MOVIMIENTO_FONDO`, `COD_CUENTA`, `ITEM`), así que `ITEM` ordena sin
empates los renglones de una cuenta en un movimiento. En Plenitud un mismo renglón puede tener `DEBE` y `HABER`
cargados a la vez (1091959, 1091964).

## Goals / Non-Goals

**Goals:**
- Que la suma de `MONTO_PASIVO` de una cuenta coincida con su saldo contable, salvo errores de datos.
- Una sola implementación del neteo para los dos SPs.

**Non-Goals:**
- Corregir datos de Plenitud (pagos sin aplicar o aplicados a un pasivo ya neteado).
- Netear débitos de **otros** movimientos (p. ej. un Pago sin `PAGOS_PASIVOS`): no hay forma segura de saber qué
  pasivo cancela.
- Cambiar `PROC_UPD_SEMI_PAGOS_PASI_JK3` ni las validaciones de importe a pagar.

## Decisions

1. **Neteo en `PRV_GET_NETEO_PASIVO_MOV` (executable, privado).** Recibe movimiento, cuenta e ítem y devuelve
   `MONTO_NETEADO`. Los SPs lo llaman en el loop sólo para los renglones que ya pasaron el filtro de pagos, así que el
   costo extra es una llamada por renglón candidato, no un recorrido de todo el histórico.
   - Alternativa: subconsultas inline en el `WHERE` (como la simulación del análisis). Se descarta: duplica la misma
     expresión larga en dos SPs y cuatro lugares.
2. **Neteo por movimiento + cuenta + tercero, en orden de `ITEM`.** Decidido con el desarrollador. Tercero =
   `COALESCE(D.COD_CLIENTE, M.COD_CLIENTE)`, `COALESCE(D.COD_PROVEEDOR, M.COD_PROVEEDOR)`, `D.COD_EMPLEADO` (igual
   que en el armado del pendiente), comparado con `IS NOT DISTINCT FROM`.
   `MONTO_NETEADO = MAX(0, MIN(HABER, DEBE_TERCERO - HABER_PREVIO))`, donde `HABER_PREVIO` es el haber del mismo
   tercero en ítems menores.
   - Alternativa: netear sin tercero. Se descarta: asignaría la retención de un proveedor al pasivo de otro.
3. **Sin neteo en movimientos que son pago** (`EXISTS PAGOS_PASIVOS.COD_MOVIMIENTO_FONDO_PAGO = movimiento`): su débito
   ya se descuenta como pago. En Plenitud no hay casos, pero evita el doble descuento.
4. **Revertidos: `M.COD_MOVIMIENTO_REVERTIDO IS NULL` en el `WHERE` principal**, igual que el script de migración #5
   ya aplicado en Plenitud sobre `PROC_LLENAR_SEMI_PAGOS_PAS_JK3`.
5. **Insertar sólo si `MONTO_PASIVO > 0`** después del neteo. El filtro existente `HABER > pagado` sigue en el `WHERE`
   como prefiltro barato.
6. **Scripts desde la versión de DESARROLLO.** Los cuerpos de DESARROLLO y de plenitud-prod son iguales, salvo el
   filtro de revertidos del #5 en `PAS_JK3`. Se reescriben con `CREATE OR ALTER`, misma firma y mismos tipos de salida.
7. **Consulta a fecha de corte: neteo dentro de Monto original.** `PRV_GET_SALDOS_PASIVOS_CORTE` llama al mismo
   privado y resta el neteo del `HABER` antes de calcular el saldo. Los débitos netean con la misma fecha que el
   alta, así que nunca quedan después del corte. Decidido con el desarrollador.
   - Alternativa: columna nueva `NETEADO` en la grilla. Se descarta: cambia la firma, el webservice y la grilla, y
     agrega una columna que sólo importa en pocos movimientos.
   - Su versión de partida es `db-scripts/consulta_saldos_pasivos/aplicados/20261019-01-prv-get-saldos-pasivos-corte.sql`,
     porque el objeto no está en JARDINESTEPICDEV. El script nuevo sigue siendo sólo ASCII, como el original.

## Risks / Trade-offs

- [Un usuario ya pagó el importe bruto de un pasivo con retención] -> El renglón queda con pendiente negativo y no se
  lista. El total por cuenta difiere del contable por ese sobrepago (caso 1091959). Se informa como dato.
- [Cambia lo que ven los usuarios: desaparecen renglones revertidos o neteados] -> Es la corrección pedida. Se avisa
  a Sandra antes de llevarlo a producción.
- [Renglones con `DEBE` y `HABER` en la misma fila] -> El `DEBE` de esa fila entra en `DEBE_TERCERO`, así que se
  cancela solo. Es el comportamiento contable.
- [Llamada al privado por renglón] -> Sólo sobre candidatos con saldo. Consultas por PK de `DET_MOVIMIENTOS_FONDOS`
  (movimiento + cuenta).

## Migration Plan

1. Aplicar en DESARROLLO (`jkmate-apply`) en orden: `PRV_GET_NETEO_PASIVO_MOV`, `PROC_LLENAR_SEMI_PAGOS_PAS_JK3`,
   `PROC_LLENAR_SEMI_PAGOS_PASIVO`, `PRV_GET_SALDOS_PASIVOS_CORTE`. Este último sólo si la base ya tiene la consulta
   de saldos (`PROC_LIST_SALDOS_PASIVOS_CORTE`). Si no la tiene, queda para la base que sí la tenga.
2. Al archivar, subir los objetos aplicados al repositorio de migraciones. El desarrollador los aplica en Plenitud desde
   ClienteFlutterMigraciones.
3. Rollback: `db-scripts/*/rollback/` tiene el cuerpo actual de DESARROLLO de los dos SPs de pago, y el del
   aplicado del 2026-10-19 para `PRV_GET_SALDOS_PASIVOS_CORTE`. El privado se borra con el
   `DROP` de su encabezado, después de restaurar los dos SPs.
