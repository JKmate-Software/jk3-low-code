**Tarea JKmate:** #7172 -- Consulta de saldos de pasivos: ordenar grilla, agregar grilla de pagos por pasivo y exportar cargos/abonos a Excel
**Ticket JKmate:** #75219 -- Ajuste en informe de pasivos financieros

# Proposal

## Why

Plenitud ya ve en `abm/consulta_saldos_pasivos` (111741710) el valor inicial, lo pagado y el saldo de cada
pasivo a una fecha de corte (change `amo-saldos-pasivos-fecha-corte`). El ticket #75219 se reabrió el
2026-12-10 porque para conciliar Tesorería necesita: leer la grilla en otro orden de columnas, ver qué pagos
componen lo pagado de un pasivo, ver también los pasivos ya cancelados y bajar a Excel un detalle tipo mayor
(pasivo al Haber, pagos al Debe), como el movimiento de nómina N-0101-00000063 de plenitud-prod (571 pasivos
al Haber por 379.274.471, cancelados por 574 pagos en 19 movimientos).

## What Changes

- Check nuevo `CHK_INCLUIR_CANCELADOS` ("Incluir cancelados") en los filtros. Sin marcar, la consulta sigue
  listando solo pasivos con saldo al corte > 0. Marcado, lista también los de saldo al corte ≤ 0. Aplica a
  la grilla, a los totales y a los dos Excel.
- `GRILLA_SALDOS` con columnas en este orden: Fecha, Nro. documento, Monto original, Pagado al corte, Saldo
  al corte, Comprobante, Tercero, Cuenta fondo, Concepto, Leyenda. Se quita la columna Empresa.
- Grilla nueva `GRILLA_PAGOS` debajo de la principal: al seleccionar un pasivo en `GRILLA_SALDOS`, muestra
  sus pagos con fecha ≤ "Saldo al" (movimiento de pago no revertido). La suma de los pagos es su Pagado al
  corte.
- Botón nuevo `BTN_EXPORTAR_MAYOR` ("Excel detallado"): con los filtros de la última búsqueda, descarga un
  detalle tipo mayor por pasivo: alta del pasivo al **Haber** por el importe bruto
  (`DET_MOVIMIENTOS_FONDOS.HABER`), débitos neteados del mismo movimiento y cada pago al **Debe**, con saldo
  acumulado. Por pasivo, Haber − Debe = Saldo al corte. `BTN_EXPORTAR` (Excel de la grilla) se mantiene.
- BD: parámetro `P_INCLUIR_CANCELADOS` en `PRV_GET_SALDOS_PASIVOS_CORTE` y `PROC_LIST_SALDOS_PASIVOS_CORTE`.
  La salida del público queda en el orden de la grilla, sin `EMPRESA`, y suma `COD_CUENTA` (clave de la
  fila). SPs nuevos `PRV_GET_PAGOS_PASIVO_CORTE`, `PROC_LIST_PAGOS_PASIVO_CORTE` y
  `PROC_LIST_MAYOR_PASIVOS_CORTE`, con los webservices homónimos de los públicos.

## Capabilities

### New Capabilities
<!-- Ninguna: todo es comportamiento de la consulta de saldos ya especificada. -->

### Modified Capabilities
- `consulta_saldos_pasivos/saldos-pasivos-fecha-corte`: el universo admite incluir cancelados, la grilla
  cambia de columnas, se agregan el detalle de pagos del pasivo seleccionado y la exportación tipo mayor.

## Impact

**Código / formularios afectados**
- `JK3-ADA/Forms/111741710-consulta_saldos_pasivos/` (tomado en esta instancia): controles nuevos
  `CHK_INCLUIR_CANCELADOS`, `GRILLA_PAGOS` (con sus columnas) y `BTN_EXPORTAR_MAYOR`; columnas de
  `GRILLA_SALDOS` reordenadas y `EMPRESA` eliminada; eventos `FORM_SCRIPTS`, `GRILLA_SALDOS` SeleccionFila
  (nuevo) y `BTN_EXPORTAR_MAYOR` click (nuevo).
- `abm/pagos_pasivos_financieros` (111741393) no cambia.

**Tools MCP para el cambio estructural**
- `crear_control`, `modificar_columna_grilla` (siempre con `POSICION` explícita), `eliminar_columna_grilla`,
  `agregar_columna_grilla`, `crear_evento_control`, `compilar_y_previsualizar`.
- `crear_webservice_desde_procedure` (`PROC_LIST_PAGOS_PASIVO_CORTE`, `PROC_LIST_MAYOR_PASIVOS_CORTE`),
  `modificar_webservice` y `agregar_parametro_webservice` (`PROC_LIST_SALDOS_PASIVOS_CORTE`),
  `consultar_parametros_webservice`.

**Cambios de BD** (scripts en `db-scripts/consulta_saldos_pasivos/pendientes/`, sin cambios de esquema)
- `CREATE OR ALTER PROCEDURE PRV_GET_SALDOS_PASIVOS_CORTE`: parámetro nuevo con `DEFAULT 0`, salida sin
  cambios. Respaldo en `rollback/`.
- `CREATE OR ALTER PROCEDURE PROC_LIST_SALDOS_PASIVOS_CORTE`: parámetro nuevo, salida reordenada, sin
  `EMPRESA`, con `COD_CUENTA`. Respaldo en `rollback/`.
- `PRV_GET_PAGOS_PASIVO_CORTE`, `PROC_LIST_PAGOS_PASIVO_CORTE`, `PROC_LIST_MAYOR_PASIVOS_CORTE` (nuevos).

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`, 2026-12-10)**
- `PROC_LIST_SALDOS_PASIVOS_CORTE` (SP y webservice): solo `abm/consulta_saldos_pasivos` `FORM_SCRIPTS`
  (riesgo ALTO: parámetro nuevo y campo `EMPRESA` quitado), que se adapta en este mismo change.
- `PRV_GET_SALDOS_PASIVOS_CORTE`: sin consumidores registrados en JK3; lo llama solo
  `PROC_LIST_SALDOS_PASIVOS_CORTE` (riesgo MEDIO: parámetro nuevo con `DEFAULT 0`, mismo resultado si se
  omite). Se le suma `PROC_LIST_MAYOR_PASIVOS_CORTE` (nuevo).
- Delphi: ninguno de los dos SPs aparece en el índice ni en la búsqueda directa sobre `.pas`/`.dfm`.

**Dependencias a declarar en `dependencias.json`**
- Webservices nuevos `PROC_LIST_PAGOS_PASIVO_CORTE` y `PROC_LIST_MAYOR_PASIVOS_CORTE` (los linkea
  `crear_webservice_desde_procedure`).
