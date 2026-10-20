## Purpose

Garantiza que todo artículo cargado directamente en un servicio de sepelio ya confirmado quede
valorizado en pesos según la cotización vigente de la moneda real del artículo, de forma transparente
para cualquier moneda, igual que en la carga durante la llamada.

## ADDED Requirements

### Requirement: Pesificación al cargar un artículo de servicio de sepelio
`PROC_INGRESO_ARTS_SERVICIO_SEP` SHALL, al insertar un artículo en `SERVICIO_SEPELIO_ARTICULOS`,
resolver la moneda del artículo a partir de `PLANES_VENTAS_MODELOS.COD_MONEDA` cuando el artículo
tiene un `COD_PLAN_VENTA_MODELO` asociado (por tratarse de un campo `NOT NULL` en esa tabla), o
`COD_MONEDA = 1` cuando no hay plan de venta asociado, obtener la cotización vigente a la fecha de
carga con `PROC_COTIZAR_MONEDA`, y guardar `COD_MONEDA` y `COTIZACION` junto con el `MONTO` ya
pesificado — sin agregar ningún parámetro de entrada nuevo al procedure.

#### Scenario: Alta directa de artículo con plan de venta en moneda distinta de la local
- **WHEN** se agrega un artículo a `SERVICIO_SEPELIO_ARTICULOS` con un `COD_PLAN_VENTA_MODELO` cuyo
  `COD_MONEDA` es distinto de 1
- **THEN** el artículo queda guardado con ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha de
  carga, y `MONTO` igual al valor original multiplicado por esa cotización

#### Scenario: Alta directa de artículo sin plan de venta asociado
- **WHEN** se agrega un artículo a `SERVICIO_SEPELIO_ARTICULOS` sin `COD_PLAN_VENTA_MODELO`
- **THEN** el artículo queda guardado con `COD_MONEDA = 1`, `COTIZACION = 1`, y `MONTO` sin diferencia
  respecto al comportamiento anterior a este cambio

#### Scenario: La cotización guardada no se recalcula sola
- **WHEN** cambia la cotización vigente de la moneda de un artículo después de haber sido cargado
- **THEN** el `MONTO` y la `COTIZACION` ya guardados en ese artículo de servicio de sepelio no se
  modifican

### Requirement: Traslado de valor solo entre artículos de la misma moneda y no facturados
`PROC_TRASL_VALOR_ART_SEP` SHALL rechazar el traslado de valor entre un artículo origen y un artículo
destino cuyo `COD_MONEDA` difiera, SHALL rechazar el traslado cuando cualquiera de los dos artículos ya
tiene `NRO_COMPROBANTE` asignado, y SHALL recotizar el monto combinado a la cotización más reciente de
esa moneda cuando ambas condiciones se cumplen.

#### Scenario: Traslado rechazado entre monedas distintas
- **WHEN** se intenta trasladar valor de un artículo con `COD_MONEDA = X` hacia uno con
  `COD_MONEDA = Y` (X ≠ Y)
- **THEN** el procedure devuelve `RESULTADO = -1` con un mensaje de error y no modifica ningún registro

#### Scenario: Traslado rechazado si algún artículo ya está facturado
- **WHEN** se intenta trasladar valor y el artículo origen o el artículo destino tiene
  `NRO_COMPROBANTE` no nulo
- **THEN** el procedure devuelve `RESULTADO = -1` con un mensaje de error y no modifica ningún registro

#### Scenario: Traslado entre artículos de la misma moneda, ninguno facturado
- **WHEN** se traslada valor entre un artículo origen y uno destino que comparten el mismo
  `COD_MONEDA` y ninguno tiene `NRO_COMPROBANTE`
- **THEN** el artículo destino queda con el monto combinado (total origen + total destino) recotizado
  a la cotización más reciente de esa moneda, y el artículo origen queda en cero
