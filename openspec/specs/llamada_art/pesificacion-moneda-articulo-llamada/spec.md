# pesificacion-moneda-articulo-llamada Specification

## Purpose

Garantiza que todo artículo cargado durante una llamada de call center quede valorizado en pesos
según la cotización vigente de la moneda real del artículo, de forma transparente para cualquier
moneda (incluida la propia moneda local), sin lógica especial por cliente.

## Requirements

### Requirement: Pesificación al dar de alta un artículo de llamada
`PROC_INSERT_CALL_CEN_ART` (alta individual y alta masiva por plan de venta modelo) y
`PROC_REEMPLAZAR_ART_CALL_CEN` (reemplazo de artículo) SHALL, al insertar una fila nueva en
`CALL_CENTER_LLAMADAS_ARTICULOS`, resolver la moneda del artículo como
`COALESCE(DET_LISTAS_PRECIOS_ARTICULOS.COD_MONEDA, LISTAS_PRECIOS_ARTICULOS.COD_MONEDA,
PLANES_VENTAS_MODELOS.COD_MONEDA, MONEDA_COR)` (vía `COD_LISTA_PRECIO_ARTICULO` y/o
`COD_PLAN_VENTA_MODELO`, según cuál haya recibido el procedure — `PROC_REEMPLAZAR_ART_CALL_CEN` solo
recibe `COD_LISTA_PRECIO_ARTICULO`). Cuando la moneda resuelta es distinta de `MONEDA_COR`, SHALL
obtener la cotización vigente a la fecha de alta con `PROC_COTIZAR_MONEDA` y guardar `COD_MONEDA` y
`COTIZACION` junto con el precio unitario ya pesificado. Cuando la moneda resuelta coincide con
`MONEDA_COR`, `COD_MONEDA` y `COTIZACION` SHALL quedar `NULL`. Para los proyectos `PRJ_VALLE_UNIDOS`
y `PRJ_IVAN_MARTINEZ`, el precio unitario pesificado que devuelve `PROC_COTIZAR_MONEDA` SHALL quedar
redondeado (`ROUND`); para cualquier otro proyecto, sin redondeo adicional más allá del que ya impone
el tipo de dato de la columna.

#### Scenario: Alta individual de un artículo tarifado en moneda distinta de la local
- **WHEN** se agrega un artículo de llamada de forma individual cuya lista de precios (o su detalle
  por artículo) resuelve a un `COD_MONEDA` distinto de `MONEDA_COR`
- **THEN** la fila nueva en `CALL_CENTER_LLAMADAS_ARTICULOS` guarda ese `COD_MONEDA`, la `COTIZACION`
  vigente a la fecha de alta, y `PRECIO_UNIT` igual al monto original multiplicado por esa cotización

#### Scenario: Alta masiva por plan de venta modelo tarifado en moneda distinta de la local
- **WHEN** se aplica un plan de venta modelo cuyo `COD_MONEDA` es distinto de `MONEDA_COR`
- **THEN** cada fila nueva insertada por ese plan en `CALL_CENTER_LLAMADAS_ARTICULOS` guarda ese
  `COD_MONEDA`, la `COTIZACION` vigente a la fecha de alta, y el monto del plan pesificado

#### Scenario: Reemplazo de artículo por uno tarifado en moneda distinta de la local
- **WHEN** se reemplaza un artículo de llamada por otro cuya lista de precios resuelve a un
  `COD_MONEDA` distinto de `MONEDA_COR`
- **THEN** la fila nueva (reemplazante) guarda ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha de
  alta, y `PRECIO_UNIT_NUEVO` pesificado; la fila vieja queda anulada sin modificar sus propios
  `COD_MONEDA`/`COTIZACION`

#### Scenario: Alta tarifada en la moneda local, en cualquiera de las tres vías
- **WHEN** se agrega un artículo de llamada (individual, por plan de venta modelo, o por reemplazo)
  cuya moneda resuelta coincide con `MONEDA_COR` (moneda corriente del sistema)
- **THEN** la fila nueva guarda `COD_MONEDA = NULL`, `COTIZACION = NULL`, y el precio unitario sin
  ninguna diferencia respecto al comportamiento anterior a este cambio

#### Scenario: Alta en moneda distinta de la local para PRJ_VALLE_UNIDOS o PRJ_IVAN_MARTINEZ
- **WHEN** se agrega un artículo de llamada (individual, por plan de venta modelo, o por reemplazo) en
  una moneda distinta de `MONEDA_COR`, y el precompilador activo es `PRJ_VALLE_UNIDOS` o
  `PRJ_IVAN_MARTINEZ`
- **THEN** el precio unitario pesificado queda redondeado (`ROUND`) antes de guardarse

