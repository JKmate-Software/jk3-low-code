# calculo-libres-manzana Specification

## Purpose

Define cómo `PROC_GET_INVENTARIO_MANZANA` debe calcular las criptas/parcelas "libres" de una
manzana para que el conteo refleje el estado real de venta de cada parcela, no una resta
aritmética contra contratos vigentes.

## Requirements

### Requirement: Cálculo de libres basado en estado real de la parcela

`PROC_GET_INVENTARIO_MANZANA` SHALL calcular `LIBRES_TOTAL` (y su desglose
`LIBRES_CONSTRUIDAS` / `LIBRES_SIN_CONSTRUIR`) contando las parcelas de la manzana cuyo
`PARCELA.COD_ESTADO` corresponde a un `ESTADOS_PARCELA.DISPONIBLE_VENTA = 1`, en lugar de
restar `VENDIDAS_TOTAL` de `CAPACIDAD_TOTAL`. El criterio SHALL ser equivalente al que ya usa
`LIST_CONSULTA_PARCELAS` para clasificar una parcela como "Disponible".

`PROC_GET_INVENTARIO_MANZANA` SHALL mantener sin cambios su firma actual: mismos parámetros
de entrada (`P_COD_MANZANA`, `P_FECHA_CORTE`) y mismos campos de salida (`CAPACIDAD_TOTAL`,
`VENDIDAS_TOTAL`, `LIBRES_TOTAL`, y sus desgloses construidas/sin construir).

#### Scenario: Manzana con parcelas ocupadas sin contrato vigente posteado

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` para una manzana donde existen parcelas en
  estado "PROPIEDAD OCUPADA" (`ESTADOS_PARCELA.DISPONIBLE_VENTA = 0`) que todavía no tienen un
  registro vigente en `CONTRATOS`/`CONTRATOS_PARCELAS` (reservadas, en precontrato, o
  bloqueadas administrativamente)
- **THEN** esas parcelas NO se cuentan dentro de `LIBRES_TOTAL`, aunque no tengan un contrato
  formal vigente

#### Scenario: Jardín ALCATRAZ (Tepic) — caso de regresión confirmado

- **WHEN** se invoca `PROC_GET_INVENTARIO_MANZANA` con `P_COD_MANZANA = 1000488` (jardín
  ALCATRAZ) y la fecha de corte usada para verificación manual
- **THEN** `LIBRES_TOTAL` es igual a 7 (no 26), coincidiendo con el conteo de parcelas con
  `ESTADOS_PARCELA.DISPONIBLE_VENTA = 1` verificado contra el browser "Consulta de Parcelas"
  (`LIST_CONSULTA_PARCELAS`)

#### Scenario: Firma del procedure sin cambios

- **WHEN** cualquier consumidor existente (control `btnExportar` del formulario
  `abm/inventario_jardines`, o el reporte `reporteInventarioCriptasJardines`) invoca
  `PROC_GET_INVENTARIO_MANZANA` con los mismos parámetros que usaba antes del fix
- **THEN** el procedure responde con los mismos campos de salida que antes (mismo nombre y
  tipo), solo con el valor de los campos de "libres" recalculado según el nuevo criterio
