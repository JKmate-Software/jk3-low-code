# Botón para refrescar la grilla de comprobantes devueltos

## Resumen
Agregar un botón "Refrescar" en el formulario **Consulta de Comprobantes** (JK3) que vuelva a cargar la grilla de comprobantes devueltos (`G_DEVUELTOS2`) sin recargar toda la pantalla.

## Descripción
Origen: ticket #71086 (no vale FUTURO S.A.). El cliente reportó como "error" la falta de una forma rápida de actualizar la grilla de comprobantes devueltos dentro de la Consulta de Comprobantes — hoy, para ver datos nuevos, hay que salir y volver a entrar al formulario (dispara `FORM_ONLOAD`) o ejecutar una acción indirecta (`BTN_REGENERAR_CLICK`, que limpia y recarga la grilla como efecto secundario de reenviar un comprobante a la cola).

El formulario ya tiene una función `llenarDevueltos()` (`eventos/FORM_SCRIPTS.js`) que ejecuta `WS_PROC_GET_COMPROB_DEVUELTOS_SRI` y repuebla `G_DEVUELTOS2`. El trabajo consiste en exponer esa función existente a través de un control nuevo, sin tocar la lógica de negocio.

Ubicación: contenedor "Devueltos" (`COD_PROCESO_SIST_CONTROL_PADRE: 11125890`), junto a los botones existentes `Btn_regenerar` ("Regenerar Seleccionados"), `btnRegenerarTodos` ("Regenerar Todos") y `btnExportar` ("Exportar a CSV").

## Goals
- Agregar un control `BUTTON` nuevo dentro del contenedor "Devueltos".
- El evento `CLICK` del botón llama a `llenarDevueltos()` (función ya existente, sin modificarla).
- El botón queda visible junto a los demás botones de acción de esa grilla.

## Non Goals
- No se recalculan ni refrescan las estadísticas (`llenarEstadisticas()`) — el alcance es exclusivamente la grilla de devueltos.
- No se modifica la grilla principal de comprobantes (`G_COMPROBANTES`) ni su botón de búsqueda (`BTN_BUSCAR_CLICK`).
- No se cambia el comportamiento de los botones existentes (`Btn_regenerar`, `btnRegenerarTodos`, `btnExportar`).
- No se toca `WS_PROC_GET_COMPROB_DEVUELTOS_SRI` ni ningún webservice.

## Acceptance Criteria
- [ ] Existe un control `BUTTON` nuevo dentro del contenedor "Devueltos", visible junto a los botones existentes.
- [ ] Al hacer clic, la grilla `G_DEVUELTOS2` se repuebla con los datos actuales de `WS_PROC_GET_COMPROB_DEVUELTOS_SRI`, sin recargar el formulario completo.
- [ ] Ningún otro control (estadísticas, grilla principal, otros botones) cambia de comportamiento.
- [ ] El formulario compila correctamente (`compilar_y_previsualizar`) y el nuevo botón aparece como `<button>` en `form.html`.
