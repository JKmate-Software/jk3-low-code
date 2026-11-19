## MODIFIED Requirements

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
