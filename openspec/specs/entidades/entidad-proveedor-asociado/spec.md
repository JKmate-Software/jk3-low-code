# entidades/entidad-proveedor-asociado Specification

## Purpose

Permite asociar un proveedor (`PROVEEDORES`) a una entidad desde el ABM de Entidades, guardándolo en
`ENTIDADES.COD_PROVEEDOR`, y verlo al consultar o editar la entidad.

## Requirements

### Requirement: Selector de proveedor en Datos generales
El formulario `abm/ENTIDADES` SHALL mostrar, dentro de la solapa "Datos generales"
(`container_datos`), un control SELECT AJAX titulado "Proveedor" ligado al campo
`ENTIDADES.COD_PROVEEDOR`, cuyas opciones salen de `PROC_GET_PROVEEDORES_X_NOM` (clave
`COD_PROVEEDOR`, descripción `RAZON_SOCIAL`).

#### Scenario: El control aparece en la solapa Datos generales
- **WHEN** el usuario abre el formulario `abm/ENTIDADES` y va a la solapa "Datos generales"
- **THEN** ve el desplegable "Proveedor" junto a "Empleado responsable" y "Lista de Precios"

#### Scenario: Búsqueda de proveedor al tipear
- **WHEN** el usuario tipea parte de la razón social de un proveedor en el desplegable "Proveedor"
- **THEN** el desplegable lista los proveedores de `PROC_GET_PROVEEDORES_X_NOM` que coinciden, con
  su razón social

### Requirement: Grabación del proveedor asociado
Al grabar una entidad, el sistema SHALL persistir en `ENTIDADES.COD_PROVEEDOR` el `COD_PROVEEDOR`
elegido en el desplegable "Proveedor"; el campo es opcional y sin selección SHALL grabarse `NULL`.

#### Scenario: Alta o modificación con proveedor elegido
- **WHEN** el usuario elige un proveedor en "Proveedor" y graba la entidad
- **THEN** `ENTIDADES.COD_PROVEEDOR` de esa entidad queda con el `COD_PROVEEDOR` elegido

#### Scenario: Grabación sin proveedor
- **WHEN** el usuario graba una entidad sin elegir proveedor
- **THEN** la grabación se completa sin error de validación y `ENTIDADES.COD_PROVEEDOR` queda en `NULL`

#### Scenario: Edición de una entidad con proveedor cargado
- **WHEN** el usuario abre una entidad que ya tiene `COD_PROVEEDOR` cargado
- **THEN** el desplegable "Proveedor" muestra la razón social de ese proveedor, aunque esté
  inhabilitado (`FECHA_INHABILITACION` no nula)
