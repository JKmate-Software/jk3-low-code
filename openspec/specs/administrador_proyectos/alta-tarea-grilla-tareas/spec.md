# alta-tarea-grilla-tareas Specification

## Purpose

Define cómo se agrega una tarea-actividad nueva a `GRILLA_TAREAS` del formulario Administrador de
Proyectos sin errores de grilla y con las columnas correspondientes editables como selección.

## Requirements

### Requirement: Alta de fila en GRILLA_TAREAS sin warnings de grilla
Al confirmar una tarea-actividad en `BrowserDependencias` desde el ícono "+" de `GRILLA_TAREAS`, la
función `agregarFilaGrilla` SHALL agregar la fila con `FuncionesGrillas.agregarFilaInline` sin que la
grilla emita ningún warning de DataTables en consola, incluida la columna FECHA_INICIO
(`CONTROL_GRID_100201966_14`) y las columnas ocultas `CONTROL_GRID_100201966_12` (duplicado oculto de
`COD_ACTIVIDAD`), `_13` (`COD_TAREA`), `_18` (`COD_USUARIO_RESPONSABLE_JK`) y `_19`
(`COD_USUARIO_RESPONSABLE_EMP`).

Las 4 columnas ocultas duplicadas (`_12`, `_13`, `_18`, `_19`) SHALL usar un campo de datos propio
(`DUP_OCULTO_ACTIVIDAD`, `DUP_OCULTO_TAREA`, `DUP_OCULTO_USUARIO_JK`, `DUP_OCULTO_USUARIO_EMP`),
nunca el mismo `CAMPO` que su combo `SELECT2AJAX` visible hermano (`_5`, `_4`, `_8`, `_9`). El valor
real que consume cada combo (`COD_TAREA`, `COD_ACTIVIDAD`, `COD_USUARIO_RESPONSABLE_JK`,
`COD_USUARIO_RESPONSABLE_EMP`) SHALL mantenerse siempre en su formato original `"id;label"` — nunca
reemplazarlo por el ID crudo — porque el combo `SELECT2AJAX` lo necesita así para poder
inicializarse y responder a la selección del usuario.

> **Limitación conocida, no resuelta por este change**: se confirmó en implementación (ver
> `design.md` - Risks) que el warning y un bug asociado de templating (`&comilla;&comilla;` visible
> en el editor inline de Fecha Fin) vienen del template `MACRO:"DATE"` del framework para columnas de
> grilla de fecha — no depende de `COD_TIPO_CONTROL` (18 vs 27 compilan igual) y no hay forma de
> corregirlo desde la configuración de la columna o el evento de este formulario. Queda fuera de
> alcance de este change; requiere intervención a nivel del framework (fuera de este repo).

#### Scenario: Alta de tarea-actividad sin warning de DataTables
- **WHEN** el usuario clickea el ícono "+" de `GRILLA_TAREAS`, elige una tarea/actividad en
  `BrowserDependencias` y confirma
- **THEN** la fila se agrega a `GRILLA_TAREAS` y la consola del navegador no muestra ningún
  "DataTables warning"
- **NOTA**: este escenario no se cumple completamente; confirmado con el desarrollador que la causa
  de la columna FECHA_INICIO (template `MACRO:"DATE"` del framework) se documenta como bug de
  framework fuera de alcance, no como regresión de este change. La causa adicional de las columnas
  ocultas `CONTROL_GRID_100201966_12/13/18/19` (sin `CAMPO`) queda resuelta por este change, dándole a
  cada una un campo de datos propio (no el del combo visible hermano).

#### Scenario: Selección de Actividad/Tarea/Usuario Responsable sin romper el combo
- **WHEN** el usuario agrega una fila con `BrowserDependencias`, o abre/selecciona/cambia un valor en
  los combos de Tarea, Actividad, Usuario Responsable JK o Usuario Responsable EMP de una fila de
  `GRILLA_TAREAS`
- **THEN** el combo se abre, permite buscar y seleccionar normalmente, sin error de "control
  asociado" ni `TypeError` en consola, y al guardar la fila el webservice `actualizaProyectosTareasAct`
  recibe el ID numérico real (nunca `NaN`)

### Requirement: Columnas editables como selección
Las columnas MODULO (`CONTROL_GRID_100201966_1`) y SPRINT (`CONTROL_GRID_100201966_10`) de
`GRILLA_TAREAS` SHALL ser editables mediante un control de selección (SELECTDATASET,
`COD_TIPO_CONTROL` 17) con las opciones del catálogo correspondiente, en vez de un campo de solo
lectura (STATIC, `COD_TIPO_CONTROL` 6).

#### Scenario: Editar MODULO como selección
- **WHEN** el usuario edita la celda MODULO de una fila de `GRILLA_TAREAS`
- **THEN** se despliega un selector con las opciones de `MODULOS_MODELOS`, no un campo de texto de
  solo lectura

#### Scenario: Editar SPRINT como selección
- **WHEN** el usuario edita la celda SPRINT de una fila de `GRILLA_TAREAS`
- **THEN** se despliega un selector con las opciones de `PROYECTOS_SPRINTS`, no un campo de texto de
  solo lectura

### Requirement: Selector de ENTORNO funcional en fila agregada
La columna ENTORNO (`CONTROL_GRID_100201966_7`) SHALL permitir elegir un valor también en una fila
recién agregada por `agregarFilaGrilla`, no solo en filas ya cargadas desde base de datos.

#### Scenario: Elegir entorno en una fila nueva
- **WHEN** el usuario agrega una tarea-actividad nueva a `GRILLA_TAREAS` y abre el selector de
  ENTORNO de esa fila
- **THEN** el selector despliega las opciones del dominio `ENTORNOS_PROCESOS` y permite elegir una

### Requirement: Una única función vigente de alta de fila
`GRILLA_TAREAS` SHALL exponer una única forma de agregar una tarea-actividad nueva. Si conviven la
función global `agregarFilaGrilla(id)` (vía `BrowserDependencias`) y el alta nativa del framework
(`FuncionesGrillas.agregarFilaGrilla`), una de las dos SHALL quedar deshabilitada o eliminada.

#### Scenario: Un solo camino de alta disponible
- **WHEN** el usuario intenta agregar una tarea-actividad a `GRILLA_TAREAS` por cualquier control
  visible del formulario (ícono "+" o botón nativo de la grilla, el que quede vigente)
- **THEN** solo un control de alta está presente y visible, y ese control sigue el flujo vía
  `BrowserDependencias`
