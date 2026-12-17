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

- Configurar `CAMPO="COD_ACTIVIDAD"` en `CONTROL_GRID_100201966_12` de `GRILLA_TAREAS`
  (`COD_PROCESO_SISTEMA_CONTROL` 100201966), igualando su `TITULO` y el campo que ya usa la columna
  visible `CONTROL_GRID_100201966_5`.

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
- **Control**: `GRILLA_TAREAS` (`COD_PROCESO_SISTEMA_CONTROL` 100201966), columna oculta
  `CONTROL_GRID_100201966_12`.
- **Tool MCP**: `modificar_columna_grilla` (actualizar la propiedad `CAMPO`), seguido del protocolo
  obligatorio `compilar_y_previsualizar` y relectura fresca de `form.json`/`form.html` para ese `ID`.
- **Base de datos**: sin cambios de esquema. No hay tasks de BD en este change.
- **JS de eventos**: sin cambios (`agregarFilaGrilla`/`llenarGrillaTareas` en
  `eventos/1002011598-FORM_SCRIPTS.js` ya arman los datos correctamente; el problema es solo de
  configuración de la columna).
- **Dependencias**: ninguna nueva a declarar en `dependencias/dependencias.json`.
