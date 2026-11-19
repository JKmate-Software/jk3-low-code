**Tarea JKmate:** #6737 -- Listas de precios de artículos: agregar COD_LISTA_PRECIO_REF_PART

## Why

Hoy, `LISTAS_PRECIOS_ARTICULOS` no tiene forma de indicar qué otra lista de precios de artículos
debe usarse como referencia para clientes particulares (no socios/no cubiertos). Se necesita agregar
el campo `COD_LISTA_PRECIO_REF_PART`, siguiendo el mismo patrón de auto-referencia que ya existe en
la tabla con `COD_LISTA_PRECIO_ACCESORIO` (columna presente en el modelo, pero sin control en el
formulario ni constraint FK).

## What Changes

- Agregar la columna `COD_LISTA_PRECIO_REF_PART` (INTEGER, nullable) a `LISTAS_PRECIOS_ARTICULOS`,
  auto-referencia a `COD_LISTA_PRECIO_ARTICULO` de la misma tabla — misma lista de precios de
  artículos, usada aquí como "lista de precio de referencia particular".
- Agregar un control SELECT nuevo en la pestaña "Configuración" del formulario
  `1111111591-listas_precios_articulos`, para elegir esa lista de precio de referencia particular,
  siguiendo el patrón de los demás SELECT de esa pestaña (ej. `COD_CAT_MARGEN_VENTA`, `COD_MONEDA`).

## Capabilities

### New Capabilities
- `listas_precios_articulos/lista-precio-referencia-particular`: permite asociar a una lista de
  precios de artículos otra lista de precios de artículos como referencia para clientes particulares.

### Modified Capabilities
(ninguna — no hay spec existente de este formulario bajo `openspec/specs/`)

## Impact

- **Formulario:** `JK3-ADA/Forms/1111111591-listas_precios_articulos/` — nuevo control SELECT en la
  pestaña "Configuración" (`COD_PROCESO_SISTEMA_CONTROL` 7724), vía tool MCP `crear_control` (el
  `DATASET` del SELECT consulta `LISTAS_PRECIOS_ARTICULOS` para listar las listas de precio
  disponibles como referencia particular) + `compilar_y_previsualizar`.
- **Base de datos:** `ALTER TABLE LISTAS_PRECIOS_ARTICULOS ADD COD_LISTA_PRECIO_REF_PART INTEGER` +
  constraint `FK_LISTAS_PRECIOS_ART_REF_PART` (auto-referencia a
  `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_ARTICULO`) — script en
  `db-scripts/listas_precios_articulos/pendientes/` (ver tasks.md). El precedente
  `COD_LISTA_PRECIO_ACCESORIO` en la misma tabla no tiene FK, pero `firebird-conventions` no
  documenta esa omisión como convención — se agrega FK para integridad referencial.
- **Dependencias nuevas:** ninguna (el SELECT usa SQL directo contra `LISTAS_PRECIOS_ARTICULOS`, no
  un webservice nuevo).
