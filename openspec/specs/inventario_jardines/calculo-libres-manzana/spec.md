# calculo-libres-manzana Specification

## Purpose

Define cómo `PROC_GET_INVENTARIO_MANZANA` debe calcular las criptas/parcelas "libres" de una
manzana para que el conteo refleje el estado real de venta de cada parcela, no una resta
aritmética contra contratos vigentes.

## Requirements

### Requirement: Cálculo de libres basado en estado real de la parcela

`PROC_GET_INVENTARIO_MANZANA` SHALL calcular `LIBRES_TOTAL` (y su desglose `LIBRES_CONSTRUIDAS` /
`LIBRES_SIN_CONSTRUIR`) según la situación de cada parcela a `P_FECHA_CORTE`, no por resta de
`VENDIDAS_TOTAL` contra `CAPACIDAD_TOTAL` ni por el estado actual sin fecha.

Una parcela de la manzana SHALL contarse como libre al corte cuando se cumplen las dos condiciones:

1. No tiene contrato vigente al corte: no existe un registro en `CONTRATOS_PARCELAS` con
   `IMPORTE_PARCELA IS NOT NULL` cuyo `CONTRATOS.FECHA <= P_FECHA_CORTE` y cuya `CONTRATOS.FECHA_BAJA`
   sea nula o posterior a `P_FECHA_CORTE`.
2. Al menos una de estas:
   - su `PARCELA.COD_ESTADO` corresponde a `ESTADOS_PARCELA.DISPONIBLE_VENTA = 1`;
   - su estado es temporal (`ESTADOS_PARCELA.PERMANENTE = 0`), como RESERVADA VENTA por un
     precontrato;
   - tiene un contrato en `CONTRATOS_PARCELAS` con `CONTRATOS.FECHA > P_FECHA_CORTE`.

`LIBRES_CONSTRUIDAS` SHALL contar las parcelas libres al corte que además tienen en `COSTOS_PARCELAS`
una obra con `OBRA_FINALIZADA = 1` y `FECHA_DESDE < P_FECHA_CORTE`. `LIBRES_SIN_CONSTRUIR` SHALL ser
`LIBRES_TOTAL - LIBRES_CONSTRUIDAS`.

`PROC_GET_INVENTARIO_MANZANA` SHALL mantener sin cambios su firma actual: mismos parámetros de entrada
(`P_COD_MANZANA`, `P_FECHA_CORTE`) y mismos campos de salida. `CAPACIDAD_TOTAL` y `CONSTRUIDAS_TOTAL`
no cambian su cálculo; `VENDIDAS_*` se calcula según el requirement "Vendidas como complemento de
libres al corte".

#### Scenario: Manzana con parcelas ocupadas sin contrato vigente posteado

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` para una manzana con parcelas en un estado
  permanente no vendible (`ESTADOS_PARCELA.DISPONIBLE_VENTA = 0` y `PERMANENTE = 1`, p. ej. PROPIEDAD
  OCUPADA, JURIDICO-OCUPADA, RESERVAS ESPECIALES, VENDEIDA A VERIFICAR MIG) sin ningún contrato en
  `CONTRATOS`/`CONTRATOS_PARCELAS`
- **THEN** esas parcelas NO se cuentan dentro de `LIBRES_TOTAL`, con cualquier `P_FECHA_CORTE`, y se
  cuentan dentro de `VENDIDAS_TOTAL`

#### Scenario: Jardín ALCATRAZ (Tepic) — caso de regresión confirmado

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` con `P_COD_MANZANA = 1000488` (jardín
  ALCATRAZ) y una fecha de corte igual o posterior a la fecha de hoy
- **THEN** `LIBRES_TOTAL` no cuenta las 19 parcelas no vendibles sin contrato vigente (no vuelve a
  26) y coincide con las parcelas en estado con `DISPONIBLE_VENTA = 1` o `PERMANENTE = 0` sin
  contrato vigente (7 según el browser "Consulta de Parcelas", `LIST_CONSULTA_PARCELAS`, salvo
  parcelas LIBRE con contrato vigente, que se cuentan como vendidas)

