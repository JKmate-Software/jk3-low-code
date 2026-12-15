# lista-precio-referencia-particular Specification

## Purpose

Permite asociar a una lista de precios de artículos (`LISTAS_PRECIOS_ARTICULOS`) otra lista de
precios de artículos como referencia para clientes particulares (no socios/no cubiertos), de forma
análoga a cómo la lista de precios ya referencia otra lista como accesorio.

## Requirements

### Requirement: Columna COD_LISTA_PRECIO_REF_PART en LISTAS_PRECIOS_ARTICULOS
La tabla `LISTAS_PRECIOS_ARTICULOS` SHALL tener una columna `COD_LISTA_PRECIO_REF_PART` (INTEGER,
nullable), que identifica otra fila de `LISTAS_PRECIOS_ARTICULOS` (por `COD_LISTA_PRECIO_ARTICULO`)
a usar como lista de precio de referencia para clientes particulares. El valor SHALL poder quedar en
blanco (no toda lista de precios tiene una lista de referencia particular asociada).

#### Scenario: Alta de lista de precios sin lista de referencia particular
- **WHEN** se crea una lista de precios de artículos sin elegir una lista de referencia particular
- **THEN** `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_REF_PART` queda en NULL para esa fila

#### Scenario: Alta o edición de lista de precios con lista de referencia particular
- **WHEN** se crea o edita una lista de precios de artículos y se elige otra lista de precios de
  artículos como referencia particular
- **THEN** `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_REF_PART` queda con el
  `COD_LISTA_PRECIO_ARTICULO` de la lista elegida

### Requirement: Selección de lista de precio de referencia particular en el formulario
En el formulario `1111111591-listas_precios_articulos`, pestaña "Configuración"
(`COD_PROCESO_SISTEMA_CONTROL` 7724), SHALL existir un control desplegable para elegir la lista de
precio de referencia particular. El desplegable SHALL listar las listas de precios de artículos
existentes (vía `PROC_GET_LISTAS_PRECIOS_ART`) y SHALL permitir dejarse sin seleccionar.

#### Scenario: Listado de opciones del desplegable
- **WHEN** el usuario abre el desplegable de lista de precio de referencia particular
- **THEN** ve las listas de precios de artículos existentes (`COD_LISTA_PRECIO_ARTICULO`, `NOMBRE`)
  devueltas por `PROC_GET_LISTAS_PRECIOS_ART`

#### Scenario: Persistencia del valor elegido
- **WHEN** el usuario elige una lista de precio de referencia particular y guarda (alta o
  modificación) la lista de precios de artículos
- **THEN** el valor queda grabado en `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_REF_PART` para esa
  fila
