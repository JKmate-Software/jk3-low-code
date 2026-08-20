## Why

En el formulario **Consulta de Comprobantes** (`1112514029-consulta_de_comprobantes`), la grilla de comprobantes devueltos (`G_DEVUELTOS2`) no tiene ninguna forma directa de actualizarse: para ver datos nuevos el usuario debe salir y volver a entrar al formulario (dispara `FORM_ONLOAD`) o presionar "Regenerar Seleccionados" (`Btn_regenerar`), que reenvía comprobantes a la cola y solo recarga la grilla como efecto colateral. El ticket #71086 (cliente FUTURO S.A.) reporta esta falta de un refresco directo como un "error". La función `llenarDevueltos()` (`eventos/1112514029-FORM_SCRIPTS.js`) ya ejecuta `WS_PROC_GET_COMPROB_DEVUELTOS_SRI` y repuebla `G_DEVUELTOS2`; solo falta exponerla mediante un control nuevo.

## What Changes

- Agregar un control `BUTTON` nuevo ("Refrescar") dentro del contenedor "Devueltos" (`COD_PROCESO_SIST_CONTROL_PADRE: 11125890`), ubicado arriba de la grilla `G_DEVUELTOS2` (no junto a los botones de acción que están debajo de la grilla) y con un ancho de un tercio de pantalla (`col-md-4`).
- Crear el evento `click` de ese botón invocando exclusivamente la función ya existente `llenarDevueltos()`, sin modificarla ni tocar `WS_PROC_GET_COMPROB_DEVUELTOS_SRI`.
- Compilar el formulario (`compilar_y_previsualizar`) para que el nuevo botón se refleje en `form.html`.

## Capabilities

### New Capabilities
- `consulta-comprobantes-devueltos`: refresco manual de la grilla de comprobantes devueltos (`G_DEVUELTOS2`) del formulario Consulta de Comprobantes, mediante un botón dedicado que reutiliza la carga existente de datos sin recargar el formulario completo.

### Modified Capabilities
(ninguna — no existe spec previa para este formulario)

## Impact

- Formulario Low-Code afectado: `1112514029-consulta_de_comprobantes` (`Z:\desarrollo\Forms\1112514029-consulta_de_comprobantes\`).
- Estructura del formulario: nuevo control `BUTTON` dentro del contenedor "Devueltos" (`11125890`), creado vía tool MCP `crear_control` con `columnasBootstrap: col-md-4` y reordenado (`ORDEN`, vía `modificar_control`) para quedar arriba de `G_DEVUELTOS2` (no se edita `form.json`/`form.html` a mano). Reordenar implica correr en +1 el `ORDEN` de `G_DEVUELTOS2` y de los botones que hoy están debajo de la grilla (`Btn_regenerar`, `btnRegenerarTodos`, `btnExportar`, `btnPonerFechaDia`, `btnDesvincularComp`), sin alterar su orden relativo entre sí.
- Eventos: nuevo evento `click` del botón, creado vía tool MCP `crear_evento_control`, cuyo cuerpo llama a `llenarDevueltos()` (función existente en `eventos/1112514029-FORM_SCRIPTS.js`, sin cambios).
- Sin cambios en base de datos ni en `WS_PROC_GET_COMPROB_DEVUELTOS_SRI`: no hay impacto de esquema ni de dependencias declaradas.
- Sin cambios en la grilla principal (`G_COMPROBANTES`), su botón de búsqueda (`BTN_BUSCAR_CLICK`), las estadísticas (`llenarEstadisticas()`), ni en el comportamiento de `Btn_regenerar`, `btnRegenerarTodos` o `btnExportar`.
- Usuarios afectados: operadores que consultan comprobantes devueltos y necesitan ver el estado actualizado sin salir del formulario.
