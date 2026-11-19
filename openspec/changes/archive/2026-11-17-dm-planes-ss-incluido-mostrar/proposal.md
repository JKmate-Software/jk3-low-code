## Why

En el ABM de planes de servicios sociales, la grilla de la pestaña "Caracteristicas" solo permite
asociar características (`DETALLES_PLAN_SERV_SOC`) a un plan, pero no marcar si la característica está
incluida ni si se muestra. `DETALLES_PLANES_SS` ya tiene las columnas `INCLUIDO` y `MOSTRAR`, y
`PROC_GET_DETALLES_PLANESSS` ya filtra por `MOSTRAR = 1`: sin forma de cargar `MOSTRAR` desde el ABM,
las características no llegan a la cotización ni a la venta (en DESARROLLO las 55 filas tienen
`MOSTRAR = 0`).

## What Changes

- Agregar a la grilla `CONTROL_FORM_111747240` (pestaña "Caracteristicas", tabla `DETALLES_PLANES_SS`)
  del formulario `abm/plan_servicios_sociales` dos columnas check editables que graban:
  - "Incluido" → `INCLUIDO`
  - "Mostrar" → `MOSTRAR`
- Sin cambios de esquema ni de stored procedures.

## Capabilities

### New Capabilities
- `plan_servicios_sociales/caracteristicas-incluido-mostrar`: marcar, por cada característica asociada
  a un plan de servicios sociales, si está incluida y si se muestra.

### Modified Capabilities

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/100841039-plan_servicios_sociales/` (`abm/plan_servicios_sociales`),
  grilla `CONTROL_FORM_111747240` dentro de la pestaña `CONTROL_FORM_111747238`.
- **Tools MCP**: `agregar_columna_grilla` (dos veces) y `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema. `DETALLES_PLANES_SS.INCLUIDO` y `DETALLES_PLANES_SS.MOSTRAR`
  ya existen (`SMALLINT`, nullable). `PROC_GET_DETALLES_PLANESSS` no se modifica.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Efecto aguas abajo (sin cambio de código)**: lo que se marque en "Mostrar" pasa a verse en los
  formularios que leen `PROC_GET_DETALLES_PLANESSS` vía `ws_crm_obtener_detalles_planes`:
  `abm/crm_cotizar_ss`, `abm/sf_paso1` y `abm/vss_paso2` (`FORM_SCRIPTS`), que ya filtran por
  `MOSTRAR = 1`.
- **Fuera de alcance**: que `PROC_GET_DETALLES_PLANESSS` devuelva la columna `INCLUIDO` real (hoy la
  calcula como 1 por existir la fila).
