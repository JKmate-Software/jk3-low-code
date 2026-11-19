## Why

`PROC_INGRESO_ARTS_SERVICIO_SEP` (alta individual de artículo en `SERVICIO_SEPELIO_ARTICULOS`, webservice
`Insertar_Art_Ind`) solo resuelve la moneda del artículo vía `COD_PLAN_VENTA_MODELO` (decisión explícita
del change `fl-pesificar-articulos-sepelio-uf`, que evitó agregar `COD_LISTA_PRECIO_ARTICULO` como
parámetro nuevo para no tocar JS). En la práctica, el alta individual de `funeraria_art`
(`agregarIndividual()` en `FORM_SCRIPTS.js`) nunca envía `COD_PLAN_VENTA_MODELO` — por lo que hoy esta
vía **nunca pesifica**, aunque el formulario ya tiene un selector de lista de precios (`#ddlLisPre`,
control `DDLLISPRE`) activo en pantalla al momento de cargar el artículo. El desarrollador pidió cerrar
este gap agregando el parámetro.

## What Changes

- `PROC_INGRESO_ARTS_SERVICIO_SEP` agrega el parámetro de entrada `COD_LISTA_PRECIO_ARTICULO INTEGER`
  (nullable, al final de la firma). Resuelve `COD_MONEDA_EFECTIVA` como
  `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, COD_MONEDA_PLAN, MONEDA_COR)` — mismo join a
  `LISTAS_PRECIOS_ARTICULOS`/`DET_LISTAS_PRECIOS_ARTICULOS` que ya usan `PROC_SET_ART_LLAMADA`/
  `PROC_INSERT_CALL_CEN_ART`, con la lista de precios como fuente adicional (y prioritaria) sobre el
  plan de venta modelo ya existente. El `ROUND` condicionado por `TABLA_PRECOMPILADORES`
  (`PRJ_VALLE_UNIDOS`/`PRJ_IVAN_MARTINEZ`, agregado por `fl-redondeo-montos-pesificados-uf`) se preserva
  sin cambios.
- `Insertar_Art_Ind` (webservice `DATASET_SQL`, mapea 1:1 a los parámetros del procedure) agrega el
  parámetro `@COD_LISTA_PRECIO_ARTICULO` correspondiente.
- `agregarIndividual()` en `JK3-ADA/Forms/100384964-funeraria_art/eventos/100384964-FORM_SCRIPTS.js`
  pasa `COD_LISTA_PRECIO_ARTICULO: $("#ddlLisPre").val()` en la llamada a `Insertar_Art_Ind` — el
  control ya existe en el formulario y ya se usa para filtrar artículos (`DDLLISPRE_ONSELECTITEM.js`,
  `PROC_GET_ARTICULOS_LISPRECIO`), no requiere UI nueva.
- **BREAKING (comportamiento interno, no de API pública)**: un alta individual sin plan de venta
  modelo que hoy nunca pesificaba (siempre en moneda corriente) pasa a pesificar según la lista de
  precios seleccionada, si esta tiene una moneda distinta de la corriente.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `funeraria_art/pesificacion-moneda-articulo-servicio-sepelio`: el alta individual también resuelve
  moneda por lista de precios, no solo por plan de venta modelo.

## Impact

**Código/formularios afectados**:
- `JK3-ADA/Forms/100384964-funeraria_art/` — `PROC_INGRESO_ARTS_SERVICIO_SEP`, webservice
  `Insertar_Art_Ind`, JS `agregarIndividual()` en `eventos/100384964-FORM_SCRIPTS.js`.

**Tools MCP para el cambio estructural**: `agregar_parametro_webservice` sobre `Insertar_Art_Ind` (agrega
`@COD_LISTA_PRECIO_ARTICULO`). El resto (JS de evento ya existente) se edita directo por ser evento ya
existente.

**Cambios de BD** (vía script en `db-scripts/`, requiere confirmación explícita del desarrollador):
- Modificación de `PROC_INGRESO_ARTS_SERVICIO_SEP` (agrega parámetro + nueva fuente de resolución de
  moneda). Script en `db-scripts/funeraria_art/pendientes/`.

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna — `Insertar_Art_Ind` ya
está declarado como dependencia de `funeraria_art`.

**Impacto de modificar `PROC_INGRESO_ARTS_SERVICIO_SEP`** (agrega parámetro de entrada → riesgo ALTO
por tabla de `JKMT_DONDE_SE_USA`, aunque el riesgo real es bajo: el parámetro es nullable y los
llamadores existentes que no lo envíen reciben `NULL`, mismo comportamiento que hoy):
- `JKMT_DONDE_SE_USA('PROC_INGRESO_ARTS_SERVICIO_SEP', ...)` reporta 2 consumidores del webservice
  `Insertar_Art_Ind`: `abm/funeraria_art` (confirmado leyendo el JS real — `FORM_SCRIPTS.js`,
  `agregarIndividual()`) y `abm/llamada_art` (**no confirmado** — grep directo sobre el JS actual de
  `llamada_art`, incluidas todas sus funciones y el control `BTNAGREGARARTIND`, no encontró ninguna
  referencia a `Insertar_Art_Ind`; posible falso positivo de la búsqueda de texto sobre una versión
  vieja de un evento ya reemplazado, documentado como limitación conocida de `JKMT_DONDE_SE_USA`).
  Riesgo ALTO asumido por el tipo de cambio, con la salvedad de que un agregado de parámetro nullable al
  final de la firma no debería romper ningún llamador existente, confirme o no la segunda vía.
