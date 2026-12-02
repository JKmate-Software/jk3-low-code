# Proposal

## Why

En el formulario "Articulos" (`abm/articulos`, `COD_PROCESO_SISTEMA` 1111111731), el botón **Incorporar Lista** registra la inserción en `AUDITORIA_DET_LISTA_PRECIO` sin el usuario (`COD_USUARIO` NULL; hay 5 de 30 filas `INDIVIDUAL` así en promed-test, la última del 2026-11-13). El procedure y el webservice ya aceptan `@COD_USUARIO`, pero el JS no lo envía. La baja de una lista (destildar) tiene el mismo defecto.

## What Changes

- `GuardarListadePrecioArticulos()` envía `COD_USUARIO` (usuario logueado, global de plataforma `_usuario.COD_USUARIO`) en cada llamada al webservice `insertArtEnListaPrecio` (10001467, `PROC_INC_ART_LISTA_PRECIO`).
- La misma función envía `COD_USUARIO` en `quitarArtListaPrecio` (10001469, `PROC_DESINC_ART_LISTA_PRECIO`).
- Sin cambios de procedure, webservice ni tabla. Las filas de auditoría ya guardadas sin usuario no se reconstruyen.
- Fuera de alcance: `ES_ONLINE` (P5) y búsqueda por proveedor/nombre (P6).

## Capabilities

### New Capabilities
- `articulos/auditoria-incorporar-lista`: la auditoría del alta y baja de un artículo en una lista de precios desde "Incorporar Lista" identifica al usuario que la hizo.

### Modified Capabilities
<!-- Ninguna: no hay spec previo de este comportamiento. -->

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1111111731-articulos/`, JS de formulario (`PROCESOS_SISTEMAS.JAVASCRIPT` → evento `FORM_SCRIPTS`).
- **Tools MCP:** edición del `.js` existente de `FORM_SCRIPTS`; `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema.
- **Dependencias nuevas en `dependencias.json`:** ninguna (los WS ya están linkeados).
- **Riesgo:** bajo; `PROC_INC_ART_LISTA_PRECIO` no cambia. Verificar con `JKMT_DONDE_SE_USA` no es necesario porque no se modifica ningún SP/WS.
- **Nota de entorno:** DESARROLLO puede diferir de promed-test; confirmar que `GuardarListadePrecioArticulos` existe y llama a esos WS antes de editar.
- **Trazabilidad:** sin tarea ni ticket asociados.
