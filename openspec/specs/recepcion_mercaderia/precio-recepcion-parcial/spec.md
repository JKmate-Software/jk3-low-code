# precio-recepcion-parcial Specification

## Purpose

Garantiza que el comprobante de recepción de mercadería por circuito (`recepcion_mercaderia`,
1002011643) se valorice por la cantidad efectivamente recibida, también cuando la línea de la orden
de compra de origen ya tuvo recepciones parciales, y que la factura armada desde esa recepción por el
circuito herede ese importe correcto.

## Requirements

### Requirement: Precio final unitario calculado sobre la cantidad original de la línea

`PROC_DET_CBTES_PEND_PREVS_CIRC` SHALL cargar `SEMI_DET_CIRCUITO_COMPRAS.PRECIO_COMPRA_FINAL` como
`DET_COMPROBANTES_PROVEEDORES.TOTAL / DET_COMPROBANTES_PROVEEDORES.CANTIDAD` de la línea de origen
(0 si `CANTIDAD` = 0), sin importar cuánto quede pendiente.

#### Scenario: Línea con recepción parcial previa

- **WHEN** la línea de OC tiene `CANTIDAD` = 5, `TOTAL` = 7.187.500 y `CANTIDAD_PENDIENTE` = 3, y el
  formulario `recepcion_mercaderia` carga la grilla `ORDENES_COMPRAS` con
  `getDetComprobantesPendientesCircuitoCompra`
- **THEN** la fila de `SEMI_DET_CIRCUITO_COMPRAS` queda con `PRECIO_COMPRA_FINAL` = 1.437.500 y
  `CANTIDAD_A_APROBAR` = 3

#### Scenario: Línea sin recepciones previas

- **WHEN** la línea de OC tiene `CANTIDAD` = `CANTIDAD_PENDIENTE` = 2 y `TOTAL` = 2.875.000
- **THEN** `PRECIO_COMPRA_FINAL` = 1.437.500, el mismo valor que antes del cambio

#### Scenario: Línea con cantidad cero

- **WHEN** la línea de origen tiene `CANTIDAD` = 0
- **THEN** `PRECIO_COMPRA_FINAL` = 0 y el procedure no falla por división por cero

### Requirement: El comprobante de recepción se valoriza por la cantidad recibida

El comprobante que genera `PROC_GEN_RECEPCION_MERCADERIA` desde `recepcion_mercaderia` SHALL tener,
en cada línea de `DET_COMPROBANTES_PROVEEDORES`, un `TOTAL` igual a la cantidad aprobada × el precio
final unitario de la línea de la OC (con la tolerancia de redondeo del cálculo de impuestos), y
`COMPROBANTES_PROVEEDORES.TOTAL` igual a la suma de esas líneas.

#### Scenario: Recepción del saldo pendiente de una línea parcialmente recibida

- **WHEN** se recepcionan las 3 unidades pendientes de una línea de OC de 5 unidades con `TOTAL` =
  7.187.500 (IVA 10 %)
- **THEN** la línea del comprobante de recepción queda con `CANTIDAD` = 3, `TOTAL` = 4.312.500,
  `NETO` ≈ 3.920.455 e `IVA` ≈ 392.045, y no con el total completo de la línea de la OC

#### Scenario: Subtotal mostrado en la grilla antes de grabar

- **WHEN** el formulario carga en `ORDENES_COMPRAS` una línea con 3 unidades pendientes de una OC de
  5 unidades con `TOTAL` = 7.187.500
- **THEN** la columna `SUBTOTAL` muestra 4.312.500 (`PRECIO_COMPRA_FINAL * CANTIDAD_A_APROBAR`)

#### Scenario: Recepción parcial de lo pendiente

- **WHEN** de una línea con 3 unidades pendientes (OC de 5, `TOTAL` 7.187.500) el usuario cambia
  `CANTIDAD_A_APROBAR` a 1 y graba
- **THEN** la línea del comprobante queda con `TOTAL` = 1.437.500

#### Scenario: Total de cabecera al cambiar la cantidad recibida

- **WHEN** con la fila seleccionada el usuario cambia `CANTIDAD_A_APROBAR` (columna "Cant. recibida")
  y sale del campo
