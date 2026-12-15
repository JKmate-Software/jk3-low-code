**Tarea JKmate:** #6026 -- Imput. y Facturacion: observacion de texto libre a guardar en OBSERVACIONES de la factura generada

## Why

Hoy el operador de imputación y facturación no tiene forma de dejar una observación de texto libre asociada al comprobante de factura que se genera al facturar: el panel "Observaciones" del formulario `imputyfacturacion` solo permite cargar mensajes de cliente o de propuesta, que se guardan como historial en grillas separadas, no como dato del comprobante. Se necesita poder anotar algo puntual (ej. "se factura con recargo por mora") que quede en `COMPROBANTES.OBSERVACIONES` de la factura (FC) recién emitida.

## What Changes

- Se agrega un botón "Observación del comprobante" y un STATIC de preview (100 caracteres) en el panel Observaciones (`CONTROL_FORM_1117412099`) del formulario `imputyfacturacion`, reutilizando el modal existente `MODAL_MENSAJE` para cargar/editar el texto libre.
- El texto cargado por esta vía queda retenido en un control oculto del formulario (no se persiste como mensaje de cliente/propuesta) hasta que se complete la facturación.
- Al finalizar exitosamente el proceso de imputación y facturación, si se generó una factura (FC) y hay texto cargado, se graba ese texto completo en `COMPROBANTES.OBSERVACIONES` del comprobante recién creado, vía un stored procedure y webservice nuevos.
- El texto retenido y su preview se limpian al cambiar de cliente y al cancelar el formulario.
- El evento existente `BTNGUARDARMENSAJE_CLICK` se extiende con una rama nueva para esta fuente ("COMPROBANTE"), sin alterar el comportamiento actual de los mensajes de cliente/propuesta.

## Capabilities

### New Capabilities
- `imputyfacturacion/observacion-comprobante-factura`: carga de una observación de texto libre en el formulario de imputación y facturación, y su persistencia en `COMPROBANTES.OBSERVACIONES` de la factura generada.

### Modified Capabilities
(ninguna — no se identificó una capability ya documentada en `openspec/specs/` sobre el flujo de facturación de este formulario cuyos requisitos cambien; el cambio es aditivo sobre el panel Observaciones y no altera el contrato de `setProcesarPagosYF`/`PROC_PROCESAR_PAGOS_YF`.)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1111111704-imputyfacturacion` (codProceso `1111111704`), instancia `jk3-DESARROLLO` (el brief original de la tarea menciona `jk3-HONDURAS`, pero `mcp_config.json` de este checkout declara `DESARROLLO`; se trabaja sobre el checkout real disponible).
- **Tools MCP para el cambio estructural**: `crear_control` (DIV contenedor col-md-12, `btnObservacionComprobante` BUTTON, `lblObservacionComprobante` STATIC, `OBSERVACION_COMPROBANTE` HIDDEN, todos dentro de `CONTROL_FORM_1117412099`), `mover_control` (reordenar los sub-paneles `CONTROL_FORM_1117412101` y `CONTROL_FORM_1117412100` a `ORDEN` 2 y 3), `crear_evento_control` (evento CLICK de `btnObservacionComprobante`), `crear_webservice_desde_procedure` + `linkear_webservice_formulario` (webservice nuevo sobre el SP de UPDATE).
- **Edición directa de `.js` ya existentes** (no requiere tool MCP): `eventos/1111111704-1117412110-BTNGUARDARMENSAJE_CLICK.js`, y en `FORM_SCRIPTS.js` las funciones `continuarMovimientoFondoGuardado()`, `getCliente()` y el evento `FORM_ONCANCEL`.
- **Cambios de BD**: SP nuevo (ej. `PROC_UPD_OBSERVACIONES_COMPROB`) que hace `UPDATE` de `COMPROBANTES.OBSERVACIONES` por `COD_TALONARIO`/`NRO_COMPROBANTE`, con contrato de retorno `RESULTADO`/`MENSAJE_ERROR`. No se modifica `PROC_PROCESAR_PAGOS_YF` ni ninguna tabla existente más allá de ese `UPDATE`. Script pendiente en `db-scripts/imputyfacturacion/pendientes/`.
- **Dependencias nuevas a declarar en `dependencias.json`**: el webservice nuevo que exponga el SP de UPDATE (nombre a definir en design.md, siguiendo `firebird-conventions`), a agregar en `JK3-ADA/Forms/1111111704-imputyfacturacion/dependencias/dependencias.json` vía `linkear_webservice_formulario`.
- **Sin impacto en `setProcesarPagosYF`/`PROC_PROCESAR_PAGOS_YF`** (no se modifican): es el único webservice construido sobre ese SP dentro del alcance verificado, y el diseño no toca su firma.
