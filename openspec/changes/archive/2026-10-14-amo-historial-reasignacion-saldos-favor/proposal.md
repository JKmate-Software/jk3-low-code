**Tarea JKmate:** #6333 -- Historial de reasignaciones de saldos a favor + formulario de consulta (ticket 71787)
**Ticket JKmate:** #71787 -- Historial de asignaciones de los saldos a favor

## Why

Cuando un cobro no imputado (saldo a favor) se reasigna de un cliente a otro desde
`abm/cambioClientesCobroNoImputado` (botón Asociar, `CONTROL_FORM_11185232`), el SP
`JKMT_CAMBIO_CLIENTES_PAGO` pisa `COD_CLIENTE` en `SALDOS_A_FAVOR`, `MOVIMIENTOS_FONDOS` y `COMPROBANTES`
sin dejar rastro: no queda el cliente origen, ni quién ni cuándo hizo el cambio. Ningún trigger ni tabla
`HIST_*` existente cubre el caso. El cliente (Desarrollo Urbano de Tepic) aprobó el presupuesto de 8 hs
el 03/03/2026 para poder auditar estas reasignaciones.

## What Changes

- Tabla nueva `HIST_REASIG_SALDOS_A_FAVOR` (+ generador `GEN_HIST_REASIG_SALDOS_A_FAVOR`) con una fila por
  reasignación: fecha/hora, usuario, movimiento de fondos, comprobante, cliente origen, cliente destino,
  monto y saldo.
- `JKMT_CAMBIO_CLIENTES_PAGO` recibe el parámetro nuevo `COD_USUARIO`, lee el cliente origen y los
  importes antes de los `UPDATE` e inserta el registro de historial en la misma transacción.
  **BREAKING** (firma del SP y del webservice `anularCambioClientes`): su único consumidor es el propio
  formulario, que se actualiza en el mismo change.
- Evento `CONTROL_FORM_11185232_CLICK` de `cambioClientesCobroNoImputado`: agrega `COD_USUARIO` a la
  llamada. Sin cambios visibles para el usuario.
- SP nuevo de consulta `PROC_LIST_HIST_REASIG_SALDOS` y su webservice homónimo (filtros: fecha desde/hasta
  obligatorias, usuario y cliente opcionales).
- Formulario nuevo `abm/consulta_reasignaciones_saldos` ("Consulta de reasignaciones de saldos a favor",
  módulo FONDOS): filtros, grilla del historial, exportación a Excel (`XLSX`) e impresión
  del movimiento de fondos de la fila seleccionada (`PROC_GET_FORMATO_COMPROBANTE` +
  `ReporteJKMT.stimulsoft`).

## Capabilities

### New Capabilities
- `cambio_clientes_cobro_no_imputado/historial-reasignacion-saldo-favor`: cada reasignación de un cobro no
  imputado a otro cliente queda registrada con usuario, fecha/hora, cliente origen/destino e importes, de
  forma atómica con la reasignación.
- `consulta_reasignaciones_saldos/consulta-reasignaciones-saldos-favor`: consulta del historial con
  filtros, exportación a Excel e impresión del movimiento de fondos.

### Modified Capabilities
<!-- Ninguna: no hay specs previas de estos formularios en openspec/specs/. -->

## Impact

**Código / formularios afectados**
- `JK3-ADA/Forms/1118515005-cambioClientesCobroNoImputado/` (proceso `abm/cambioClientesCobroNoImputado`;
  no montado hoy en esta instancia): evento `CONTROL_FORM_11185232_CLICK`.
- `JK3-ADA/Forms/<codProceso>-consulta_reasignaciones_saldos/` (nuevo; el código lo asigna
  `crear_formulario`).

**Tools MCP para el cambio estructural**
- `crear_formulario`, `crear_control`, `agregar_columna_grilla`, `crear_evento_formulario`,
  `crear_evento_control`, `compilar_y_previsualizar`.
- `crear_webservice_desde_procedure` (`PROC_LIST_HIST_REASIG_SALDOS`), `agregar_parametro_webservice` +
  `modificar_webservice` (`anularCambioClientes`), `linkear_webservice_formulario`,
  `linkear_browser_formulario`.
- `crear_evento_control` (reescritura completa) o edición del `.js` existente para
  `CONTROL_FORM_11185232_CLICK`.

**Cambios de BD** (scripts en `db-scripts/consulta_reasignaciones_saldos/pendientes/`, por decisión del
desarrollador todos en la carpeta del formulario nuevo aunque uno altere un SP del otro formulario)
- `CREATE TABLE HIST_REASIG_SALDOS_A_FAVOR` + generador + PK + índices.
- `CREATE OR ALTER PROCEDURE JKMT_CAMBIO_CLIENTES_PAGO` (parámetro nuevo `COD_USUARIO`, insert de historial).
- `CREATE OR ALTER PROCEDURE PROC_LIST_HIST_REASIG_SALDOS` (nuevo).

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`)**
- `abm/cambioClientesCobroNoImputado` (riesgo ALTO): el evento `CONTROL_FORM_11185232_CLICK` llama a
  `anularCambioClientes` → `JKMT_CAMBIO_CLIENTES_PAGO`, que agrega el parámetro de entrada `COD_USUARIO`.
  Es el único consumidor de ambos objetos y se actualiza en este change.

**Dependencias nuevas a declarar en `dependencias.json` del formulario nuevo**
- Webservices: `PROC_LIST_HIST_REASIG_SALDOS` (nuevo), `Get_Usuarios` (existente),
  `PROC_GET_FORMATO_COMPROBANTE` (existente).
- Browser: `BrowserGetClientesXParam` (existente).
- `cambioClientesCobroNoImputado`: sin dependencias nuevas (`anularCambioClientes` ya está linkeado).
