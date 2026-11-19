# consultaDeParcelas/presentacion-grilla-parcelas Specification

## Purpose

Define cómo presenta la grilla `GRILLA_PARCELAS` de `consultaDeParcelas` el estado de cada parcela, qué
datos técnicos no se muestran como columna y en qué formato se ven las fechas.

## Requirements

### Requirement: La grilla muestra el estado de la parcela con su color
Al buscar con `BTN_BUSCAR`, la columna "Estado" (`CONTROL_GRID_111161097_5`, `CAMPO` `ESTADOF`) de
`GRILLA_PARCELAS` SHALL mostrar el `ESTADO` de la parcela sobre el color `COLOR_WEB` de su estado en
`ESTADOS_PARCELA`, tanto con el webservice `listarConsultaParcela` como con `listarConsultaParcelaAse`
(precompilador `PRJ_SANTA_ROSA`).

#### Scenario: Estado visible en TEPIC
- **WHEN** en TEPIC (sin `PRJ_SANTA_ROSA`) el usuario busca una manzana que tiene una parcela en estado
  `LIBRE` y otra en `PROPIEDAD OCUPADA`
- **THEN** la columna "Estado" muestra "LIBRE" y "PROPIEDAD OCUPADA", cada una sobre el `COLOR_WEB` de
  su estado

#### Scenario: Estado sin color cargado
- **WHEN** el estado de la parcela no tiene `COLOR_WEB` cargado
- **THEN** la columna "Estado" muestra igual el texto de `ESTADO`, legible, sin color de fondo

#### Scenario: Santa Rosa mantiene el estado coloreado
- **WHEN** con `PRJ_SANTA_ROSA` el usuario busca con `BTN_BUSCAR`
- **THEN** la columna "Estado" se ve como hasta ahora: el `ESTADO` sobre su `COLOR_WEB`

### Requirement: La grilla no muestra la columna "Color Web"
`GRILLA_PARCELAS` SHALL NOT tener la columna "Color Web" (`CAMPO` `COLOR_WEB`). El color se ve solo
como fondo de la columna "Estado".

#### Scenario: Columnas de la grilla
- **WHEN** el usuario abre `consultaDeParcelas` y busca con `BTN_BUSCAR`
- **THEN** `GRILLA_PARCELAS` no tiene encabezado "Color Web" ni muestra códigos de color como texto

### Requirement: Las fechas de la grilla se muestran como DD/MM/YYYY
Las columnas "Fecha Pedido" (`FECHA_PEDIDO`), "Fecha Colocación" (`FECHA_COLOCACION`) y "Costo desde"
(`FECHA_DESDE_COSTO`) de `GRILLA_PARCELAS` SHALL mostrarse con formato DD/MM/YYYY, con ambos
webservices. Una fecha sin valor SHALL quedar vacía.

#### Scenario: Fecha con valor
- **WHEN** una parcela tiene placa pedida el 2025-03-07 y costo vigente desde 2026-01-01
- **THEN** "Fecha Pedido" muestra "07/03/2025" y "Costo desde" muestra "01/01/2026"

#### Scenario: Fecha vacía
- **WHEN** una parcela no tiene placa ni costo cargado
- **THEN** "Fecha Pedido", "Fecha Colocación" y "Costo desde" quedan vacías, sin "Invalid date"
