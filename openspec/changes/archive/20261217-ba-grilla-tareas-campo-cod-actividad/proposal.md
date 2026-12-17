**Tarea JKmate:** #7286 -- Error DataTables por columna sin CAMPO en grilla de tareas de
Administrador de Proyectos

## Why

Al agregar una tarea-actividad en `GRILLA_TAREAS` del formulario Administrador de Proyectos
(`abm/administrador_proyectos`), la consola del navegador muestra múltiples warnings de DataTables
("Requested unknown parameter 'COL_100201966_12' for row 0, column 12") porque la columna oculta
`CONTROL_GRID_100201966_12` (duplicado oculto de `COD_ACTIVIDAD`) no tiene la propiedad `CAMPO`
configurada. Sin `CAMPO`, DataTables genera un nombre de parámetro automático que nunca existe en los
datos de la fila, y repite el warning en cada fila agregada o recargada.

## What Changes

- Configurar `CAMPO` en las 4 columnas ocultas de `GRILLA_TAREAS` (`COD_PROCESO_SISTEMA_CONTROL`
  100201966) que lo tenían vacío — duplicado oculto de cada combo `SELECT2AJAX` visible:
  `CONTROL_GRID_100201966_12` (duplica `_5`, Actividad), `_13` (duplica `_4`, Tarea),
  `_18` (duplica `_8`, Usuario Resp. JK), `_19` (duplica `_9`, Usuario Resp. EMP). En vez de igualar
  el `CAMPO` de la columna oculta al del combo visible, cada una apunta a un campo sintético propio
  (`DUP_OCULTO_ACTIVIDAD`, `DUP_OCULTO_TAREA`, `DUP_OCULTO_USUARIO_JK`, `DUP_OCULTO_USUARIO_EMP`,
  agregados en `llenarGrillaTareas`/`agregarFilaGrilla` como copia del valor del campo real) para que
  DataTables tenga un dato válido sin pisar el campo que usa el combo.
- **Hallazgo en implementación, descartado**: el intento inicial de igualar el `CAMPO` de la columna
  oculta al del combo visible, y más tarde el de sacarle a estos 4 campos el formato combinado
  `"id;label"` (pensando que el combo `SELECT2AJAX` necesitaba el ID crudo), rompían el combo:
  dejaba de poder abrirse/seleccionarse (confirmado en vivo con Usuario Responsable JK/EMP, que no
  tiene alta vía `BrowserDependencias` y se edita solo desde el combo inline). El combo necesita el
  dato tal cual en formato `"id;label"` para inicializarse — **no se tocó ese formato en ningún
  campo**; el fix quedó acotado a darle a la columna oculta un campo propio que no colisione con el
  del combo.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `administrador_proyectos/alta-tarea-grilla-tareas`: el requisito "Alta de fila en GRILLA_TAREAS sin
  warnings de grilla" documentaba solo la limitación conocida del template `MACRO:"DATE"` (columna
  FECHA_INICIO) como causa de warnings residuales. Este change cierra una causa adicional,
  independiente y ya identificada (columna oculta `CONTROL_GRID_100201966_12` sin `CAMPO`), que
  también disparaba warnings de DataTables en cada alta de fila.

## Impact

- **Formulario**: `JK3-ADA/Forms/1002011598-administrador_proyectos/` (`abm/administrador_proyectos`).
- **Control**: `GRILLA_TAREAS` (`COD_PROCESO_SISTEMA_CONTROL` 100201966), columnas ocultas
  `CONTROL_GRID_100201966_12`, `_13`, `_18`, `_19`.
- **Tool MCP**: `modificar_columna_grilla` (actualizar la propiedad `CAMPO` en las 4 columnas),
  seguido del protocolo obligatorio `compilar_y_previsualizar` y relectura fresca de
  `form.json`/`form.html` para esos `ID`.
- **Base de datos**: sin cambios de esquema. No hay tasks de BD en este change.
- **JS de eventos**: `eventos/1002011598-FORM_SCRIPTS.js` — `llenarGrillaTareas` agrega los 4 campos
  sintéticos (copia del campo real, sin tocar su formato); `agregarFilaGrilla` hace lo mismo al armar
  la fila nueva. `agregarFilaSubGrilla`, `eventos/1002011598-100201966-GRILLA_TAREAS_SELECCIONFILA.js`
  y `eventos/1002011598-100201987-BOTON_GUARDAR_CLICK.js` quedan sin cambios de fondo (siguen leyendo
  `COD_TAREA`/`COD_ACTIVIDAD`/etc. en su formato `"id;label"` original).
- **Dependencias**: ninguna nueva a declarar en `dependencias/dependencias.json`.
