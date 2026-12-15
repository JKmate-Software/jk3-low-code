**Tarea JKmate:** #6974 — Completar Administrador de Proyectos 1002011598: linkear webservices y browser, y renombrar "Proyectos"

## Why

El formulario Administrador de Proyectos (`1002011598`) solo tiene linkeado
`getTareasXProyectosFormAdminProy`. Los 4 stored procedures que le faltaban
(`PROC_GET_SPRINT_X_PROYECTO`, `PROC_GET_USUARIOS_X_PROYECTO`,
`PROC_ACT_PROYEC_TAREAS_ACTIV` y `PROC_AM_SPRINTS_TAREAS_ACTIV`) ya se crearon el
2026-11-26, pero sus webservices todavía no están linkeados al formulario ni al browser
de dependencias — hoy las solapas (Sprint, Dependencias, Documentos, Usuarios) y el
botón Guardar no funcionan.

## What Changes

- Linkear al formulario `1002011598` los webservices `getSprintsXTareasFormAdminProy`,
  `getDependenciasXTareasFormAdminProy`, `getDocumentosXTareasFormAdminProy`,
  `getUsuariosXTareasFormAdminProy`, `getTareasActividadesFormAdminProy`,
  `getSprintXProyectoFormAdminProy`, `actualizaProyectosTareasAct` y
  `actualizarSprintsTareasAct`.
- Linkear el browser `BrowserDependencias` al formulario `1002011598`.
- Probar de punta a punta: filtros, grilla, las 4 solapas, Guardar y Actualizar.
- Renombrar el formulario `1111111644` de "Proyectos" a "Procesos de Proyectos" (cambio
  cosmético de título, sin impacto en su comportamiento ni su spec).

## Capabilities

### New Capabilities
- `administrador_proyectos/vinculacion-webservices-browser`: que el formulario
  `1002011598` tenga linkeados todos los webservices y el browser que sus controles y
  eventos ya invocan, para que carguen las 4 solapas y funcionen Guardar/Actualizar.

### Modified Capabilities
(ninguna — el rename de `1111111644` es un cambio de título de formulario, sin
requirements de comportamiento asociados en `openspec/specs/`)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1002011598-administrador_proyectos/` (checkout
  montado en esta instancia).
- **Tools MCP**: `linkear_webservice_formulario` (x8) y `linkear_browser_formulario` para
  `BrowserDependencias`, seguido de `compilar_y_previsualizar`. El rename de
  `1111111644` usa `modificar_control`/propiedad de título del formulario vía la tool MCP
  correspondiente (formulario no está montado en este checkout — confirmar disponibilidad
  antes de aplicar).
- **Cambios de BD**: sin cambios de esquema — los 4 SP ya existen (creados 2026-11-26).
- **Dependencias nuevas a declarar**: los 8 webservices y `BrowserDependencias` se agregan
  a `JK3-ADA/Forms/1002011598-administrador_proyectos/dependencias/dependencias.json`
  como parte de este mismo change (es el propósito del change, no un hallazgo incidental
  a confirmar aparte).