- **THEN** el campo Total de la cabecera (`lblTotal`) muestra la suma de los `SUBTOTAL` de las filas
  seleccionadas, ya recalculados con la cantidad nueva

### Requirement: La factura desde la recepción se valoriza por la cantidad facturada

La prefactura que arma `PROC_GEN_PRE_FACTURACION_PROV` desde `abm/circuitosposibles` (botón
*Procesar tareas pendientes*, destino `abm/facturaproveedor`) SHALL tener, en cada línea, un importe
igual a la cantidad a facturar × `TOTAL / CANTIDAD` de la línea de recepción de origen (con la
tolerancia de redondeo del cálculo de impuestos).

#### Scenario: Factura de una recepción completa

- **WHEN** se factura desde `circuitosposibles` una recepción con una línea de `CANTIDAD` = 3 y
  `TOTAL` = 4.312.500
- **THEN** la línea de la prefactura queda con `CANTIDAD` = 3 e importe total 4.312.500

#### Scenario: Factura del saldo de una recepción parcialmente facturada

- **WHEN** la línea de recepción tiene `CANTIDAD` = 5, `TOTAL` = 7.187.500 y ya se facturaron 2
  unidades, y se factura el saldo desde `circuitosposibles`
- **THEN** la línea de la prefactura queda con `CANTIDAD` = 3 e importe total 4.312.500, y no con el
  total completo de la línea de recepción

### Requirement: Corrección de recepciones ya generadas en futuro-prod

El script de corrección SHALL recalcular las líneas de recepciones por circuito (`CONCEPTO` 'RECEPCION
DE MERCADERIA POR CIRCUITO%') cuyo `TOTAL` supere en más de 1 a cantidad × `TOTAL/CANTIDAD` de su
línea de OC, dejando `NETO`, `NO_GRAVADO`, `EXENTO` e `IVA` proporcionales a esa línea, la alícuota
de IVA igual al `IVA` nuevo y la cabecera recalculada con `PROC_SET_PROV_ACT_TOTALES`.

#### Scenario: Comprobante 246344

- **WHEN** se ejecuta `01-respaldo-y-correccion.sql` en futuro-prod
- **THEN** `COMPROBANTES_PROVEEDORES.TOTAL` del 246344 queda en 10.062.500 y sus líneas en 4.312.500,
  2.300.000 y 3.450.000

#### Scenario: Líneas no infladas

- **WHEN** una recepción afectada tiene además líneas cuyo `TOTAL` ya coincide con su línea de OC, o
  una línea cuyo `TOTAL` es menor al calculado
- **THEN** esas líneas no se modifican

#### Scenario: Líneas fuera del criterio simple

- **WHEN** una línea inflada tiene impuestos o percepciones distintos de IVA, o más de una alícuota
- **THEN** no se corrige y aparece en la consulta de excluidas del script

#### Scenario: Comprobantes con precio cargado a mano

- **WHEN** el comprobante es el 246824 o el 246934 (precio editado a mano después del fix, decisión
  del desarrollador del 2026-11-10)
- **THEN** el script no lo corrige, aunque cumpla el criterio, y aparece en la consulta de excluidas

#### Scenario: Segunda ejecución

- **WHEN** se vuelve a ejecutar `01-respaldo-y-correccion.sql` con las tablas `BKP_RM_CIRC_*` ya
  existentes
- **THEN** el script falla en el `CREATE TABLE` y no modifica ningún dato

### Requirement: Rollback de la corrección de datos

`02-rollback.sql` SHALL restaurar, desde `BKP_RM_CIRC_DET`, `BKP_RM_CIRC_ALI` y `BKP_RM_CIRC_CAB`,
los valores de detalle, alícuotas y cabecera que tenían los comprobantes respaldados antes de la
corrección, incluidas las líneas no corregidas de esos comprobantes.

#### Scenario: Rollback completo

- **WHEN** se ejecuta `02-rollback.sql` después de la corrección
- **THEN** las consultas de verificación del script devuelven 0 diferencias entre las tablas reales
  y los valores originales respaldados, y el 246344 vuelve a 55.487.500

#### Scenario: Respaldo conservado hasta la limpieza

- **WHEN** no se ejecutó `03-limpieza.sql`
- **THEN** las tablas `BKP_RM_CIRC_*` siguen disponibles para el rollback
