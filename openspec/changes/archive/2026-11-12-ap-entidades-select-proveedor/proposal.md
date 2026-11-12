**Tarea JKmate:** #6787 -- Agregar SELECT AJAX Proveedor (COD_PROVEEDOR) en solapa Datos generales del ABM ENTIDADES

# Proposal

## Why

La tabla `ENTIDADES` ya tiene la columna `COD_PROVEEDOR` (FK `FK_ENTIDADES_PROV` → `PROVEEDORES`),
pero el formulario `abm/ENTIDADES` (1111111503) no expone ningún control para cargarla: hoy no hay
forma de asociar un proveedor a una entidad desde la pantalla (en DESARROLLO, 0 entidades tienen
proveedor cargado). Pedido para el cliente Tepic.

## What Changes

- Nuevo control SELECT AJAX (`COD_TIPO_CONTROL` 17) "Proveedor", ligado al campo `COD_PROVEEDOR`,
  dentro de la solapa **Datos generales** (`container_datos`), en la columna derecha
  (`CONTROL_FORM_111121709`) junto a los otros desplegables (`Empleado responsable`,
  `Lista de Precios`).
- El desplegable se llena desde el SP existente `PROC_GET_PROVEEDORES_X_NOM` (vía `DATASET`), sin
  modificarlo.
- El campo es opcional (la columna admite `NULL`).

Se verificó que el control **no existe** hoy en el formulario (ningún control ni columna con
`CAMPO` = `COD_PROVEEDOR` en `form.json`), así que no aplica la rama "moverlo a Datos generales"
del pedido.

## Capabilities

### New Capabilities
- `entidades/entidad-proveedor-asociado`: carga y visualización del proveedor asociado a una
  entidad desde el ABM de Entidades.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1111111503-ENTIDADES/` (`abm/ENTIDADES`).
- **Tools MCP**: `crear_control` (y `mover_control` si `crear_control` pisa el `ORDEN`),
  `compilar_y_previsualizar`.
- **BD**: sin cambios de esquema. Se usa `PROC_GET_PROVEEDORES_X_NOM` tal cual (solo lectura); no se
  modifica ningún objeto existente, por lo que no corresponde análisis `JKMT_DONDE_SE_USA`.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json` (el `DATASET` de un SELECT
  AJAX no es un webservice linkeado; mismo patrón que `CONTROL_FORM_111749436`).
- **Grabación**: el formulario está ligado a la tabla `ENTIDADES` (`NOMBRE_TABLA`), así que el valor
  se persiste por el mecanismo estándar del ABM, sin eventos nuevos.
