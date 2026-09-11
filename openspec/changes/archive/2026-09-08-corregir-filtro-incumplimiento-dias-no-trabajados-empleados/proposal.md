**Tarea JKmate:** #5948 -- Corregir filtro de la grilla en dias_no_trabajados_empleados (mostrar incumplimientos, no excesos)

## Why

En el formulario "Gestión de días no trabajados empleados"
(`abm/dias_no_trabajados_empleados`), el checkbox "Solo días no trabajados" filtra la
grilla de control de trabajo de forma incorrecta: solo capta ausencias totales (0
minutos trabajados) y, con el checkbox destildado, no aplica ningún filtro y muestra
también a los empleados que superaron su horario. El usuario necesita ver únicamente
los incumplimientos reales (trabajaron menos de lo esperado), sin importar si la falta
es total o parcial.

## What Changes

- Corregir el filtro SSQL del webservice `DiasNoTrabajadosEmpleados`
  (`COD_METODO_WEBSERVICE` 1125058) para que use `MINUTOS_TRABAJADOS <
  MINUTOS_A_TRABAJAR` en lugar del actual `MINUTOS_TRABAJADOS = 0`.
- No se modifica el webservice `ControlTrabajoEmpleados` (1125059): su comportamiento
  de listar todos los registros sin filtro, para cuando el checkbox está destildado,
  queda igual (es el criterio de aceptación de "no ver afectado el flujo sin
  checkbox").
- No se modifica `PROC_GET_CONTROL_TRABAJO` ni ninguna columna de la grilla
  `GRILLA_CONTROL_TRABAJO`.

## Capabilities

### New Capabilities
- `dias_no_trabajados_empleados/filtro-incumplimiento-horario`: comportamiento del
  filtro de la grilla de control de trabajo cuando el checkbox "Solo días no
  trabajados" está activo -- debe mostrar solo empleados con incumplimiento de
  horario (parcial o total), nunca excesos.

### Modified Capabilities
(ninguna -- no existe spec previa para este formulario)

## Impact

- **Formulario afectado**: `abm/dias_no_trabajados_empleados` (`COD_PROCESO_SISTEMA`
  1125015051). No se modifican controles ni columnas de grilla, solo el SSQL de un
  webservice ya vinculado al formulario.
- **Tools MCP para el cambio estructural**: `modificar_webservice` (o la tool
  equivalente para editar el SSQL de `DiasNoTrabajadosEmpleados`,
  `COD_METODO_WEBSERVICE` 1125058) seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema. El SSQL vive en la definición del
  webservice (editado vía tool MCP), no en un stored procedure ni objeto de base --
  no aplica el flujo de `db-scripts/`.
- **Dependencias nuevas**: ninguna -- el webservice ya está linkeado al formulario en
  `dependencias/dependencias.json`.
