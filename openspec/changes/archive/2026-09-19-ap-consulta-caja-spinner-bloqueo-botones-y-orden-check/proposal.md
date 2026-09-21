## Why

En `ConsultaCaja` (proceso `1111210224`), los botones **Exportar** (`btn_exportar`) y **Reporte**
(`CONTROL_FORM_111121586`) disparan operaciones largas y **sincrónicas** (`WebserviceJKMT.Ejecutar(...,
false)` + armado del XLSX en `btn_exportar`; `WebapiJKMT.llamada({ asincrono: false })` en
`MostrarReporte`) sin ningún indicador de progreso visible al inicio. El usuario no tiene feedback de
que el pedido arrancó, vuelve a clickear el botón y dispara la misma consulta dos o tres veces,
multiplicando la carga sobre `PROC_GET_CONSULTACAJA_JK3` / el servicio `stimulsoft` y llegando a
abrir varias ventanas de reporte.

Además, el check `Chk_IncluirBajas` ("Incluir usuarios dados de baja") quedó al final del bloque de
filtros (ORDEN 6, debajo de los radios de caja abierta/cerrada), lejos del combo `Cb_Usuario` que en
realidad condiciona — el usuario abre el combo, no encuentra al usuario de baja, y recién después
descubre el check.

## What Changes

- **Spinner en Exportar y Reporte**: ambos handlers muestran el spinner global `.spinner2` (idioma ya
  usado en `MostrarReporte` y en ~17 eventos de la plataforma) apenas arranca la operación y lo
  ocultan al terminar, tanto en éxito como en error o corte por validación.
- **Bloqueo anti doble-click**: al clickear cualquiera de los dos botones se deshabilitan **ambos**
  (`btn_exportar` y `CONTROL_FORM_111121586`) hasta que la operación termina, para que un segundo
  click no vuelva a disparar la misma consulta ni la otra salida sobre la misma selección.
- **Cobertura de la rama `PRJ_PLENITUD`**: hoy `MostrarReporte` sale por `ReporteJKMT.stimulsoft(...)`
  con un `return true` temprano que no toca el spinner. Esa rama queda igualada al resto.
- **Repintado antes de la llamada sincrónica**: como las llamadas son sincrónicas y bloquean el hilo
  de UI, mostrar el spinner sin ceder el hilo no alcanza — el navegador nunca llega a pintarlo. El
  trabajo pesado se difiere para que el spinner y el estado deshabilitado sean visibles (detalle en
  `design.md`).
- **Reordenar `Chk_IncluirBajas`**: pasa a ser el primer control del DIV de filtros
  (`CONTROL_FORM_111121573`), por encima de `Cb_Usuario`. Se reacomodan los `ORDEN` del resto del DIV.
  No cambia la lógica de `CargarUsuarios` / `CHK_IncluirBajas_Change` ni el `show()/hide()` sobre
  `.closest(".form-group")`.

Fuera de alcance (detectado al leer el código, no se toca en este change): el selector
`$("#op_Det_Cheque")` usado en `btn_exportar` y en `Previsualizar_ConsultaCaja` no matchea ningún
control — el check de detalle de cheques tiene `ID` autogenerado `CONTROL_FORM_111121578`. Los tres
checks de detalle están además `VISIBLE = 0`, así que el efecto hoy es nulo. Queda anotado para un
change aparte.

## Capabilities

### New Capabilities
- `consulta_caja/feedback-operaciones-largas`: indicador de progreso y bloqueo anti doble-click de
  las salidas largas del formulario (Exportar a Excel y Reporte PDF), incluyendo el comportamiento
  ante validaciones fallidas y errores.

### Modified Capabilities
- `consulta_caja/cajas-usuarios-dados-de-baja`: el checkbox "Incluir usuarios dados de baja" pasa a
  ubicarse por encima del combo `Cb_Usuario` dentro del bloque de filtros (requisito de ubicación
  observable que hoy la spec no fija).

## Impact

**Código / formulario afectado** (`Z:\HONDURAS\JK3-ADA\Forms\1111210224-ConsultaCaja\`):
- `eventos/1111210224-11185954-BTN_EXPORTAR_CLICK.js` — evento existente, se edita el `.js` directo.
- `eventos/1111210224-111121586-CONTROL_FORM_111121586_CLICK.js` — evento existente, se edita el
  `.js` directo.
- `eventos/1111210224-FORM_SCRIPTS.js` — evento existente: se agregan los helpers de
  spinner/bloqueo y se ajusta `MostrarReporte` (incluida la rama `PRJ_PLENITUD`) y
  `Previsualizar_ConsultaCaja` para liberar el bloqueo en sus cortes por validación.

**Tools MCP para el cambio estructural**:
- `mover_control` / `modificar_control` sobre `Chk_IncluirBajas` (`1117412255`) y los demás hijos de
  `CONTROL_FORM_111121573` (`111121573`) para reacomodar `ORDEN`.
- `compilar_y_previsualizar(1111210224)` al cierre del lote, esperando `exitoso: true` antes de
  verificar `form.json` / `form.html`.

**Cambios de BD**: sin cambios de esquema. No se crea ni modifica ningún stored procedure,
webservice, browser ni reporte — `PROC_GET_CONSULTACAJA_JK3`, `PROC_GET_USUARIOS_CONSULTA_CAJA`,
`PROC_GET_CONSULTA_CAJA` y `CR_ConsultaCaja_JK3` quedan intactos. No aplica `JKMT_DONDE_SE_USA`
(no hay objeto existente con firma modificada) ni script en `db-scripts/`.

**Dependencias nuevas en `dependencias/dependencias.json`**: ninguna. El archivo hoy está vacío
(`webservices`, `browsers`, `reportes` en `[]`) y este change no agrega consumos nuevos; los que ya
se usan sin declarar (`PROC_GET_CONSULTACAJA_JK3`, `CR_ConsultaCaja_JK3`, …) son preexistentes y su
linkeo no forma parte de este alcance.