#### Scenario: Ventas y capturas posteriores al corte no restan libres (ticket #75347)

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` con `P_COD_MANZANA = 1000602` (jardín ETERNIDAD,
  Tepic) y `P_FECHA_CORTE = 2026-10-31`, y las parcelas no disponibles del jardín son vendidas con
  contratos de noviembre o están en RESERVADA VENTA por un precontrato de noviembre
- **THEN** `LIBRES_TOTAL` es igual a `CAPACIDAD_TOTAL` (1349) y `VENDIDAS_TOTAL` es 0

#### Scenario: Parcela vendida antes del corte

- **WHEN** una parcela tiene un contrato con `IMPORTE_PARCELA IS NOT NULL`, `CONTRATOS.FECHA <=
  P_FECHA_CORTE` y sin baja al corte, aunque hoy su estado sea disponible para la venta
- **THEN** la parcela se cuenta en `VENDIDAS_TOTAL` y NO en `LIBRES_TOTAL`

#### Scenario: Corte a la fecha actual

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` con `P_FECHA_CORTE` igual o posterior a la fecha de
  hoy
- **THEN** `LIBRES_TOTAL` es igual a la cantidad de parcelas de la manzana en estado con
  `DISPONIBLE_VENTA = 1` o `PERMANENTE = 0` que no tienen contrato vigente

#### Scenario: Firma del procedure sin cambios

- **WHEN** cualquier consumidor existente (control `btnExportar` del formulario
  `abm/inventario_jardines`, o el reporte `reporteInventarioCriptasJardines`) invoca
  `PROC_GET_INVENTARIO_MANZANA` con los mismos parámetros que usaba antes
- **THEN** el procedure responde con los mismos campos de salida que antes (mismo nombre y tipo), solo
  con el valor de los campos de libres y vendidas recalculado según los criterios vigentes

### Requirement: Vendidas como complemento de libres al corte

`PROC_GET_INVENTARIO_MANZANA` SHALL contar en `VENDIDAS_TOTAL` toda parcela de la manzana que no es
libre al corte, con o sin contrato. Por cada manzana y fecha de corte SHALL cumplirse
`CAPACIDAD_TOTAL = VENDIDAS_TOTAL + LIBRES_TOTAL` y `CONSTRUIDAS_TOTAL = VENDIDAS_CONSTRUIDAS +
LIBRES_CONSTRUIDAS`. `VENDIDAS_SIN_CONSTRUIR` SHALL ser `VENDIDAS_TOTAL - VENDIDAS_CONSTRUIDAS`.

#### Scenario: Reserva especial sin contrato en NAZARET (tarea #6927)

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` con `P_COD_MANZANA = 1000482` (jardín NAZARET,
  Tepic), cuya parcela 1192052 (legajo NAZARET-M-39) está en RESERVAS ESPECIALES sin ningún contrato,
  con `P_FECHA_CORTE` = 2024-12-31, 2025-12-31 o la fecha de hoy
- **THEN** `CAPACIDAD_TOTAL` es 864, `VENDIDAS_TOTAL` es 860 y `LIBRES_TOTAL` es 4

#### Scenario: Stock a distintas fechas de corte en ETERNIDAD

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` con `P_COD_MANZANA = 1000602` (jardín ETERNIDAD,
  Tepic, primeras ventas en noviembre de 2026) con `P_FECHA_CORTE` = 2026-10-31, 2026-11-10 y
  2026-11-24
- **THEN** `VENDIDAS_TOTAL` / `LIBRES_TOTAL` son 0 / 1349, 8 / 1341 y 15 / 1334 respectivamente (los
  valores de tepic-prod al 2026-11-24), y en los tres casos suman `CAPACIDAD_TOTAL` (1349)

#### Scenario: Capacidad cierra en todos los jardines

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` con `P_COD_MANZANA = NULL` y cualquier
  `P_FECHA_CORTE`
- **THEN** cada fila cumple `VENDIDAS_TOTAL + LIBRES_TOTAL = CAPACIDAD_TOTAL` y
  `VENDIDAS_CONSTRUIDAS + LIBRES_CONSTRUIDAS = CONSTRUIDAS_TOTAL`, sin valores negativos
