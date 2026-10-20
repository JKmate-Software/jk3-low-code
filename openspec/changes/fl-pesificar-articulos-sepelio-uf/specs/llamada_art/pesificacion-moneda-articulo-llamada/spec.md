## Purpose

Garantiza que todo artículo cargado durante una llamada de call center quede valorizado en pesos
según la cotización vigente de la moneda real del artículo, de forma transparente para cualquier
moneda (incluida la propia moneda local), sin lógica especial por cliente.

## ADDED Requirements

### Requirement: Pesificación al cargar un artículo de llamada
`PROC_SET_ART_LLAMADA` SHALL, al dar de alta o modificar un artículo en
`CALL_CENTER_LLAMADAS_ARTICULOS`, resolver la moneda del artículo como
`COALESCE(DET_LISTAS_PRECIOS_ARTICULOS.COD_MONEDA, LISTAS_PRECIOS_ARTICULOS.COD_MONEDA, 1)` (vía el
`COD_LISTA_PRECIO_ARTICULO` ya asociado al artículo), obtener la cotización vigente a la fecha de
carga con `PROC_COTIZAR_MONEDA`, y guardar `COD_MONEDA` y `COTIZACION` junto con el `PRECIO_UNIT` ya
pesificado.

#### Scenario: Alta de artículo tarifado en una moneda distinta de la local
- **WHEN** se agrega un artículo de llamada cuya lista de precios (o su detalle por artículo) resuelve
  a un `COD_MONEDA` distinto de 1
- **THEN** `CALL_CENTER_LLAMADAS_ARTICULOS` guarda ese `COD_MONEDA`, la `COTIZACION` vigente a la fecha
  de carga, y `PRECIO_UNIT` igual al monto original multiplicado por esa cotización

#### Scenario: Alta de artículo tarifado en la moneda local
- **WHEN** se agrega un artículo de llamada cuya moneda resuelta es `COD_MONEDA = 1` (peso)
- **THEN** `CALL_CENTER_LLAMADAS_ARTICULOS` guarda `COD_MONEDA = 1`, `COTIZACION = 1`, y `PRECIO_UNIT`
  sin ninguna diferencia respecto al comportamiento anterior a este cambio

#### Scenario: La cotización guardada no se recalcula sola
- **WHEN** cambia la cotización vigente de la moneda de un artículo después de haber sido cargado
- **THEN** el `PRECIO_UNIT` y la `COTIZACION` ya guardados en ese artículo de llamada no se modifican

### Requirement: Traslado de valor solo entre artículos de la misma moneda
`PROC_TRASL_VALOR_ART_LLAMADA` SHALL rechazar el traslado de valor entre un artículo origen y un
artículo destino cuyo `COD_MONEDA` difiera, y SHALL recotizar el monto combinado a la cotización más
reciente de esa moneda cuando ambos coinciden, sin preservar ninguna de las dos cotizaciones
originales.

#### Scenario: Traslado rechazado entre monedas distintas
- **WHEN** se intenta trasladar valor de un artículo con `COD_MONEDA = X` hacia uno con
  `COD_MONEDA = Y` (X ≠ Y)
- **THEN** el procedure devuelve `RESULTADO = -1` con un mensaje de error y no modifica ningún registro

#### Scenario: Traslado entre artículos de la misma moneda recotiza al valor actual
- **WHEN** se traslada valor entre un artículo origen y uno destino que comparten el mismo
  `COD_MONEDA`
- **THEN** el artículo destino queda con el monto combinado (total origen + total destino) recotizado
  a la cotización más reciente de esa moneda, el artículo origen queda en cero, y ambos artículos
  quedan con el mismo `COD_MONEDA` que tenían
