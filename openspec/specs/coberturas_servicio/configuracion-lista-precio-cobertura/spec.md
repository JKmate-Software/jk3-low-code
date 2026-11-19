# configuracion-lista-precio-cobertura Specification

## Purpose

Permite fijar, por cobertura, qué lista de precio de artículos (`LISTAS_PRECIOS_ARTICULOS`) usar en
el caso general y cuál usar cuando la cobertura es particular, para que otros procesos puedan leer
esa lista directamente desde `COBERTURA` en vez de inferirla por otro medio.

## Requirements

### Requirement: Selección de lista de precio general al configurar una cobertura
`abm/coberturas_servicio` SHALL exponer un control de selección (`listaPrecioArt`) para
`COBERTURA.COD_LISTA_PRECIO_ART` (FK a `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_ARTICULO`,
listado vía `PROC_GET_LISTAS_PRECIOS_ART`), editable al crear o modificar una cobertura. Dejar la
selección vacía SHALL guardar `COD_LISTA_PRECIO_ART = NULL`.

#### Scenario: Configurar la lista de precio general de una cobertura
- **WHEN** el usuario crea o edita una cobertura y selecciona una lista de precio en el control
  `listaPrecioArt`
- **THEN** `COBERTURA.COD_LISTA_PRECIO_ART` queda guardado con esa lista de precio

#### Scenario: Configurar una cobertura sin seleccionar lista de precio general
- **WHEN** el usuario crea o edita una cobertura sin tocar el control `listaPrecioArt`
- **THEN** `COBERTURA.COD_LISTA_PRECIO_ART` queda `NULL`

### Requirement: Selección de lista de precio particular al configurar una cobertura
`abm/coberturas_servicio` SHALL exponer un control de selección independiente
(`listaPrecioArtParticular`) para `COBERTURA.COD_LISTA_PRECIO_ART_PARTICULAR` (FK a
`LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_ARTICULO`, mismo listado vía
`PROC_GET_LISTAS_PRECIOS_ART`), editable al crear o modificar una cobertura, sin relación con el
flag `COBERTURA.PARTICULAR` ni con la tabla `LISTA_PRECIO_COBERTURAS` existente (esa es lista de
precio de parcelas, un concepto distinto). Dejar la selección vacía SHALL guardar
`COD_LISTA_PRECIO_ART_PARTICULAR = NULL`.

#### Scenario: Configurar la lista de precio particular de una cobertura
- **WHEN** el usuario crea o edita una cobertura y selecciona una lista de precio en el control
  `listaPrecioArtParticular`
- **THEN** `COBERTURA.COD_LISTA_PRECIO_ART_PARTICULAR` queda guardado con esa lista de precio

#### Scenario: Configurar una cobertura sin seleccionar lista de precio particular
- **WHEN** el usuario crea o edita una cobertura sin tocar el control `listaPrecioArtParticular`
- **THEN** `COBERTURA.COD_LISTA_PRECIO_ART_PARTICULAR` queda `NULL`
