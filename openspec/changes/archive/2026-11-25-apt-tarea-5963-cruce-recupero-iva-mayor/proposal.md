**Tarea JKmate:** #5963 -- Ajustar reporte de recupero de IVA - corregir cálculo de montos

# Proposal

## Why

La contadora valida el reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`, panel 914 "Recupero de Iva"
del exportador) cruzándolo a mano contra el mayor de dos cuentas:

- **CLIENTES CONTADO** (`CUENTAS.COD_CUENTA` 4104, cuenta contable de la cuenta de fondos 13650), contra el
  `TOTAL` del reporte. Tras las correcciones del 2026-11-21, en septiembre de 2026 el neto de esa cuenta en
  los asientos de movimientos de fondos (11.694.266,84) difiere del reporte (11.694.902,96) en 636,12.
- **IVA TRASLADADO** (`CUENTAS.COD_CUENTA` 4003, código 50), contra la columna `IVA` del reporte. Esa cuenta
  se acredita en los asientos de las facturas (`MOD_VENTAS`: FAC VENTAS y FAC COMPLEMENTARIAS), no en los
  de fondos.

En ninguno de los dos casos se puede ubicar una diferencia sin recorrer miles de renglones. Hace falta un
listado que haga ambos cruces y muestre solo lo que no coincide.

## What Changes

- Nuevo SP de listado `PROC_LIST_CRUCE_RECUPERO_IVA(P_FECHA_DESDE, P_FECHA_HASTA)` que, para el período,
  cruza dos cuentas y devuelve solo las diferencias, indicando la cuenta en la columna `CUENTA`:
  - **CLIENTES CONTADO**, por movimiento de fondos:
    - `TOTAL` del reporte agrupado por el movimiento de traslado de anticipo cuando la fila lo tiene
      (resuelto por `COD_TALONARIO_TRASLADO` + `NRO_COMPROBANTE_TRASLADO`), si no por
      `COD_MOVIMIENTO_FONDO`;
    - mayor de la cuenta contable de `CUENTAS_FONDOS` 13650 agrupado por movimiento de fondos
      (`MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE`), neto `HABER - DEBE`, sin los movimientos revertidos
      (`COD_MOVIMIENTO_REVERTIDO` no nulo) ni sus reversiones.
  - **IVA TRASLADADO**, por comprobante:
    - `IVA` del reporte agrupado por la factura hija (`COD_TALONARIO_FACTURA_HIJA` +
      `NRO_COMPROBANTE_FACTURA_HIJA`) o, si la fila no la tiene, por el comprobante de origen
      (`COD_TALONARIO_ORIGEN` + `NRO_COMPROBANTE_ORIGEN`);
    - mayor de la cuenta 4003 en los asientos `MOD_VENTAS` del período, por comprobante
      (`ASIENTOS_MODULOS.COD_TALONARIO` + `NRO_COMPROBANTE`), neto `HABER - DEBE`, sin los comprobantes
      anulados.
  - En ambas cuentas, cada fila lleva importes de los dos lados, datos del comprobante y una
    clasificación (`SOLO_REPORTE`, `SOLO_MAYOR`, `IMPORTE_DISTINTO`, `REDONDEO`).
- Nueva tabla temporal global `TMP_CRUCES_RECUPERO_IVA` (`ON COMMIT DELETE ROWS`), donde el SP materializa
  los lados de ambas cuentas antes de agrupar. Cruzar el resultado de `PROC_LIST_RECUPERO_IVA` con un
  `JOIN` directo no terminó en 30 minutos en tepic-prod.
- Nuevo webservice `PROC_LIST_CRUCE_RECUPERO_IVA` (DATASET_SQL, categoría 1000) y nuevo panel del
  exportador "Control Recupero de IVA vs Mayor", con parámetros Fecha Desde / Fecha Hasta.
- `PROC_LIST_RECUPERO_IVA` no se modifica.
- Base de trabajo: **tepic-prod**, dentro de la excepción acordada hasta ~2026-12-01 (el desarrollador
  sube todo al repositorio de migraciones al terminar). El webservice y el panel se dan de alta con
  scripts, porque `jk3-TEPIC` apunta a la base de desarrollo.

## Capabilities

### New Capabilities

- `exportador_excel/control-recupero-iva-mayor`: listado de control que cruza el reporte de recupero de
  IVA contra el mayor de CLIENTES CONTADO (por movimiento de fondos) y de IVA TRASLADADO (por comprobante)
  y expone las diferencias, exportable desde el exportador Excel.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/111741648-exportador_excel` (`abm/exportador_excel`). Sin cambios de
  controles ni eventos: el panel nuevo se elige en `cbPaneles` y el exportador resuelve el webservice con
  `PROC_GET_WS_PANEL` y lo invoca con `WebapiJKMT.exportar`.
- **Tools MCP**: ninguna (no hay cambio estructural en el formulario; `jk3-TEPIC` apunta a desarrollo).
- **BD (tepic-prod)**, todo nuevo, scripts en `db-scripts/exportador_excel/pendientes/`:
  - `CREATE GLOBAL TEMPORARY TABLE TMP_CRUCES_RECUPERO_IVA` y sus índices.
  - `CREATE OR ALTER PROCEDURE PROC_LIST_CRUCE_RECUPERO_IVA` (no existe hoy).
  - Alta del webservice con `PROC_INS_METODOS_WEBSERVICES` y `PROC_INS_PARAMS_METODOS_WEBSERV`
    (usuario 1522 `USUARIOPRO`, el desarrollador registrado en la base).
  - Alta del panel en `PANELES` (`GEN_PANELES`) y `PARAMETROS_PANELES`.
- **Objetos existentes**: solo se leen (`PROC_LIST_RECUPERO_IVA`, `MOVIMIENTOS_FONDOS`, `ASIENTOS`,
  `DET_ASIENTOS`, `ASIENTOS_MODULOS`, `COMPROBANTES`, `CUENTAS`, `CUENTAS_FONDOS`). No se modifica
  ningún SP, webservice, browser ni reporte existente, así que no aplica `JKMT_DONDE_SE_USA`.
- **dependencias.json**: sin cambios. El exportador invoca el webservice por nombre según el panel, no
  queda linkeado al formulario.
- **Divergencia tepic-prod ↔ DESARROLLO**: esperable durante la excepción.
