**Tarea JKmate:** #7111 -- Generar código de link de cupón de pago desde Links cupones de pago Zunda
**Ticket JKmate:** #75613 -- CREACION DE Links cupon de pago Zunda

# Proposal

## Why

El link del cupón de pago de Zunda se arma con `CONFIG_CUOTAS_PERIODICAS.CODIGO_VALIDACION` (UUID de 36
caracteres). Hoy ese código lo genera desarrollo a mano con un `UPDATE` cada vez que hay una afiliación
nueva que lleva cupón, y mientras tanto la solicitud no aparece en "Links cupones de pago Zunda". El
cliente pidió poder generarlo sin depender de soporte (ticket #75613; el caso puntual del grupo 41559 ya
se resolvió a mano).

## What Changes

- Nueva sección en el formulario `abm/linksCuponesPagoZunda`: se escribe el número de solicitud
  (`COD_CONFIGURACION`) y se presiona "Buscar". Se muestra el titular y si ya tiene código, y solo una
  solicitud encontrada y sin código habilita el botón "Generar código".
- Al generar, la solicitud queda con un UUID nuevo y se avisa: "Código generado. El link aparecerá en el
  listado cuando se emita la cuota." No se muestra el link en ese momento: sin cuota emitida, la página
  del cupón queda en blanco. El link se sigue copiando desde la grilla actual.
- Nunca se pisa un código existente: si la solicitud ya tiene uno (p. ej. lo generó otro usuario), se
  informa el error.
- La generación es manual y la decide el usuario: no todas las afiliaciones llevan cupón.

Fuera de alcance: regenerar o borrar códigos, generación automática (trigger) y cambios en el listado
actual (`PROC_GET_CUPONES_PEND_FACTU`).

## Capabilities

### New Capabilities
- `linksCuponesPagoZunda/generar-codigo-cupon`: generación manual, desde el formulario, del código de
  validación del link del cupón de pago de una solicitud que todavía no lo tiene.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1125813949-linksCuponesPagoZunda/` (`abm/linksCuponesPagoZunda`).
  Controles nuevos: PANEL `pnlGenerarCodigo`, INPUT SEARCH `txtBuscarSolicitud`, STATIC
  `lblTitularSolicitud` y `lblEstadoCodigo`, BUTTON `btnGenerarCodigo`. Eventos nuevos: ClickBuscar,
  ClickLimpiar y keyup de `txtBuscarSolicitud`, click de `btnGenerarCodigo`. Código en
  `eventos/1125813949-FORM_SCRIPTS.js` (conserva `copiarAlPortapapeles`) y `FORM_ONLOAD.js` (hoy `//`).
  El listado existente (`selCliente`, `selCodConfig`, `btnBuscar`, `GRID_CUPONES`) no cambia.
- **Tools MCP**: `crear_control`, `mover_control`/`modificar_control` (orden), `crear_evento_control`,
  `crear_webservice_desde_procedure`, `compilar_y_previsualizar`.
- **BD** (`db-scripts/linksCuponesPagoZunda/pendientes/generar-codigo-cupon.sql`), sin cambios de esquema:
  - `PROC_GEN_COD_VALID_CUPON_ZUNDA` (nuevo): genera el código de una solicitud sin código.
  - `PROC_GET_CONF_COD_VALID_ZUNDA` (nuevo): busca la solicitud y devuelve el titular y si ya tiene código.
  - No se modifican `PROC_GET_CUPONES_PEND_FACTU`, `PROC_GET_LINKS_CUPON_ZUNDA` ni
    `PROC_GET_CONF_CUO_PER_X_COD_VAL` (leen `CODIGO_VALIDACION`; el formato UUID se mantiene).
- **Dependencias nuevas** (`dependencias/dependencias.json`): webservices `PROC_GET_CONF_COD_VALID_ZUNDA`
  y `PROC_GEN_COD_VALID_CUPON_ZUNDA`, que linkea `crear_webservice_desde_procedure`.
- **Pase a Zunda**: el script y el formulario se llevan al cliente como paquete. Esto queda fuera de este
  change.
