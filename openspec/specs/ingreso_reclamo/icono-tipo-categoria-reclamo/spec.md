# icono-tipo-categoria-reclamo Specification

## Purpose

Garantiza que las tarjetas de tipo y de categoría de reclamo en `abm/ingreso_reclamo` no muestren el
ícono roto del navegador cuando `ICONO` no tiene valor cargado, alineando su comportamiento con el ya
exigido para subcategorías.

## Requirements

### Requirement: Sin ícono roto en la tarjeta de tipo de reclamo

El sistema NO DEBE mostrar el ícono roto del navegador en la tarjeta de tipo generada por
`crearListadoTiposReclamos` (`eventos/1002011566-FORM_SCRIPTS.js`) cuando el `ICONO` de ese tipo en
`TIPOS_CATEGORIAS_MENSAJES` (devuelto por `getTipoCategoriaFormReclamos` /
`PROC_GET_TIPO_CAT_MENSAJE_X_COD`) es `null`/`undefined`/vacío.

#### Scenario: Tipo sin ICONO cargado no muestra imagen rota
- **WHEN** el usuario carga el asistente de `abm/ingreso_reclamo` y el webservice
  `getTipoCategoriaFormReclamos` devuelve un tipo cuyo `ICONO` es `null`
- **THEN** la tarjeta de ese tipo se muestra sin el ícono roto del navegador (sin bloque de imagen
  para ese tipo), mostrando igual su `DESCRIPCION`

#### Scenario: Tipo con ICONO cargado sigue mostrando su imagen
- **WHEN** el usuario carga el asistente de `abm/ingreso_reclamo` y el webservice
  `getTipoCategoriaFormReclamos` devuelve un tipo cuyo `ICONO` tiene una ruta válida
- **THEN** la tarjeta de ese tipo muestra la imagen correspondiente a esa ruta, igual que antes de
  este change

### Requirement: Sin ícono roto en la tarjeta de categoría de reclamo

El sistema NO DEBE mostrar el ícono roto del navegador en la tarjeta de categoría generada por
`crearListadoCategoriasReclamos` (`eventos/1002011566-FORM_SCRIPTS.js`) cuando el `ICONO` de esa
categoría en `CAT_MENSAJE` (devuelto por `getCategoriasFormReclamos` /
`PROC_GET_CAT_MENS_X_ORI_TIP`) es `null`/`undefined`/vacío.

#### Scenario: Categoría sin ICONO cargado no muestra imagen rota
- **WHEN** el usuario hace click en un tipo y el webservice `getCategoriasFormReclamos` devuelve una
  categoría cuyo `ICONO` es `null`
- **THEN** la tarjeta de esa categoría se muestra sin el ícono roto del navegador (sin bloque de
  imagen para esa categoría), mostrando igual su `CATEGORIA`

#### Scenario: Categoría con ICONO cargado sigue mostrando su imagen
- **WHEN** el usuario hace click en un tipo y el webservice `getCategoriasFormReclamos` devuelve una
  categoría cuyo `ICONO` tiene una ruta válida
- **THEN** la tarjeta de esa categoría muestra la imagen correspondiente a esa ruta, igual que antes
  de este change
