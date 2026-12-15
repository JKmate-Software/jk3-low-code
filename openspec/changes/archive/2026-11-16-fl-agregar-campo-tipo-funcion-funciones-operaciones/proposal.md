**Tarea JKmate:** #6815 -- Agregar campo TIPO_FUNCION en ABM de Funciones Operaciones

## Why

La tabla `FUNCIONES_OPERACIONES_SERV_SEP` ya tiene la columna `TIPO_FUNCION`, pero el ABM
`abm/funcionesOperaciones` (formId `1118515012`) no la expone: no existe ningún control asociado.
El dominio `TIPO_FUNCION` ya tiene valores cargados (ACOMPAÑANTE, CONDUCTOR, CONDUCTOR MINIBUS,
CONDUCTOR PORTA CORONA, SOLDADOR), así que hoy no hay forma de clasificar una función de operación
por su tipo desde el formulario.

## What Changes

- Agregar al formulario `abm/funcionesOperaciones` un control select ajax (SELECTDATASET) para
  `TIPO_FUNCION`, siguiendo el mismo patrón que el control existente `OPERACION`
  (`CONTROL_FORM_11185452`, `COD_TIPO_CONTROL` 17): dataset propio con `SELECT * FROM
  PROC_GET_DOMINIO('TIPO_FUNCION')`, usando `CADENA` como clave y como descripción.

## Capabilities

### New Capabilities
- `funciones_operaciones/tipo-funcion-operacion`: clasificación de una función de operación por
  tipo (`TIPO_FUNCION`), cargada desde el dominio `TIPO_FUNCION` vía `PROC_GET_DOMINIO`.

### Modified Capabilities
(ninguna: no se modifica el comportamiento de ningún control existente)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1118515012-funcionesOperaciones` (`abm/funcionesOperaciones`).
- **Tools MCP**: `crear_control` (control nuevo `TIPO_FUNCION`, tipo SELECTDATASET) +
  `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema (la columna `TIPO_FUNCION` ya existe en
  `FUNCIONES_OPERACIONES_SERV_SEP`, y el dominio `TIPO_FUNCION` ya existe en `DOMINIOS` con 5
  valores). No hace falta ningún script en `db-scripts/`.
- **Dependencias nuevas**: ninguna. El dataset del control es un `SELECT` directo embebido en el
  control (mismo patrón que `OPERACION`), no un webservice/browser/reporte linkeado, así que no
  aplica declarar nada en `dependencias/dependencias.json`.
