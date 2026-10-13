**Tarea JKmate:** #6242 -- Alerta de saldo a favor: mostrar la suma total de saldos del cliente (ImputyFacturacion, ConsultaGeneralCliente, ConsultaMostradorServiciosSociales)
**Ticket JKmate:** #74111 -- Pago a cuenta - cliente 502311

## Why

El aviso de saldo a favor que se muestra al cargar un cliente informa solo el primer saldo a favor
que devuelve `PROC_GET_SALDOS_A_FAVOR_PARAM` (el más antiguo), no el total: si el cliente tiene
varios pagos a cuenta, el monto informado queda por debajo del real y el operador no se entera de
todo lo que puede asignar (ticket #74111). Además, en `ConsultaMostradorServiciosSociales` el aviso
produce un error de JS cuando el cliente no tiene saldo a favor.

## What Changes

- En los tres formularios, `validarSaldoFavorCliente(codCliente)` (script del formulario,
  `FORM_SCRIPTS`) muestra la **suma** de `SALDO` de todas las filas que devuelve
  `PROC_GET_SALDOS_A_FAVOR_PARAM`, en vez de `resultados[0].SALDO`.
- Si el resultado viene vacío o la suma es ≤ 0, no se muestra el aviso y no se produce ningún error
  (corrige el error actual de `ConsultaMostradorServiciosSociales`).
- Formato homogéneo en los tres: `formatearNumeroVisual()` con `D_CANT_DECIMALES` (configuración de
  formato de la instalación), sin `"$"` fijo — el criterio que ya usa `consultageneralcliente` desde
  la tarea #6098. En `imputyfacturacion` y `ConsultaMostradorServiciosSociales` deja de usarse
  `"$" + formatearNumeroinicio(...)` en este aviso.
- Se mantiene `BSAlert` en Bootstrap 4 y `BSNotify(..., "info")` en el resto, según
  `detectarBootstrapVersion()`.

Fuera de alcance: `PROC_GET_SALDOS_A_FAVOR_PARAM` y cualquier otro objeto de BD; la selección y
validación de un saldo a favor puntual en `imputyfacturacion` (`COD_SALDO_A_FAVOR`/`SALDO_A_FAVOR`,
"El monto a pagar es superior al monto del saldo a favor seleccionado"), que sigue trabajando con el
saldo seleccionado; la grilla `GRID_SALDO_FAVOR` de `consultageneralcliente`.

## Capabilities

### New Capabilities
- `imputyfacturacion/alerta-saldo-favor`: aviso del total de saldo a favor del cliente al cargarlo
  en Imputación y Facturación.
- `consulta_mostrador_servicios_sociales/alerta-saldo-favor`: aviso del total de saldo a favor del
  cliente al seleccionarlo en Consulta Mostrador Servicios Sociales.

### Modified Capabilities
- `consultageneralcliente/formato-moneda-numeros`: el requirement "Alert y notify de saldo a favor
  con formato de moneda" pasa de mostrar el `SALDO` de la primera fila a mostrar la suma de todas
  las filas.

## Impact

- **Código / formularios afectados** (solo JS del evento existente `FORM_SCRIPTS`, función
  `validarSaldoFavorCliente`):
  - `JK3-ADA/Forms/1111111704-imputyfacturacion/eventos/1111111704-FORM_SCRIPTS.js`
    (`abm/imputyfacturacion`, disparada desde `getCliente()`).
  - `JK3-ADA/Forms/1002011519-consultageneralcliente/eventos/1002011519-FORM_SCRIPTS.js`
    (`abm/consultageneralcliente`).
  - `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/eventos/1000010134-FORM_SCRIPTS.js`
    (`abm/ConsultaMostradorServiciosSociales`).
- **Tools MCP**: ningún cambio estructural (sin controles, columnas ni eventos nuevos). Edición
  directa del `.js` del evento existente y `compilar_y_previsualizar` por formulario.
- **BD**: sin cambios de esquema ni de datos. `PROC_GET_SALDOS_A_FAVOR_PARAM` no se modifica (solo
  se consume), así que no aplica análisis de consumidores.
- **Dependencias**: ninguna nueva; `PROC_GET_SALDOS_A_FAVOR_PARAM` ya es usado por los tres
  formularios.