### Requirement: Pesificación al ajustar un artículo de llamada ya cargado
`PROC_SET_ART_LLAMADA` SHALL, al modificar cantidad, precio unitario o descuento de un artículo ya
existente en `CALL_CENTER_LLAMADAS_ARTICULOS` (identificado por `COD_LLAMADA`+`ORDEN`), resolver la
moneda del artículo como
`COALESCE(DET_LISTAS_PRECIOS_ARTICULOS.COD_MONEDA, LISTAS_PRECIOS_ARTICULOS.COD_MONEDA, MONEDA_COR)`
(vía el `COD_LISTA_PRECIO_ARTICULO` ya asociado a esa fila, con `MONEDA_COR` resuelta desde
`CONFIGURACION_GENERAL` como fallback). Cuando la moneda resuelta es distinta de `MONEDA_COR`, SHALL
obtener la cotización vigente a la fecha del ajuste con `PROC_COTIZAR_MONEDA` y guardar `COD_MONEDA` y
`COTIZACION` junto con el `PRECIO_UNIT` ya pesificado. Cuando la moneda resuelta coincide con
`MONEDA_COR`, `COD_MONEDA` y `COTIZACION` SHALL quedar `NULL`. Para los proyectos `PRJ_VALLE_UNIDOS`
y `PRJ_IVAN_MARTINEZ`, el `PRECIO_UNIT` pesificado que devuelve `PROC_COTIZAR_MONEDA` SHALL quedar
redondeado (`ROUND`); para cualquier otro proyecto, sin redondeo adicional más allá del que ya impone
el tipo de dato de la columna.

#### Scenario: Ajuste de un artículo tarifado en una moneda distinta de la local
- **WHEN** se edita cantidad, precio o descuento de un artículo de llamada ya cargado cuya lista de
  precios (o su detalle por artículo) resuelve a un `COD_MONEDA` distinto de `MONEDA_COR`
- **THEN** `CALL_CENTER_LLAMADAS_ARTICULOS` guarda ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha
  del ajuste, y `PRECIO_UNIT` igual al monto editado multiplicado por esa cotización

#### Scenario: Ajuste de un artículo tarifado en la moneda local
- **WHEN** se edita un artículo de llamada ya cargado cuya moneda resuelta coincide con `MONEDA_COR`
  (moneda corriente del sistema)
- **THEN** `CALL_CENTER_LLAMADAS_ARTICULOS` guarda `COD_MONEDA = NULL`, `COTIZACION = NULL`, y
  `PRECIO_UNIT` sin ninguna diferencia respecto al comportamiento anterior a este cambio

#### Scenario: La cotización guardada no se recalcula sola
- **WHEN** cambia la cotización vigente de la moneda de un artículo después de haber sido cargado o
  ajustado por última vez
- **THEN** el `PRECIO_UNIT` y la `COTIZACION` ya guardados en ese artículo de llamada no se modifican

#### Scenario: Ajuste en moneda distinta de la local para PRJ_VALLE_UNIDOS o PRJ_IVAN_MARTINEZ
- **WHEN** se edita cantidad, precio o descuento de un artículo de llamada en una moneda distinta de
  `MONEDA_COR`, y el precompilador activo es `PRJ_VALLE_UNIDOS` o `PRJ_IVAN_MARTINEZ`
- **THEN** el `PRECIO_UNIT` pesificado queda redondeado (`ROUND`) antes de guardarse

### Requirement: Traslado de valor solo entre artículos de la misma moneda efectiva
`PROC_TRASL_VALOR_ART_LLAMADA` SHALL comparar la moneda EFECTIVA de origen y destino
(`COALESCE(COD_MONEDA, MONEDA_COR)` de cada uno, no el valor crudo de la columna) y rechazar el
traslado cuando difiera. Cuando coincide: si es `MONEDA_COR` (ambos `COD_MONEDA NULL`) SHALL sumar los
montos sin modificar `COD_MONEDA`/`COTIZACION` del destino; si es una moneda no-local, SHALL recotizar
el monto combinado a la cotización más reciente de esa moneda y guardar `COD_MONEDA`/`COTIZACION`
explícitos en el destino, sin preservar ninguna de las dos cotizaciones originales. Para los proyectos
`PRJ_VALLE_UNIDOS` y `PRJ_IVAN_MARTINEZ`, el monto recotizado SHALL quedar redondeado (`ROUND`); para
cualquier otro proyecto, sin redondeo adicional.

#### Scenario: Traslado rechazado entre monedas efectivas distintas
- **WHEN** se intenta trasladar valor de un artículo cuya moneda efectiva es `X` hacia uno cuya moneda
  efectiva es `Y` (X ≠ Y, incluido el caso en que uno de los dos tiene `COD_MONEDA NULL` y el otro no)
- **THEN** el procedure devuelve `RESULTADO = -1` con un mensaje de error y no modifica ningún registro

#### Scenario: Traslado entre artículos en moneda corriente
- **WHEN** se traslada valor entre un artículo origen y uno destino que tienen ambos `COD_MONEDA NULL`
- **THEN** el artículo destino queda con el monto combinado (total origen + total destino), sin
  modificar `COD_MONEDA`/`COTIZACION` (quedan `NULL`), y el artículo origen queda en cero

#### Scenario: Traslado entre artículos de la misma moneda no-local recotiza al valor actual
- **WHEN** se traslada valor entre un artículo origen y uno destino que comparten el mismo `COD_MONEDA`
  no `NULL`
- **THEN** el artículo destino queda con el monto combinado (total origen + total destino) recotizado
  a la cotización más reciente de esa moneda, con `COD_MONEDA`/`COTIZACION` explícitos, y el artículo
  origen queda en cero

#### Scenario: Traslado recotizado en moneda no-local para PRJ_VALLE_UNIDOS o PRJ_IVAN_MARTINEZ
- **WHEN** se traslada valor entre artículos de la misma moneda no-local, y el precompilador activo es
  `PRJ_VALLE_UNIDOS` o `PRJ_IVAN_MARTINEZ`
- **THEN** el monto combinado recotizado en el artículo destino queda redondeado (`ROUND`)
