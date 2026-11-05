# Design

## Context

Ver proposal.md, sección Why. `PROC_GENE_ORDENES_SERV_SEP_JK3` inserta la cabecera en
`COMPROBANTES_PROVEEDORES` con `COD_USUARIO = 0` y, en el mismo ciclo, el registro inicial de
`CIRCUITO_PROCESO_HISTORIAL` con `:COD_USUARIO`. Ese historial es la única fuente confiable del usuario
real de las OC ya generadas. En Plenitud, `COMPROBANTES_PROVEEDORES` no tiene triggers de update que
toquen `COD_USUARIO`. Solo tiene `CHECK_*` de constraints.

## Goals / Non-Goals

**Goals:**
- Corregir las OC ya generadas en Plenitud y evitar que se generen nuevas con `admin`.

**Non-Goals:**
- Tocar el resto del SP: numeración, circuito, detalle.
- Corregir OC que no salgan de este SP.

## Decisions

### 1. Usuario de reemplazo: el primer registro del historial del comprobante
`SELECT FIRST 1 COD_USUARIO FROM CIRCUITO_PROCESO_HISTORIAL WHERE COD_COMPROBANTE_PROVEEDOR = ...
AND COALESCE(COD_USUARIO, 0) <> 0 ORDER BY COD_HIST_PROC_CIRCUITO`. El SP graba ese registro en la
misma transacción que la cabecera y con el `:COD_USUARIO` recibido.
- *Alternativa descartada*: unir por `COD_PROCESO = C.COD_PROCESO_SISTEMA`. La cabecera guarda el
  proceso inicial, pero el circuito pudo avanzar después (procesos 31 y 32 por otros usuarios), así que
  no hay garantía de que ese join tome la fila del alta.
- *Alternativa descartada*: un usuario fijo informado por el cliente. Perdería la trazabilidad real.

### 2. Filtro de las OC afectadas
`OBSERVACIONES STARTING WITH 'ORDEN GENERADA DESDE SERVICIO SEPELIO' AND COD_USUARIO = 0`. Es el texto
que solo graba este SP. El filtro excluye los `I-0101-*` que repiten la observación pero ya tienen
usuario. Si para una OC el historial no tiene un usuario distinto de 0, esa OC queda como está (`EXISTS`).

### 3. Ejecución del UPDATE en Plenitud a mano
`db-scripts/` nunca se aplica en una base de cliente (ver `db-scripts/README.md`), así que el script
queda en `pendientes/` con encabezado `Base destino: Plenitud (manual)`. Antes de correrlo, el
desarrollador ejecuta en Plenitud el `SELECT` de respaldo, que lista las filas y genera el UPDATE
inverso. En DESARROLLO el script afecta 0 filas y se puede aplicar sin riesgo para probar la sintaxis.

### 4. SP con `CREATE OR ALTER` completo
Es el cuerpo actual de DESARROLLO con un solo cambio (`0` → `:COD_USUARIO`) y misma firma. El SP de
Plenitud es idéntico en ese tramo y llega por el circuito normal de versiones.

### 5. Front: `_cod_usuario`
Unifica el formulario. No cambia el comportamiento, porque hoy `_usuario.COD_USUARIO` llega bien
(lo confirma el historial).

## Risks / Trade-offs

- [El UPDATE corre en producción de un cliente sin rollback automático] → respaldo previo con
  `SELECT` + UPDATE inverso generado, filtro acotado y verificación del conteo antes del commit.
- [En producción puede haber más OC que en la copia del 2026-08-15] → el script no depende de IDs
  fijos, y el respaldo se genera en el momento de ejecutarlo.
- [El SP corregido llega a Plenitud después del UPDATE] → hasta que llegue, se pueden generar OC nuevas
  con `admin`. El UPDATE es idempotente: se puede volver a correr después del despliegue.

## Migration Plan

1. En Plenitud, ya mismo: SELECT de respaldo → UPDATE → verificación. Corrige las OC existentes.
2. En DESARROLLO: respaldo del SP → `CREATE OR ALTER` → probar una OC desde el formulario.
3. Desplegar SP y evento en Plenitud por el circuito habitual y volver a correr el paso 1
   (idempotente) para tomar las OC generadas en el medio.
