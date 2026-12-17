## MODIFIED Requirements

### Requirement: Alta de fila en GRILLA_TAREAS sin warnings de grilla
Al confirmar una tarea-actividad en `BrowserDependencias` desde el ícono "+" de `GRILLA_TAREAS`, la
función `agregarFilaGrilla` SHALL agregar la fila con `FuncionesGrillas.agregarFilaInline` sin que la
grilla emita ningún warning de DataTables en consola, incluida la columna FECHA_INICIO
(`CONTROL_GRID_100201966_14`) y la columna oculta `CONTROL_GRID_100201966_12` (duplicado oculto de
`COD_ACTIVIDAD`).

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
  framework fuera de alcance, no como regresión de este change. La causa adicional de la columna
  oculta `CONTROL_GRID_100201966_12` (sin `CAMPO`) queda resuelta por este change.
