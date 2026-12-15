# Proposal

## Why

En `abm/reclasificar_art_comprobantes_proveedores`, el combo de artículo (`selArticulo`) muestra solo la
descripción. Hay artículos con descripciones parecidas o repetidas, y el operador los identifica por el
código (`AF-0580`, `LIMP-0108`), que hoy no se ve ni se puede buscar.

## What Changes

- El SELECT AJAX `selArticulo` (control 1708697) muestra cada artículo como `COD_ARTICULO - DESCRIPCION`
  (p. ej. `AF-0580 - CAMARAS INFRAROJAS DE 24 LETS DE 3.5-0019`) y busca también por el código.
- El valor del combo sigue siendo `COD_ARTICULO`: el filtro `P_COD_ARTICULO` que manda
  `FORM_SCRIPTS.js` a `PROC_INS_SEMI_CORR_IVA_PROV` no cambia.
- El orden de la lista sigue siendo por descripción.

## Capabilities

### New Capabilities

_Ninguna._

### Modified Capabilities

- `reclasificar_art_comprobantes_proveedores/correccion-iva-renglones`: se agrega el requisito de cómo
  se muestra y se busca el artículo en el filtro del formulario.

## Impact

- **Formulario**: `JK3-ADA/Forms/170861002-reclasificar_art_comprobantes_proveedores/`, control
  `selArticulo` (1708697, `COD_TIPO_CONTROL` 17): cambian `DATASET` y `CAMPO_DESC_DATASET`.
  Ningún evento cambia.
- **Tools MCP**: `modificar_control` (con `DATASET`, `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` en una
  sola llamada) y `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. `PROC_GET_ARTICULOS` se sigue usando tal cual (es genérico y lo usan
  otros formularios), sin modificarlo: no aplica `JKMT_DONDE_SE_USA`.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
