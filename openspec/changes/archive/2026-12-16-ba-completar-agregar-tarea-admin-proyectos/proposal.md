**Tarea JKmate:** #7175 -- Terminar "Agregar tarea" en GRILLA_TAREAS del formulario Administrador de Proyectos (1002011598)

## Why

En el formulario `administrador_proyectos` (`1002011598`), agregar una tarea nueva a `GRILLA_TAREAS` desde el ícono "+" quedó a medio terminar: la fila nueva dispara un warning de DataTables en consola, tres columnas de la grilla (MODULO, SPRINT, ENTORNO) no se pueden editar como corresponde, y conviven dos funciones distintas de alta de fila sin que se haya decidido cuál es la vigente. El formulario no se puede dar por terminado para este flujo sin resolver esto.

## What Changes

- `eventos/1002011598-FORM_SCRIPTS.js`, función `agregarFilaGrilla(id)`: completar el objeto `row` con los campos que hoy faltan (`COD_SPRINT`, y cualquier otro que las columnas conviertan a SELECTDATASET) y resolver por qué `FuncionesGrillas.agregarFilaInline` dispara el warning de DataTables sobre la columna FECHA_INICIO (`CONTROL_GRID_100201966_14`, `COL_100201966_14`) — requiere investigar cómo arma `FuncionesGrillas`/DataTables el `data` de una celda de fecha en una fila agregada inline, no alcanza con completar el objeto JS.
- Columna MODULO (`CONTROL_GRID_100201966_1`): pasa de `COD_TIPO_CONTROL` 6 (STATIC) a 17 (SELECTDATASET), con dataset sobre `MODULOS_MODELOS` (clave `COD_MODULO`, descripción `NOMBRE_MODULO`), siguiendo el patrón ya usado por la columna Area (`CONTROL_GRID_100201966_16`) de la misma grilla.
- Columna SPRINT (`CONTROL_GRID_100201966_10`): pasa de `COD_TIPO_CONTROL` 6 (STATIC) a 17 (SELECTDATASET), con dataset sobre `PROYECTOS_SPRINTS` (clave `COD_SPRINT`, descripción `DESCRIPCION`), mismo patrón.
- Columna ENTORNO (`CONTROL_GRID_100201966_7`, ya tipo 17 SELECTDATASET sobre `PROC_GET_DOMINIO('ENTORNOS_PROCESOS')`): investigar por qué el selector no abre/no permite elegir valor al agregar una fila nueva — la función de alta hoy le asigna `";"` (vacío), a diferencia de lo que hacen las columnas ya funcionales.
- Confirmar y dejar sin ambigüedad cuál de las dos funciones de alta de fila es la vigente para este flujo: la función global `agregarFilaGrilla(id)` de `FORM_SCRIPTS.js` (dispara `BrowserDependencias`) vs. el botón nativo del framework (`FuncionesGrillas.agregarFilaGrilla('GRILLA_TAREAS','100201966')`, sin pasar por el browser). Si corresponde eliminar o deshabilitar una, se hace en este change.

## Capabilities

### New Capabilities
- `administrador_proyectos/alta-tarea-grilla-tareas`: cómo se agrega una tarea-actividad nueva a `GRILLA_TAREAS` (origen vía `BrowserDependencias`, campos con los que se completa la fila, columnas editables como select, y cuál de las dos funciones de alta es la vigente).

### Modified Capabilities
(ninguna: no hay specs previos de esta capability)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1002011598-administrador_proyectos/` (ya montado/tomado en esta instancia).
  - `eventos/1002011598-FORM_SCRIPTS.js`: edición directa del evento existente (función `agregarFilaGrilla`, y la que se deshabilite/elimine si corresponde).
  - Tools MCP de estructura: `modificar_columna_grilla` sobre `CONTROL_GRID_100201966_1` (MODULO) y `CONTROL_GRID_100201966_10` (SPRINT) para cambiar `COD_TIPO_CONTROL` y agregar `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET`. Posible ajuste de propiedad del control `GRILLA_TAREAS` (`COD_PROCESO_SISTEMA_CONTROL` 100201966) si se decide deshabilitar el botón nativo de alta — a confirmar con `modificar_control` durante la implementación.
  - `compilar_y_previsualizar` obligatorio después de los cambios de estructura.
- **Cambios de BD:** sin cambios de esquema. No se tocan SPs ni tablas — los datasets de las columnas SELECTDATASET son SQL embebido en la columna de grilla, no un objeto de base nuevo.
- **Dependencias nuevas:** ninguna (no se agrega ningún webservice/browser/reporte; se sigue usando `BrowserDependencias`, ya linkeado).
