## Why

En `actualizacionImporteSolicitudesPlanes`, al hacer click en `btnRecalcularValoresAfiliados` el contador de
progreso "X registros de N" (`#cantRegistros` / `#totalRegistros`) nunca avanza. Se queda fijo en 500 en
todos los entornos, así que el usuario no puede saber cuánto falta en un recálculo largo. La causa está en
`recalcularValores()`: lee `$("#pasoCalculoPrecio").text()`, pero ese elemento no existe en el formulario
(confirmado en consola: `$("#pasoCalculoPrecio").length === 0`). Por eso siempre suma `0 + pasoCalculoPrecio`
en vez de acumular.

Además, al terminar el recálculo aparecen dos problemas:
- Mientras corre `PROC_ACT_PORC_IMP_TEMP` no hay ningún indicador de que el formulario está trabajando.
- Después de cerrar `BSAlert("Calculos realizados con exito.")` aparece
  `BSAlert("No puede traer datos porque la tabla no está preparada.")`.

La causa del segundo es que `BSAlert` y `BSConfirm` de la plataforma comparten la variable global
`callbackConfirm`. El `$("#btnTraerDatos").click()` que se hace justo después del aviso abre un `BSConfirm`
que pisa el callback del aviso. Entonces, al cerrar el aviso se ejecuta "traer datos" sin que el usuario haya
confirmado, y al confirmar se ejecuta otra vez, cuando el estado ya es "Traendo datos...".

## What Changes

- `recalcularValores()` acumula el progreso sobre el valor actual de `#cantRegistros` en vez de leer el
  elemento inexistente `#pasoCalculoPrecio`.
- El contador nunca muestra más registros que `#totalRegistros`: no más "1500 de 1300" en la última vuelta.
- Al terminar el bucle (`PROC_ACT_PRECIOS_TEMP_VAR_MASIV` devuelve `RESULTADO` = 0), el contador queda
  igual al total antes de seguir con `PROC_ACT_PORC_IMP_TEMP`.
- Mientras se ejecuta `PROC_ACT_PORC_IMP_TEMP` se muestra `#spinner`, y se oculta al terminar, tanto si
  termina con éxito como con error.
- El `BSConfirm` de `btnTraerDatos` se abre recién cuando el usuario cierra el aviso "Calculos realizados con
  exito.". Así "traer datos" se ejecuta una sola vez, solo si el usuario confirma, y ya no aparece el mensaje
  de tabla no preparada.

## Capabilities

### New Capabilities
- `actualizacion_importe_solicitudes_planes/contador-recalculo-valores`: progreso visible del recálculo
  masivo de importes que dispara `btnRecalcularValoresAfiliados`, y su cierre (spinner y paso a "traer datos").

### Modified Capabilities
<!-- Ninguna: el formulario todavía no tiene spec principal en openspec/specs/. -->

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes/eventos/1115810223-FORM_SCRIPTS.js`
  (función `recalcularValores()`: el contador, el spinner y el paso a `btnTraerDatos`). Es un evento que ya
  existe: se edita el `.js` directo y después `compilar_y_previsualizar`. `BTNTRAERDATOS_CLICK.js` y
  `BTNRECALCULARVALORESAFILIADOS_CLICK.js` no cambian. Los otros lugares que llaman a `btnTraerDatos` (el flujo
  de preparación en `FORM_SCRIPTS.js` y `BTNSELMISMOPLAN_CLICK.js`) no muestran un `BSAlert` antes, así que no
  tienen este problema.
- **Tools MCP para el cambio estructural:** ninguna. No se crean, modifican ni mueven controles ni columnas.
  Solo `compilar_y_previsualizar` para regenerar `form.html`.
- **Cambios de BD:** sin cambios de esquema. No se tocan `PROC_GET_CANT_REG_EVAL_TEMP_VAR`,
  `PROC_ACT_PRECIOS_TEMP_VAR_MASIV` ni `PROC_ACT_PORC_IMP_TEMP`. Como no se modifica ningún objeto
  compartido, no hace falta dimensionar consumidores con `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas a declarar en dependencias.json:** ninguna.
- **Fuera de alcance:** `PROC_GET_CANT_REG_EVAL_TEMP_VAR` y `PROC_ACT_PORC_IMP_TEMP` se invocan desde los
  eventos pero no figuran en `dependencias/dependencias.json`. No se pudo confirmar si están linkeados
  (`listar_webservices_del_formulario` devolvió exactamente 20 y puede estar truncado). Queda para otro pedido.
