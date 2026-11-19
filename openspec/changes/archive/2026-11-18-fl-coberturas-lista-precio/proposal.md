**Tarea JKmate:** #6740 -- Coberturas: agregar COD_LISTA_PRECIO y COD_LISTA_PRECIO_PARTICULAR

## Why

Hoy la tabla `COBERTURA` no tiene forma de asociar una lista de precio propia: cada cobertura
depende de que algún otro proceso le fije precio por fuera, sin un campo que indique explícitamente
qué lista de precio usar en el caso general y cuál usar cuando la cobertura es particular (campo
`PARTICULAR` ya existente en `COBERTURA`). Se necesitan dos columnas nuevas, independientes, para
que el ABM de coberturas (`coberturas_servicio`) permita fijar ambas listas de precio directamente
sobre la cobertura.

## What Changes

- Agregar la columna `COD_LISTA_PRECIO_ART` (INTEGER, nullable, FK a
  `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_ARTICULO`) a la tabla `COBERTURA`: lista de precio de
  artículos general de la cobertura.
- Agregar la columna `COD_LISTA_PRECIO_ART_PARTICULAR` (INTEGER, nullable, FK a
  `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_ARTICULO`) a la tabla `COBERTURA`: lista de precio de
  artículos a usar cuando la cobertura es particular. Nombre abreviado (`ARTICULO` → `ART`): el
  nombre completo (`COD_LISTA_PRECIO_ARTICULO_PARTICULAR`) supera el límite de 31 caracteres de
  Firebird 3.
- Agregar dos controles SELECT AJAX nuevos (`COD_TIPO_CONTROL` 17, por `CTRL-01`) en el formulario
  `coberturas_servicio` (`JK3-ADA/Forms/1002011557-coberturas_servicio`), uno por cada columna, con
  `DATASET` = `SELECT * FROM PROC_GET_LISTAS_PRECIOS_ART(NULL)` (clave
  `COD_LISTA_PRECIO_ARTICULO`, descripción `NOMBRE`), siguiendo el mismo patrón que los SELECT AJAX
  ya existentes en ese formulario (ej. el de `COD_MONEDA`, dataset `PROC_GET_MONEDAS`).
- Ambas columnas quedan independientes de la tabla `LISTA_PRECIO`/`LISTA_PRECIO_COBERTURAS`
  (lista de precio de parcelas/sepultura, un concepto distinto): no las tocan.

**Corrección de alcance (post-propose, durante apply):** la primera versión de este change asumía
que "lista de precio" era la tabla `LISTA_PRECIO` (parcelas). El desarrollador aclaró que el campo
pedido en la tarea #6740 es la lista de precio de **artículos** (`LISTAS_PRECIOS_ARTICULOS`,
expuesta para combos vía `PROC_GET_LISTAS_PRECIOS_ART`), que es la que corresponde fijar sobre una
cobertura. Como consecuencia, las columnas se nombran `COD_LISTA_PRECIO_ART`/
`COD_LISTA_PRECIO_ART_PARTICULAR` (no `COD_LISTA_PRECIO`/`COD_LISTA_PRECIO_PARTICULAR` como decía
la tarea original) para que el nombre coincida con la tabla referenciada (`firebird-conventions`)
sin superar el límite de 31 caracteres. Se corrigen acá `proposal.md`, `specs/` y `tasks.md`, y el
script en `db-scripts/coberturas_servicio/pendientes/`, antes de ejecutar nada.

## Capabilities

### New Capabilities
- `coberturas_servicio/configuracion-lista-precio-cobertura`: permite fijar, por cobertura, una
  lista de precio general y una lista de precio particular, editables desde el ABM de coberturas.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario:** `JK3-ADA/Forms/1002011557-coberturas_servicio` (ABM, `NOMBRE_TABLA: COBERTURA`) —
  dos controles SELECT nuevos.
- **Tools MCP:** `crear_control` (x2, `COD_TIPO_CONTROL` 17, con `propiedades.DATASET` =
  `PROC_GET_LISTAS_PRECIOS_ART(NULL)`, `CAMPO_CLAVE_DATASET` = `COD_LISTA_PRECIO_ARTICULO`,
  `CAMPO_DESC_DATASET` = `NOMBRE`), seguido de `compilar_y_previsualizar`.
- **Cambios de BD:** `ALTER TABLE COBERTURA ADD COD_LISTA_PRECIO_ART INTEGER` +
  `ADD COD_LISTA_PRECIO_ART_PARTICULAR INTEGER`, cada una con su FK a
  `LISTAS_PRECIOS_ARTICULOS (COD_LISTA_PRECIO_ARTICULO)`. Script completo en
  `db-scripts/coberturas_servicio/pendientes/` (ver tasks.md).
- **Dependencias nuevas a declarar:** ninguna (`PROC_GET_LISTAS_PRECIOS_ART` es un procedure
  consultado directo en el `DATASET`, no un webservice/browser/reporte linkeado — mismo patrón que
  `PROC_GET_MONEDAS` para el SELECT de `COD_MONEDA` en este formulario).
