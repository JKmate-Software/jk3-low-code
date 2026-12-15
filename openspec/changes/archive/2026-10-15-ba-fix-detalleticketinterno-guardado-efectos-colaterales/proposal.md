**Tarea JKmate:** #6330 -- Bug: guardar edición en detalleTicketInterno finaliza el ticket y envía cotización interna

## Why

Al guardar la edición general de un ticket (botón "Editar" del panel "Información", evento
`BTN_GUARDAR_INFO_CLICK`) en `abm/detalleTicketInterno`, el stored procedure
`PROC_INS_MEN_TICKET_PORTAL` marca el mensaje insertado como cotización interna
(`ES_COTIZACION_INTERNA = 1`) cada vez que el usuario deja un comentario. Esto ocurre porque el SP
infiere "es cotización interna" únicamente de que `P_COD_USUARIO_DESTINO` y `P_MENSAJE` vengan no
nulos -- y ese guardado ya exige como campos obligatorios un usuario asignado y un comentario, sin
relación real con pedir una cotización. El único flujo que debería poder marcar un mensaje como
cotización interna es el botón dedicado "Enviar Cotización Interna" (`enviarCotizacionInterna()`),
que usa los mismos dos parámetros para un propósito distinto (reasignar el ticket a quien debe
presupuestar). El guardado general nunca debe finalizar el ticket tampoco -- eso ya está contemplado
porque `PROC_CERRAR_TICKET_PORTAL` solo se invoca desde el botón "Finalizar" dedicado, pero esta
propuesta deja esa invariante como requisito explícito para que quede cubierta por los criterios de
aceptación y no dependa de que nadie vuelva a acoplarla por error al mismo guardado.

## What Changes

- `PROC_INS_MEN_TICKET_PORTAL` deja de inferir "es cotización interna" de la presencia de
  `P_COD_USUARIO_DESTINO`/`P_MENSAJE` y pasa a requerir un parámetro de entrada explícito nuevo,
  `P_ES_COTIZACION_INTERNA SMALLINT DEFAULT 0`, para construir el hito Markdown de cotización y
  setear `ES_COTIZACION_INTERNA = 1`. **BREAKING** para cualquier invocador que hoy dependa del
  comportamiento implícito (ver Impact) -- mitigado porque el `DEFAULT 0` preserva el
  comportamiento actual de todo invocador que no pase el parámetro nuevo.
- El webservice `PROC_INS_MEN_TICKET_PORTAL` (`COD_METODO_WEBSERVICE` 1704213) se actualiza para
  registrar y aceptar el nuevo parámetro `@P_ES_COTIZACION_INTERNA`.
- El evento `enviarCotizacionInterna()` (`FORM_SCRIPTS` de `abm/detalleTicketInterno`) -- el único
  punto que debe activar la cotización interna -- pasa a enviar `P_ES_COTIZACION_INTERNA: 1` en su
  llamada a `WebserviceJKMT.Ejecutar('PROC_INS_MEN_TICKET_PORTAL', ...)`.
- El evento `BTN_GUARDAR_INFO_CLICK` (guardado general de edición) no se modifica: al no enviar el
  parámetro nuevo, cae en su `DEFAULT 0` y deja de marcar cotizaciones internas espurias.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/guardado-edicion-ticket-sin-efectos-colaterales`: el guardado general de
  edición de un ticket (botón "Editar" → "Guardar" del panel "Información") persiste únicamente los
  campos editados (prioridad, tipo de sistema, usuario asignado, comentario), sin marcar el mensaje
  como cotización interna ni finalizar el ticket, salvo que el usuario cambie explícitamente el
  select de estado a un resultado distinto.

### Modified Capabilities
- `detalle_ticket_interno/envio-cotizacion-interna`: el envío de cotización interna pasa a depender
  de un flag explícito (`P_ES_COTIZACION_INTERNA`) en vez de inferirse de la sola presencia de
  usuario destino + mensaje, formalizando que `enviarCotizacionInterna()` es el único flujo que
  puede marcar `ES_COTIZACION_INTERNA = 1`.

## Impact

**Código/formulario afectado:**
- `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` -- función
  `enviarCotizacionInterna()` (agrega `P_ES_COTIZACION_INTERNA: 1` a la llamada existente).
- `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`
  -- sin cambios de código; se deja documentado/testeado que su comportamiento correcto depende del
  `DEFAULT 0` del nuevo parámetro.

**Tools MCP para el cambio estructural:**
- `agregar_parametro_webservice` sobre el webservice `PROC_INS_MEN_TICKET_PORTAL`
  (`COD_METODO_WEBSERVICE` 1704213) para registrar `@P_ES_COTIZACION_INTERNA` y actualizar el SSQL
  agregándolo al final de la llamada `SELECT * FROM PROC_INS_MEN_TICKET_PORTAL(...)`.
- `compilar_y_previsualizar` sobre `abm/detalleTicketInterno` tras editar el evento.

**Cambios de BD:**
- `ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL` para agregar el parámetro de entrada
  `P_ES_COTIZACION_INTERNA SMALLINT DEFAULT 0` y gatear el bloque que arma el hito Markdown de
  cotización interna (hoy condicionado solo a `P_COD_USUARIO_DESTINO IS NOT NULL`) a
  `P_ES_COTIZACION_INTERNA = 1` además de la presencia de usuario destino. Vía script en
  `db-scripts/detalleTicketInterno/pendientes/` (ver tasks.md), con confirmación explícita del
  desarrollador antes de aplicarlo.

**Dependencias nuevas a declarar en `dependencias.json`:** ninguna -- el webservice
`PROC_INS_MEN_TICKET_PORTAL` ya está linkeado al formulario.

**Consumidores existentes del SP/webservice modificado** (relevado con `JKMT_DONDE_SE_USA`, 6
resultados -- todos clasificados riesgo **ALTO** por tabla de riesgo de `jkmate-propose` paso 5,
"Agregar parámetro de entrada", mitigado en la práctica por el `DEFAULT 0` que preserva el
comportamiento actual de los que no se tocan en este change):
- `abm/detalleTicket` / `FORM_ONLOAD` -- no se modifica; sigue sin pasar el parámetro nuevo.
- `abm/detalleTicket` / `FORM_SCRIPTS` -- no se modifica; mismo comentario. No se investigó si este
  formulario orientado al cliente comparte el mismo bug de cotización espuria -- está fuera de
  alcance de este change (ver tasks.md/Fuera de alcance de la tarea original), pero queda anotado
  por si se decide atacarlo en otro change.
- `abm/detalleTicketInterno` / `FORM_ONLOAD` -- no se modifica.
- `abm/detalleTicketInterno` / `FORM_SCRIPTS` -- se modifica a propósito: acá vive
  `enviarCotizacionInterna()`, que pasa a enviar el flag nuevo.
- `abm/detalleTicketInterno` (evento de control, sin `NOMBRE_FUNCION` relevado -- corresponde al
  handler `BTN_GUARDAR_INFO_CLICK`, el origen del bug reportado) -- no se modifica; deja de marcar
  cotizaciones espurias gracias al `DEFAULT 0`.
- `abm/pruebaAdjuntos` / `FORM_SCRIPTS` -- no se modifica; formulario de prueba.
