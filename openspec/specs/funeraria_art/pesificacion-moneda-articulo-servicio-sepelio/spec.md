# pesificacion-moneda-articulo-servicio-sepelio Specification

## Purpose

Garantiza que todo artículo cargado directamente en un servicio de sepelio ya confirmado quede
valorizado en pesos según la cotización vigente de la moneda real del artículo, de forma transparente
para cualquier moneda, igual que en la carga durante la llamada.

## Requirements

### Requirement: Pesificación al cargar un artículo de servicio de sepelio
`PROC_INGRESO_ARTS_SERVICIO_SEP` (alta individual), `PROC_INSERT_ART_SSEP_X_PLA_MOD2` (alta masiva por
plan de venta modelo) y `PROC_REEMPLAZAR_ART_SERV_SEP` (reemplazo de artículo) SHALL, al insertar un
artículo en `SERVICIO_SEPELIO_ARTICULOS`, resolver la moneda del artículo. Para la alta individual
(`PROC_INGRESO_ARTS_SERVICIO_SEP`), que recibe `COD_LISTA_PRECIO_ARTICULO` como parámetro de entrada,
SHALL resolver `COALESCE(DET_LISTAS_PRECIOS_ARTICULOS.COD_MONEDA, LISTAS_PRECIOS_ARTICULOS.COD_MONEDA,
PLANES_VENTAS_MODELOS.COD_MONEDA, MONEDA_COR)` — la lista de precios tiene prioridad sobre el plan de
venta modelo cuando ambas resuelven una moneda. Para la alta masiva y el reemplazo (que no reciben
`COD_LISTA_PRECIO_ARTICULO`), SHALL seguir resolviendo a partir de `PLANES_VENTAS_MODELOS.COD_MONEDA`
cuando el artículo tiene un `COD_PLAN_VENTA_MODELO` asociado (por tratarse de un campo `NOT NULL` en
esa tabla — en el reemplazo, el `COD_PLAN_VENTA_MODELO` de la fila vieja, ya que el JS solo permite
reemplazar artículos de contrato/previsión), o la moneda corriente del sistema (`MONEDA_COR`, resuelta
desde `CONFIGURACION_GENERAL`) cuando no hay plan de venta asociado. Cuando la moneda resuelta es
distinta de `MONEDA_COR`, SHALL obtener la cotización vigente a la fecha de carga con
`PROC_COTIZAR_MONEDA` y guardar `COD_MONEDA` y `COTIZACION` junto con el monto ya pesificado. Cuando la
moneda resuelta coincide con `MONEDA_COR`, `COD_MONEDA` y `COTIZACION` SHALL quedar `NULL` — sin agregar
ningún parámetro de entrada nuevo a `PROC_INSERT_ART_SSEP_X_PLA_MOD2` ni a `PROC_REEMPLAZAR_ART_SERV_SEP`.
Para los proyectos `PRJ_VALLE_UNIDOS` y `PRJ_IVAN_MARTINEZ`, el monto pesificado que devuelve
`PROC_COTIZAR_MONEDA` SHALL quedar redondeado (`ROUND`); para cualquier otro proyecto, sin redondeo
adicional más allá del que ya impone el tipo de dato de la columna.

#### Scenario: Alta individual de artículo con lista de precios en moneda distinta de la local
- **WHEN** se agrega un artículo individualmente a `SERVICIO_SEPELIO_ARTICULOS` con una
  `COD_LISTA_PRECIO_ARTICULO` (o su detalle por artículo) que resuelve a un `COD_MONEDA` distinto de
  `MONEDA_COR`, con o sin `COD_PLAN_VENTA_MODELO`
- **THEN** el artículo queda guardado con el `COD_MONEDA` de la lista de precios, la `COTIZACION`
  vigente a la fecha de carga, y `MONTO` igual al valor original multiplicado por esa cotización

#### Scenario: Alta individual de artículo con plan de venta en moneda distinta de la local
- **WHEN** se agrega un artículo individualmente a `SERVICIO_SEPELIO_ARTICULOS` con un
  `COD_PLAN_VENTA_MODELO` cuyo `COD_MONEDA` es distinto de `MONEDA_COR`, y la lista de precios (si hay)
  no resuelve ninguna moneda propia
- **THEN** el artículo queda guardado con ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha de
  carga, y `MONTO` igual al valor original multiplicado por esa cotización

#### Scenario: Alta masiva por plan de venta modelo en moneda distinta de la local
- **WHEN** se aplica un plan de venta modelo cuyo `COD_MONEDA` es distinto de `MONEDA_COR`
- **THEN** cada artículo nuevo insertado por ese plan en `SERVICIO_SEPELIO_ARTICULOS` queda guardado
  con ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha de carga, y el monto del plan pesificado

#### Scenario: Reemplazo de artículo de contrato/previsión en moneda distinta de la local
- **WHEN** se reemplaza un artículo de contrato/previsión (con `COD_PLAN_VENTA_MODELO` cuyo
  `COD_MONEDA` es distinto de `MONEDA_COR`) por otro artículo
- **THEN** el artículo nuevo (reemplazante) queda guardado con ese `COD_MONEDA`, la `COTIZACION`
  vigente a la fecha de alta, y `PRECIO_UNIT_NUEVO` pesificado; el artículo viejo queda anulado sin
  modificar sus propios `COD_MONEDA`/`COTIZACION`

