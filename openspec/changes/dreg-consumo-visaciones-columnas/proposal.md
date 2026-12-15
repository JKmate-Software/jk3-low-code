# Proposal

## Why

En "Consulta Mostrador Servicios Sociales" (`abm/ConsultaMostradorServiciosSociales`, `COD_PROCESO_SISTEMA` 1000010134), pestaña **Consumo Visaciones**, la grilla `GRILLA_TAZA_USO` (100801122) muestra Expediente, Cód. Atención y Tipo Atención al entrar, pero al listar el consumo se ocultan. En promed-test esas tres columnas están definidas con `OCULTA = 1` (ningún JS las oculta). PROMED pide mantenerlas visibles.

## What Changes

- Poner `OCULTA = 0` en las columnas de `GRILLA_TAZA_USO`: Expediente (68893, campo `CODIGO`), Cód. Atención (68895, `COD_ATENCION`) y Tipo Atención (68896, `TIPO_ATENCION`), para todos los proyectos que comparten el formulario (AMSA, ODONTOS, FUTURO, PARAGUAY).
- Sin cambios de JS ni de BD.
- Fuera de alcance: `DIV_FILTRO_VISA` (se oculta a propósito fuera de PRJ_AMSA) y las demás columnas ocultas de la grilla (Fecha / Hora Alta, códigos de convenio/plan/prestador).
- **A confirmar con el cliente:** que "pestañas" se refiere a estas tres columnas y no al panel de filtros.

## Capabilities

### New Capabilities
- `consulta_mostrador_servicios_sociales/consumo-visaciones-columnas`: qué columnas muestra la grilla de consumo de visaciones.

### Modified Capabilities
<!-- Ninguna: no hay requisito previo sobre estas columnas. -->

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/` (grilla `GRILLA_TAZA_USO`).
- **Tools MCP:** `modificar_columna_grilla` (3 columnas); `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
- **Riesgo:** bajo a medio. El cambio aplica a todos los proyectos; la grilla ya tiene ~40 columnas y en PRJ_AMSA usa `table-layout: fixed` con columnas redimensionables. Los SP `PROC_GET_ART_VISACIONES` y `PROC_GET_ART_VISACIONES_SIMPLE` deben devolver `CODIGO`, `COD_ATENCION` y `TIPO_ATENCION` (no verificado).
- **Trazabilidad:** sin tarea ni ticket asociados.
