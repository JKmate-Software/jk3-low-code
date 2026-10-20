## Why

En `actualizacionImporteSolicitudesPlanes`, el botón `btnTraerDatos` ejecuta `PROC_GET_VARIABLES_SERV_SOC`, que en
DESARROLLO puede tardar más de un minuto. Mientras tanto, lo único que ve el usuario es el texto
"Traendo datos..." (con error de tipeo) en `#estadoProceso`: no hay un indicador de carga, la pantalla no se bloquea
y se puede volver a disparar la consulta. Además, si el webservice falla, el estado nunca vuelve a
"Preparado para traer datos..." y el botón queda inutilizable hasta recargar el formulario.

## What Changes

- Al confirmar "Traer datos", mostrar el overlay de pantalla completa `#spinner` (ya existente en el formulario y
  usado por `recalcularValores()`) antes de invocar `PROC_GET_VARIABLES_SERV_SOC`, y ocultarlo cuando la grilla
  `GRILLA_DATOS_PLANES` terminó de cargarse, antes del `BSAlert("Datos cargados en la grilla")`.
- El overlay bloquea la interacción con el formulario mientras dura la consulta, lo que impide relanzarla con un
  doble clic.
- Corregir el texto de estado a "Trayendo datos...".
- Si el webservice falla: ocultar `#spinner`, restablecer `#estadoProceso` a "Preparado para traer datos..." y
  mostrar el error con `BSAlert(error, "error")` en lugar de `alert(error)`.
- Fuera de alcance: el bloque comentado de `VW_TEMP_VARIABLES_SERV_SOC` (queda tal cual) y el resto de los botones
  del formulario.

## Capabilities

### New Capabilities
- `actualizacion_importe_solicitudes_planes/indicador-carga-traer-datos`: indicador de carga, bloqueo de la
  pantalla y recuperación ante error mientras `btnTraerDatos` trae los datos a `GRILLA_DATOS_PLANES`.

### Modified Capabilities
<!-- Ninguna: no cambian los requisitos de contador-recalculo-valores ni variacion-neta-sin-importe-previo. -->

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes/eventos/1115810223-11158711-BTNTRAERDATOS_CLICK.js`
  (evento click ya existente; se edita el `.js` directamente). Solo cambia el JS de ese evento: no se toca
  `FORM_SCRIPTS.js` ni ningún otro evento.
- **Tools MCP**: ningún cambio estructural (no se crean ni modifican controles ni columnas; `#spinner` ya existe en
  `form.html`). Después de editar el evento, igual se corre `compilar_y_previsualizar` para publicar el JS.
- **Base de datos**: sin cambios de esquema. `PROC_GET_VARIABLES_SERV_SOC` no se modifica, así que no afecta a
  otros consumidores.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json`.
- **Interacción con `recalcularValores()`**: al terminar, esa función oculta `#spinner` y, desde el callback del
  `BSAlert`, dispara `$("#btnTraerDatos").click()`. El overlay recién se vuelve a mostrar cuando el usuario confirma
  el `BSConfirm` de "Traer datos", así que no se superpone con el spinner de `recalcularValores()`.