#### Scenario: Alta sin plan de venta asociado, en cualquiera de las tres vías
- **WHEN** se agrega un artículo a `SERVICIO_SEPELIO_ARTICULOS` (individual, por plan de venta modelo,
  o por reemplazo) sin `COD_PLAN_VENTA_MODELO` resuelto, o cuyo `COD_MONEDA` coincide con `MONEDA_COR`
- **THEN** el artículo queda guardado con `COD_MONEDA = NULL`, `COTIZACION = NULL`, y el monto sin
  diferencia respecto al comportamiento anterior a este cambio

#### Scenario: Alta individual sin lista de precios ni plan de venta asociado
- **WHEN** se agrega un artículo individualmente a `SERVICIO_SEPELIO_ARTICULOS` sin
  `COD_LISTA_PRECIO_ARTICULO` ni `COD_PLAN_VENTA_MODELO` resueltos
- **THEN** el artículo queda guardado con `COD_MONEDA = NULL`, `COTIZACION = NULL`, y el monto sin
  diferencia respecto al comportamiento anterior a este cambio

#### Scenario: La cotización guardada no se recalcula sola
- **WHEN** cambia la cotización vigente de la moneda de un artículo después de haber sido cargado
- **THEN** el `MONTO` y la `COTIZACION` ya guardados en ese artículo de servicio de sepelio no se
  modifican

#### Scenario: Alta en moneda distinta de la local para PRJ_VALLE_UNIDOS o PRJ_IVAN_MARTINEZ
- **WHEN** se agrega un artículo a `SERVICIO_SEPELIO_ARTICULOS` (individual, por plan de venta modelo,
  o por reemplazo) en una moneda distinta de `MONEDA_COR`, y el precompilador activo es
  `PRJ_VALLE_UNIDOS` o `PRJ_IVAN_MARTINEZ`
- **THEN** el monto pesificado queda redondeado (`ROUND`) antes de guardarse

### Requirement: Traslado de valor solo entre artículos de la misma moneda efectiva y no facturados
`PROC_TRASL_VALOR_ART_SEP` SHALL comparar la moneda EFECTIVA de origen y destino
(`COALESCE(COD_MONEDA, MONEDA_COR)` de cada uno, no el valor crudo de la columna) y rechazar el
traslado cuando difiera, SHALL rechazar el traslado cuando cualquiera de los dos artículos ya tiene
`NRO_COMPROBANTE` asignado, y cuando ambas condiciones se cumplen: si la moneda efectiva es
`MONEDA_COR` (ambos `COD_MONEDA NULL`) SHALL sumar los montos sin modificar `COD_MONEDA`/`COTIZACION`
del destino; si es una moneda no-local, SHALL recotizar el monto combinado a la cotización más reciente
de esa moneda y guardar `COD_MONEDA`/`COTIZACION` explícitos en el destino. Para los proyectos
`PRJ_VALLE_UNIDOS` y `PRJ_IVAN_MARTINEZ`, el monto recotizado SHALL quedar redondeado (`ROUND`); para
cualquier otro proyecto, sin redondeo adicional.

#### Scenario: Traslado rechazado entre monedas efectivas distintas
- **WHEN** se intenta trasladar valor de un artículo cuya moneda efectiva es `X` hacia uno cuya moneda
  efectiva es `Y` (X ≠ Y, incluido el caso en que uno de los dos tiene `COD_MONEDA NULL` y el otro no)
- **THEN** el procedure devuelve `RESULTADO = -1` con un mensaje de error y no modifica ningún registro

#### Scenario: Traslado rechazado si algún artículo ya está facturado
- **WHEN** se intenta trasladar valor y el artículo origen o el artículo destino tiene
  `NRO_COMPROBANTE` no nulo
- **THEN** el procedure devuelve `RESULTADO = -1` con un mensaje de error y no modifica ningún registro

#### Scenario: Traslado entre artículos en moneda corriente, ninguno facturado
- **WHEN** se traslada valor entre un artículo origen y uno destino que tienen ambos `COD_MONEDA NULL`
  y ninguno tiene `NRO_COMPROBANTE`
- **THEN** el artículo destino queda con el monto combinado (total origen + total destino), sin
  modificar `COD_MONEDA`/`COTIZACION` (quedan `NULL`), y el artículo origen queda en cero

#### Scenario: Traslado entre artículos de la misma moneda no-local, ninguno facturado
- **WHEN** se traslada valor entre un artículo origen y uno destino que comparten el mismo `COD_MONEDA`
  no `NULL` y ninguno tiene `NRO_COMPROBANTE`
- **THEN** el artículo destino queda con el monto combinado (total origen + total destino) recotizado
  a la cotización más reciente de esa moneda, con `COD_MONEDA`/`COTIZACION` explícitos, y el artículo
  origen queda en cero

#### Scenario: Traslado recotizado en moneda no-local para PRJ_VALLE_UNIDOS o PRJ_IVAN_MARTINEZ
- **WHEN** se traslada valor entre artículos no facturados de la misma moneda no-local, y el
  precompilador activo es `PRJ_VALLE_UNIDOS` o `PRJ_IVAN_MARTINEZ`
- **THEN** el monto combinado recotizado en el artículo destino queda redondeado (`ROUND`)
