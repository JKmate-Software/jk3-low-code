## Why

En el formulario **Consulta de Comprobantes** (`1112514029-consulta_de_comprobantes`), el tab "Estadisticas" (13 valores repartidos en los bloques Generadas/Pendientes/Mínimos) solo se actualiza cuando el formulario dispara `FORM_ONLOAD` o `FORM_ONSELECTITEM`. La función `llenarEstadisticas()` (`eventos/1112514029-FORM_SCRIPTS.js:54`) ya obtiene y repuebla esos valores, pero no existe ningún control que la invoque a demanda: para ver datos actuales el usuario debe salir y volver a entrar al formulario, perdiendo los filtros aplicados en `G_COMPROBANTES`/`G_DEVUELTOS2`. El ticket #71088 pide poder refrescar las estadísticas sin ese costo. El mismo patrón ya se resolvió para la grilla de comprobantes devueltos (ticket #71086, capability `consulta-comprobantes-devueltos`), que en su momento excluyó estadísticas del alcance.

## What Changes

- Agregar un control `BUTTON` nuevo ("Refrescar") en el tab "Estadisticas", ubicado arriba de los 3 bloques (Generadas/Pendientes/Mínimos), con `columnasBootstrap: col-md-4`.
- Crear el evento `click` de ese botón invocando exclusivamente la función ya existente `llenarEstadisticas()`, sin modificarla ni tocar `WS_PROC_ESTADIST_PEND_FACELEC`.
- Compilar el formulario (`compilar_y_previsualizar`) para que el nuevo botón se refleje en `form.html`.

## Capabilities

### New Capabilities
- `consulta_de_comprobantes/consulta-comprobantes-estadisticas`: refresco manual del tab Estadisticas (13 valores de Generadas/Pendientes/Mínimos) del formulario Consulta de Comprobantes, mediante un botón dedicado que reutiliza la carga existente de datos sin recargar el formulario completo.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de `consulta-comprobantes-devueltos` ni de ninguna otra capability existente)

## Impact

- Formulario Low-Code afectado: `1112514029-consulta_de_comprobantes` (`Z:\desarrollo\Forms\1112514029-consulta_de_comprobantes\`).
- Estructura del formulario: nuevo control `BUTTON` dentro del contenedor del tab "Estadisticas" (`111747468`), creado vía tool MCP `crear_control` con `columnasBootstrap: col-md-4`, posicionado antes de los controles `111747477`, `111747469` y `111747473` (reordenado vía `modificar_control` / `ORDEN`).
- Eventos: nuevo evento `click` del botón, creado vía tool MCP `crear_evento_control`, cuyo cuerpo llama a `llenarEstadisticas()` (función existente en `eventos/1112514029-FORM_SCRIPTS.js`, sin cambios).
- Tools MCP usadas: `crear_control`, `crear_evento_control`, `modificar_control` (reorden), `compilar_y_previsualizar`.
- Sin cambios de esquema de base de datos.
- Sin cambios en `WS_PROC_ESTADIST_PEND_FACELEC`, en las grillas `G_COMPROBANTES`/`G_DEVUELTOS2`, ni en sus filtros o botones asociados (`Btn_regenerar`, `btnRegenerarTodos`, `btnExportar`, etc.).
- Sin dependencias nuevas a declarar en `dependencias.json`.
- Usuarios afectados: operadores que consultan comprobantes y necesitan ver las estadísticas actualizadas sin salir del formulario ni perder los filtros aplicados.
