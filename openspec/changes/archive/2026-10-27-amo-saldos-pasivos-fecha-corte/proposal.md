**Tarea JKmate:** #D-6373 -- Consulta de saldos de pasivos financieros a fecha de corte
**Ticket JKmate:** #74486 -- Ajuste en reporte de Fondos

## Why

Tesorería de Plenitud necesita el saldo de cada pasivo financiero a una fecha de cierre (p. ej. 30/06)
para conciliar. `abm/pagos_pasivos_financieros` (111741393) siempre muestra el saldo pendiente actual: es lo
correcto para pagar, y sus filtros Fecha desde/hasta filtran la fecha de alta del pasivo, no la del saldo.
El cliente aceptó una consulta aparte en lugar de cambiar la pantalla de pagos (análisis en
`docs/explorations/74486-pagos_pasivos_financieros-saldo_fecha_corte-validacion.md`, especificación en la
tarea #6372).

## What Changes

- Formulario nuevo `abm/consulta_saldos_pasivos` ("Saldos de pasivos financieros a fecha de corte",
  módulo FONDOS), solo de consulta.
- Filtros iguales a los de Pagos Pasivos Financieros (Fecha desde, Fecha hasta, Nro. documento, Cuenta, con
  la regla de "al menos un criterio"), más el filtro obligatorio "Saldo al", precargado con la fecha del día.
- Saldo al corte = `DET_MOVIMIENTOS_FONDOS.HABER` − suma de `PAGOS_PASIVOS.MONTO_PAGADO` de los pagos cuyo
  movimiento (`COD_MOVIMIENTO_FONDO_PAGO`) tiene fecha ≤ "Saldo al" y no está revertido.
- Se excluyen los pasivos con alta posterior a "Saldo al", con alta revertida
  (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO` no nulo) y con saldo al corte 0.
- Grilla con Fecha, Cuenta fondo, Tercero, Nro. documento, Comprobante, Leyenda, Concepto, Empresa, Monto
  original, Pagado al corte y Saldo al corte. Totales de los tres importes. Exportación a Excel.
- SP público nuevo `PROC_LIST_SALDOS_PASIVOS_CORTE` (contrato `RESULTADO`/`MENSAJE_ERROR`), su privado
  `PRV_GET_SALDOS_PASIVOS_CORTE` y el webservice homónimo del público.
- Sin cambios en Pagos Pasivos Financieros ni en ningún SP existente.

## Capabilities

### New Capabilities
- `consulta_saldos_pasivos/saldos-pasivos-fecha-corte`: consulta del saldo de cada pasivo financiero a una
  fecha de corte, con filtros, totales y exportación a Excel.

### Modified Capabilities
<!-- Ninguna: Pagos Pasivos Financieros (openspec/specs/pagos_pasivos_financieros/) no cambia. -->

## Impact

**Código / formularios afectados**
- `JK3-ADA/Forms/<codProceso>-consulta_saldos_pasivos/` (nuevo; el código lo asigna `crear_formulario`).
- `JK3-ADA/Forms/111741393-pagos_pasivos_financieros/`: formulario de referencia, no se modifica (no está
  montado en esta instancia; al 2026-10-19 lo tiene tomado APELAEZ-FUTURONUEVO-OFICJK).

**Tools MCP para el cambio estructural**
- `crear_formulario`, `crear_control`, `agregar_columna_grilla`, `crear_evento_formulario`,
  `crear_evento_control`, `compilar_y_previsualizar`.
- `crear_webservice_desde_procedure` (`PROC_LIST_SALDOS_PASIVOS_CORTE`), `consultar_parametros_webservice`.

**Cambios de BD** (scripts en `db-scripts/consulta_saldos_pasivos/pendientes/`)
- `CREATE OR ALTER PROCEDURE PRV_GET_SALDOS_PASIVOS_CORTE` (nuevo).
- `CREATE OR ALTER PROCEDURE PROC_LIST_SALDOS_PASIVOS_CORTE` (nuevo).
- Sin cambios de esquema (tablas, índices, triggers).

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`)**
- No aplica: el change no modifica ningún SP, webservice, browser ni reporte existente.

**Dependencias a declarar en `dependencias.json` del formulario nuevo**
- Webservice: `PROC_LIST_SALDOS_PASIVOS_CORTE` (nuevo).
- El desplegable Cuenta usa `PROC_GET_CUENTAS_FONDOS_PASIVOS` vía `DATASET` (el mismo que el control
  `COD_CUENTA` de Pagos Pasivos Financieros); no es un webservice a linkear.
