# Design

## Context

- `abm/PeriodosConciliacionesBancarias` (1111210214) es un ABM sobre `CONCILIACIONES_BANCARIAS`,
  ordenado en secciones HTMLBOX `pcb-sec` por el change archivado
  `2026-11-18-dreg-periodos-conciliacion-abm-entendible`. Su lógica JS vive en `FORM_SCRIPTS`
  (`valorFila`, `mostrarEstadoPeriodo`, `permitirSaldoConSigno`, `codPeriodoActual`).
- `SALDO_FINAL` (BIGINT escala 3) existe en la tabla sin control. Ningún SP la escribe (búsqueda en
  `RDB$PROCEDURE_SOURCE`): la graba el cierre de desktop.
- Origen de cada importe, comprobado en DESARROLLO contra la captura de desktop:
  - Conciliado = `DET_CONCILIACIONES_BANCARIAS` del período por `TIPO_SALDO` (`'Debe'`/`'Haber'`).
    Período 2329 (nro. 2736): 14 filas, Debe 1206,12, igual que desktop.
  - Pendientes = `DET_CONCILIACIONES_PENDIENTES` (solapa "Pendiente" de desktop).
  - Pendientes Conciliación = `DEBE_PENDIENTE_CONCILIAR` / `HABER_PENDIENTE_CONCILIAR`.
  - Total Conciliación = `SALDO_INICIAL` + conciliado neto: 2329 da 6042,45 (desktop), y 967 da
    139632,54, que es exactamente su `SALDO_FINAL` de cierre, sin sumar sus pendientes
    (Debe 23210,32 / Haber 169,32).
- SPs existentes evaluados: `PROC_GET_RESUMEN_CONCILIACION` devuelve conteos (no importes) y lo usa
  `abm/PreConciliaciones` (change `dreg-preconciliacion-entendible`, en curso); `PROC_GET_DET_CONCILIACION`
  devuelve filas para el reporte y ejecuta varios SPs pesados.

## Goals / Non-Goals

**Goals:**
- Los mismos importes que desktop, calculados en la base (BD-01), en una sola llamada al abrir.
- Saldo final con el mismo control y comportamiento que el saldo inicial.

**Non-Goals:**
- Recalcular o validar `SALDO_FINAL` contra `TOTAL_CONCILIACION` (no se muestra la diferencia).
- Tocar el `formatearNumero` que ya aplican `FORM_ONBEFOREINSERTRECORD`/`_UPDATERECORD` a `saldoincial`.

## Decisions

### 1. SP nuevo `PROC_GET_TOTALES_CONCILIACION`, no extender uno existente
SP público de solo lectura (29 caracteres), parámetro `P_COD_CONCILIACION INTEGER`, una fila de
salida: `CONCILIADO_DEBE/_HABER/_TOTAL`, `PENDIENTE_DEBE/_HABER/_TOTAL`, `TOTAL_CONCILIACION`,
`PEND_CONC_DEBE/_HABER/_TOTAL` (todos `DECIMAL(18,3)`, `COALESCE` a 0), `RESULTADO`, `MENSAJE_ERROR`.
`RESULTADO = 0` solo si el parámetro es nulo o el período no existe; sin `WHEN ... DO`.
- Alternativa: agregar columnas a `PROC_GET_RESUMEN_CONCILIACION`. Descartada: lo consume
  `abm/PreConciliaciones`, que está en otro change en curso y tomado por otro desarrollador.
- Alternativa: sumar las filas de `PROC_GET_DET_CONCILIACION` en JS. Descartada: lógica en JS
  (BD-01) y un SP pesado pensado para el reporte.

### 2. Importes en controles STATIC con `jk_Moneda`, no una tabla HTML
La sección 5 es un HTMLBOX `secResultadoConciliacion` (encabezado `pcb-sec`, número 5) más 10
controles STATIC (`COD_TIPO_CONTROL` 6, como `lblNombreBanco`) con `CLASE: jk_Moneda` (CTRL-02) y
`RESPONSIVE col-md-4`, tres por fila:

| Fila | Controles (TITULO) |
|---|---|
| Conciliado | `lblConciliadoDebe` (Conciliado - Debe), `lblConciliadoHaber`, `lblConciliadoTotal` |
| Pendientes | `lblPendienteDebe`, `lblPendienteHaber`, `lblPendienteTotal` |
| Total | `lblTotalConciliacion` (Total conciliación) |
| Pendientes de conciliar | `lblPendConcDebe`, `lblPendConcHaber`, `lblPendConcTotal` |

El JS escribe el número sin formato con `.val()` y la clase lo formatea (EVT-01).
- Alternativa: una tabla `<table>` en un HTMLBOX que imita a desktop. Descartada: habría que
  formatear los importes por código (EVT-01) porque `jk_Moneda` solo se garantiza en controles.

### 3. `saldoFinal` igual a `saldoincial`
INPUT TEXT (1), `CAMPO: SALDO_FINAL`, `CLASE: jk_Moneda`, `REQUERIDO: 0`, `RESPONSIVE col-md-4`,
título "Saldo final según el extracto", ubicado justo después de `saldoincial` en la sección 2.
Evento keypress nuevo que llama a `permitirSaldoConSigno(event)` (misma función que
`CONTROL_FORM_111121384_KEYPRESS`). No se agrega `formatearNumero` en los `FORM_ONBEFORE*` (EVT-01).

### 4. Carga de los totales en `FORM_SCRIPTS`
Funciones nuevas: `cargarTotalesConciliacion(codPeriodo)` (llama al webservice con un objeto de
parámetros propio, EVT-02, maneja error de invocación / `RESULTADO != 1` / respuesta vacía con
`BSAlert` y deja los importes vacíos) y `mostrarTotalesConciliacion(fila)` (fila nula = todo en 0).
`FORM_ONLOADRECORD` llama a `cargarTotalesConciliacion(codPeriodoActual)` después de
`mostrarEstadoPeriodo(row)`; `FORM_ONAFTERNEWRECORD` llama a `mostrarTotalesConciliacion(null)`.

## Risks / Trade-offs

- [El cierre desde desktop pisa `SALDO_FINAL` con su propio cálculo] -> Es el comportamiento actual;
  lo que el usuario edite en JK3 vale mientras el período está abierto (los cerrados ya no se
  editan por `PROC_VAL_PERIODO_CONCILIACION`). Se documenta en la guía si el cliente lo pregunta.
- [Sin `formatearNumero`, `saldoFinal` podría grabarse mal si el ABM no lee bien el valor de un
  `jk_Moneda`] -> La task de verificación guarda 7000,50 y -250 y relee la tabla; si falla, se
  replica el `formatearNumero` de `saldoincial` y se documenta como excepción a EVT-01.
- [Diez controles STATIC agrandan el `form.json`] -> Aceptado: es el patrón que formatea solo.

## Migration Plan

1. Aplicar `db-scripts/PeriodosConciliacionesBancarias/pendientes/01-PROC_GET_TOTALES_CONCILIACION.sql`
   en DESARROLLO (inverso: `DROP PROCEDURE PROC_GET_TOTALES_CONCILIACION;`).
2. Crear el webservice y linkearlo; luego controles y eventos; compilar.
3. Para clientes: subir el SP con ClienteFlutterMigraciones y enviar el formulario por VCS. Rollback:
   restaurar la versión anterior del formulario desde el VCS y quitar el SP.

## Open Questions

- El `formatearNumero` existente sobre `saldoincial` contradice EVT-01: se señala al desarrollador,
  fuera de este change.
