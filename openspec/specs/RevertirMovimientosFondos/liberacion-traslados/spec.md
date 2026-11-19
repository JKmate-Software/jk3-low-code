# liberacion-traslados Specification

## Purpose

Define cómo quedan las cuotas trasladadas (traslado de anticipo y traslado de IVA) cuando se revierte el movimiento de fondos del traslado, para que se puedan volver a trasladar.

## Requirements

### Requirement: Revertir un traslado de anticipo libera las cuotas
Al revertir un movimiento de fondos, toda cuota de `CUOTAS`, `CUOTAS_PERIODICAS` o `CUOTAS_PROVEEDORES` cuyo `COD_MOVIMIENTO_TRAS_ANT` sea el movimiento revertido MUST quedar con `COD_MOVIMIENTO_TRAS_ANT` en `NULL`.

#### Scenario: Traslado de anticipo de cliente
- **WHEN** se revierte el movimiento de traslado de anticipo de un cliente
- **THEN** las cuotas de `CUOTAS` que apuntaban a ese movimiento quedan con `COD_MOVIMIENTO_TRAS_ANT` en `NULL` y vuelven a aparecer como pendientes de traslado

#### Scenario: Traslado de anticipo con cuotas periódicas
- **WHEN** se revierte un traslado de anticipo que incluyó cuotas periódicas
- **THEN** las cuotas de `CUOTAS_PERIODICAS` que apuntaban a ese movimiento quedan con `COD_MOVIMIENTO_TRAS_ANT` en `NULL`

#### Scenario: Traslado de anticipo de proveedor
- **WHEN** se revierte el movimiento de traslado de anticipo de un proveedor
- **THEN** las cuotas de `CUOTAS_PROVEEDORES` que apuntaban a ese movimiento quedan con `COD_MOVIMIENTO_TRAS_ANT` en `NULL`

### Requirement: Revertir un traslado de IVA libera las cuotas de proveedores
Al revertir un movimiento de fondos, toda cuota de `CUOTAS_PROVEEDORES` cuyo `COD_MOVIMIENTO_TRAS_IVA` sea el movimiento revertido MUST quedar con `COD_MOVIMIENTO_TRAS_IVA` en `NULL`.

#### Scenario: Traslado de IVA de compras
- **WHEN** se revierte un movimiento de traslado de IVA (`MOVIMIENTOS_FONDOS.TRASLADO_IVA = 1`)
- **THEN** las cuotas de proveedores que apuntaban a ese movimiento quedan con `COD_MOVIMIENTO_TRAS_IVA` en `NULL` y se puede volver a generar el traslado de IVA

### Requirement: La reversión de otros movimientos no cambia
Revertir un movimiento que no es un traslado MUST dejar las cuotas igual que antes de este cambio; en particular, no MUST tocar marcas de traslado que apunten a otros movimientos.

#### Scenario: Reversión de un cobro común
- **WHEN** se revierte un cobro que no es un traslado
- **THEN** ninguna cuota cambia su `COD_MOVIMIENTO_TRAS_ANT` ni su `COD_MOVIMIENTO_TRAS_IVA`

#### Scenario: Reversión del anticipo original
- **WHEN** se revierte el movimiento de anticipo original cuyas cuotas ya fueron trasladadas
- **THEN** las cuotas conservan el `COD_MOVIMIENTO_TRAS_ANT` del traslado, que sigue vigente

### Requirement: Corrección de cuotas ya afectadas
Una corrección de datos para la base del cliente MUST dejar en `NULL` las marcas de traslado de las cuotas que apuntan a un movimiento revertido cuya reversión no fue a su vez revertida, y MUST ser reejecutable sin efecto adicional.

#### Scenario: Cuota con traslado revertido
- **WHEN** se corre la corrección y una cuota apunta a un traslado con `COD_MOVIMIENTO_REVERTIDO` informado
- **THEN** su marca de traslado queda en `NULL`

#### Scenario: Reversión revertida
- **WHEN** la reversión del traslado fue a su vez revertida
- **THEN** la corrección no toca esa cuota

#### Scenario: Segunda ejecución
- **WHEN** se corre la corrección por segunda vez
- **THEN** no modifica ninguna fila
