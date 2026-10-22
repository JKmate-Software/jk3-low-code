# observaciones-tipo-reclamo Specification

## Purpose

Permite que el campo `OBSERVACIONES` de `TIPOS_CATEGORIAS_MENSAJES` se muestre en la tarjeta de "tipo"
del asistente de `abm/ingreso_reclamo`, en vez de quedar mudo o mostrar el texto `"undefined"`.

## Requirements

### Requirement: Texto de observaciones visible en la tarjeta de tipo
El sistema DEBE mostrar, en la tarjeta de tipo generada por `crearListadoTiposReclamos`
(`eventos/1002011566-FORM_SCRIPTS.js`), el valor de `OBSERVACIONES` de `TIPOS_CATEGORIAS_MENSAJES`
para ese tipo, cuando ese campo tiene contenido cargado.

#### Scenario: Tipo con OBSERVACIONES cargado
- **WHEN** el usuario carga el asistente de `abm/ingreso_reclamo` y el webservice
  `getTipoCategoriaFormReclamos` devuelve un tipo cuyo `OBSERVACIONES` en `TIPOS_CATEGORIAS_MENSAJES`
  tiene texto
- **THEN** la tarjeta de ese tipo muestra ese texto junto a su `DESCRIPCION`

### Requirement: Sin texto "undefined" cuando no hay observaciones cargadas
El sistema NO DEBE mostrar el string `"undefined"` (ni ningún otro texto generado por un valor
`null`/`undefined` de JavaScript) en la tarjeta de tipo cuando `OBSERVACIONES` no tiene contenido
cargado para ese tipo.

#### Scenario: Tipo sin OBSERVACIONES cargado
- **WHEN** el usuario carga el asistente de `abm/ingreso_reclamo` y el webservice
  `getTipoCategoriaFormReclamos` devuelve un tipo cuyo `OBSERVACIONES` en `TIPOS_CATEGORIAS_MENSAJES`
  es `null`
- **THEN** la tarjeta de ese tipo muestra su `DESCRIPCION` (y, si tiene, su `ICONO`) sin ningún texto
  adicional visible en el lugar de `OBSERVACIONES`

### Requirement: El procedure de tipos expone la columna OBSERVACIONES
El stored procedure `PROC_GET_TIPO_CAT_MENSAJE_X_COD` DEBE incluir `OBSERVACIONES` entre las columnas
que devuelve para cada tipo, manteniendo el mismo filtro por `COD_ORIGEN_MENSAJE` y el mismo join
contra `CAT_MENSAJE_ORIGENES_MENSAJES`/`CAT_MENSAJE` que ya tiene.

#### Scenario: Consulta directa al procedure devuelve OBSERVACIONES
- **WHEN** se invoca `PROC_GET_TIPO_CAT_MENSAJE_X_COD` con un `COD_ORIGEN_MENSAJE` que matchea al menos
  un tipo
- **THEN** cada fila devuelta incluye la columna `OBSERVACIONES` con el valor real de
  `TIPOS_CATEGORIAS_MENSAJES` para ese tipo (texto cargado, o `null` si no tiene)
