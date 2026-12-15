## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL` en
  `db-scripts/detalleTicketInterno/pendientes/agregar-flag-es-cotizacion-interna.sql`, agregando el
  parámetro de entrada `P_ES_COTIZACION_INTERNA SMALLINT DEFAULT 0` al final de la firma y gateando
  el bloque que arma el hito Markdown de cotización (hoy condicionado solo a
  `P_COD_USUARIO_DESTINO IS NOT NULL`, ver proposal.md - Impact) a
  `P_ES_COTIZACION_INTERNA = 1 AND P_COD_USUARIO_DESTINO IS NOT NULL`. No ejecutarlo contra la base
  -- queda pendiente de confirmación explícita del desarrollador.
- [x] 1.2 Mostrarle el script al desarrollador, esperar su confirmación explícita y, si el agente
  puede ejecutarlo (`query_database` no sirve para DDL -- requiere el canal que el desarrollador
  indique), aplicarlo y mover el archivo a
  `db-scripts/detalleTicketInterno/aplicados/<AAAAMMDD>-agregar-flag-es-cotizacion-interna.sql`. Si
  no puede ejecutarlo, pedirle al desarrollador que lo corra manualmente y mover el archivo a
  `aplicados/` recién cuando confirme que lo aplicó.
- [x] 1.3 Verificar el nuevo parámetro con `extract_ddl` sobre `PROC_INS_MEN_TICKET_PORTAL` tras
  aplicarse el script, confirmando que `P_ES_COTIZACION_INTERNA SMALLINT DEFAULT 0` aparece en la
  firma y que el bloque de cotización quedó gateado por ese parámetro.

## 2. Webservice (tool MCP)

- [x] 2.1 Registrar el parámetro `@P_ES_COTIZACION_INTERNA` en el webservice
  `PROC_INS_MEN_TICKET_PORTAL` (`COD_METODO_WEBSERVICE` 1704213) con la tool MCP
  `agregar_parametro_webservice`, agregándolo al final del `SSQL` existente
  (`SELECT * FROM PROC_INS_MEN_TICKET_PORTAL(..., @P_ES_COTIZACION_INTERNA)`).
- [x] 2.2 Verificar con `consultar_parametros_webservice` (usando el `COD_METODO_WEBSERVICE`
  1704213) que el nuevo parámetro quedó registrado con el mismo nombre que en el SP
  (`P_ES_COTIZACION_INTERNA`, sin el gotcha de nombre distinto documentado en
  `jk3-javascript-conventions`).

## 3. Evento JS

- [x] 3.1 Editar directamente
  `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (evento ya
  existente, edición directa del `.js` por convención del formulario): en `enviarCotizacionInterna()`
  (línea ~1843), agregar `P_ES_COTIZACION_INTERNA: 1` al objeto de parámetros de
  `WebserviceJKMT.Ejecutar('PROC_INS_MEN_TICKET_PORTAL', {...})`.
- [x] 3.2 Confirmar que
  `170421176-17042249-BTN_GUARDAR_INFO_CLICK.js` no requiere ningún cambio (no envía
  `P_COD_USUARIO_DESTINO` con intención de cotizar, así que queda correcto con el `DEFAULT 0` del
  parámetro nuevo) -- dejarlo documentado como verificado, sin tocar el archivo.

## 4. Compilación y verificación

- [x] 4.1 Llamar a `compilar_y_previsualizar` sobre `abm/detalleTicketInterno` y esperar
  `exitoso: true` antes de continuar.
- [x] 4.2 Revisar con una lectura fresca de
  `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (buscando
  `P_ES_COTIZACION_INTERNA`) que el cambio del evento quedó persistido tras la compilación.

## 5. Testing

**Testing automatizado (Playwright)**
- [x] 5.1 Actualizar `playwright/specs/detalleTicketInterno.spec.js`, dentro de
  `test.describe('cotización interna (panel, envío unificado y color morado)', ...)`, agregando un
  caso de regresión: guardar la edición general del ticket (`BTN_GUARDAR_INFO_CLICK`) con usuario
  asignado y comentario completos, y verificar que no aparece ninguna cotización nueva en el panel
  "Cotizaciones internas" ni un hito con el estilo/flecha de cotización interna en el chat general
  (cubre el requirement "Guardado de edición no marca cotización interna" de
  `specs/detalle_ticket_interno/guardado-edicion-ticket-sin-efectos-colaterales`).
- [x] 5.2 Agregar un caso que guarde la edición general sin cambiar el select "Estado" y verifique
  que el badge de estado del ticket no cambia (cubre "Guardado de edición no finaliza el ticket").
- [x] 5.3 Correr la suite de `detalleTicketInterno.spec.js` completa (`npx playwright test
  detalleTicketInterno`) y confirmar que los casos nuevos y los existentes (incluyendo el de
  regresión ya existente sobre mensajes internos comunes) pasan en verde. **Pedir confirmación
  antes de correr la suite** (memoria del repo: confirmar antes de ejecutar Playwright, incluso en
  medio de un debug).

**Verificación manual**
- [x] 5.4 Pedirle al desarrollador que confirme manualmente, sobre la instancia real, que guardar
  la edición general de un ticket con comentario no agrega una cotización interna ni cambia el
  estado -- con captura de pantalla del panel "Cotizaciones internas" antes/después, o descripción
  explícita de lo visto si no puede adjuntar captura.
