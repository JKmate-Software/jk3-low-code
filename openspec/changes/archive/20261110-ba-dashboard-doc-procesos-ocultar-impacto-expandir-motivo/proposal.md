**Tarea JKmate:** #6751 — Dashboard documentación procesos: ocultar panel Impacto y expandir Motivo de tickets a col-12

## Why

En la vista "Prioridad por tickets" del dashboard `abm/dashboardDocumentacionProcesos`, el panel
"Impacto de lo documentado" todavía muestra datos mock (3 procesos de ejemplo estáticos) mientras se
define su fuente de datos real en una tarea futura. Mientras tanto, mostrarlo confunde al usuario
final con información de ejemplo no representativa, así que se pide ocultarlo temporalmente y que el
panel "Motivo de los tickets" —que sí muestra datos reales— aproveche el ancho completo de la fila.

## What Changes

- El panel "Impacto de lo documentado" (`HTMLBOX_PANEL_IMPACTO_DOCUMENTADO`, columna
  `COL_PANEL_IMPACTO_DASHD`) deja de mostrarse en pantalla. Se oculta/comenta sin eliminar el control
  de la base, para poder reactivarlo fácilmente a futuro.
- El panel "Motivo de los tickets" (`HTMLBOX_PANEL_MOTIVO_TICKETS`, columna
  `COL_PANEL_MOTIVO_DASHD`) cambia su `RESPONSIVE` de `col-md-4` a `col-12`, ocupando el ancho
  completo de la fila `FILA_PANELES_PRIORIDAD_DASHD`.
- No se modifica el contenido ni la lógica interna de ninguno de los dos paneles.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `dashboardDocumentacionProcesos/mock-vista-prioridad-tickets`: el segundo requirement (layout de
  los paneles "Impacto de lo documentado" col-md-8 + "Motivo de los tickets" col-md-4 lado a lado)
  cambia: el panel "Impacto de lo documentado" deja de ser visible y "Motivo de los tickets" pasa a
  `col-12`.

## Impact

- **Código/formulario afectado**: `abm/dashboardDocumentacionProcesos` (`COD_PROCESO_SISTEMA
  170771186`), fila `FILA_PANELES_PRIORIDAD_DASHD` (`COD_PROCESO_SISTEMA_CONTROL 170772669`),
  columnas `COL_PANEL_IMPACTO_DASHD` (170772670) y `COL_PANEL_MOTIVO_DASHD` (170772671).
- **Tools MCP**: `modificar_control` (ocultar/comentar `HTMLBOX_PANEL_IMPACTO_DOCUMENTADO` o su
  columna contenedora; cambiar `RESPONSIVE` de `COL_PANEL_MOTIVO_DASHD` a `col-12`) y
  `compilar_y_previsualizar` tras el cambio.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
