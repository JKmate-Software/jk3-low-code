**Tarea JKmate:** #7006 -- Reporte de integración de saldo de la cuenta Clientes Contado (1.1.06.004.001)
**Ticket JKmate:** #72183 -- Reporte Cuenta Clientes Contado

# Proposal

## Why

En la cuenta 1.1.06.004.001 CLIENTES CONTADO (`CUENTAS.COD_CUENTA` 4104) se registran todas las ventas, y
contabilidad no puede explicar su saldo contrato por contrato. El cliente mandó un Excel modelo
("REPORTE DE INTEGRACIÓN DE SALDOS DE CUENTA CONTABLE DE CLIENTES", en
`workspace/Cliente/Modelo Reporte integración Clientes 1.xlsx`). Ese modelo combina las líneas del Informe
Control Contable Módulos (`PROC_LIST_CONTROL_MOV_CONTABLE`) de esa cuenta con el saldo del crédito y los
datos de cartera. Hoy ese cruce se hace a mano.

La separación gravado/exento para la base de IVA no forma parte de este listado: queda solo en el reporte
de recupero de IVA (`PROC_LIST_RECUPERO_IVA`, panel "Recupero de Iva").

## What Changes

- Nuevo SP de listado `PROC_LIST_INTEG_CLI_CONTADO(P_FECHA_DESDE, P_FECHA_HASTA)`. Toma las líneas de
  `PROC_LIST_CONTROL_MOV_CONTABLE` filtradas por la cuenta 1.1.06.004.001 y agrega a cada una el saldo del
  crédito y los datos de cartera, con las columnas del Excel modelo y en su orden.
  - Una línea de fondos que imputa cuotas de varios créditos se abre en una fila por crédito. El importe de
    cada fila es proporcional a lo imputado a ese crédito y el debe y el haber totales no cambian.
  - `SALDO_ANTERIOR` es el saldo del crédito antes del movimiento; `SALDO_FINAL` = anterior + debe - haber.
  - Las líneas sin crédito toman los datos de cartera de la misma factura (y de su contrato, si tiene).
    Las que no llegan a ninguna factura (anticipos sin facturar) salen con esas columnas vacías.
- Dos SPs privados nuevos que arman los datos de cartera: `PRV_GET_CARTERA_CREDITO` (desde un crédito, con
  el mismo criterio que el reporte de cartera `CONSULTA_DEUDA_CREDITOS_HIST4`) y
  `PRV_GET_CARTERA_COMPROBANTE` (desde una factura y su contrato).
- Nuevo webservice `PROC_LIST_INTEG_CLI_CONTADO` (DATASET_SQL, categoría 1000) y nuevo panel del exportador
  "Integración Saldo Clientes Contado", con Desde / Hasta.
- `PROC_LIST_CONTROL_MOV_CONTABLE` no se modifica.
- Base de trabajo: **tepic-prod**, dentro de la excepción acordada hasta ~2026-12-01. El desarrollador sube
  todo al repositorio de migraciones al terminar. Webservice y panel se dan de alta con scripts, porque
  `jk3-TEPIC` apunta a la base de desarrollo.

## Capabilities

### New Capabilities

- `exportador_excel/integracion-saldo-clientes-contado`: listado exportable desde el exportador Excel que
  integra el saldo de la cuenta CLIENTES CONTADO por crédito/contrato, con saldo anterior y final del
  crédito y datos de cartera.

### Modified Capabilities

(ninguna)

## Fuera de alcance

- Gravado/exento e IVA (reporte de recupero de IVA).
- Modificar `PROC_LIST_CONTROL_MOV_CONTABLE`. El `COD_ASIENTO` que ese SP devuelve en las líneas de fondos
  arrastra el valor de la última línea de módulos (no se reinicia en el segundo `FOR`); el listado nuevo no lo
  usa (ver design.md D5) y el SP base queda como está.
- Estado histórico del contrato a una fecha (no se lleva histórico).

## Impact

- **Formulario**: `JK3-ADA/Forms/111741648-exportador_excel` (`abm/exportador_excel`). Sin cambios de
  controles ni eventos: el panel nuevo se elige en `cbPaneles` y el exportador resuelve el webservice con
  `PROC_GET_WS_PANEL`.
- **Tools MCP**: ninguna (no hay cambio estructural; `jk3-TEPIC` apunta a desarrollo).
- **BD (tepic-prod)**, todo nuevo, scripts en `db-scripts/exportador_excel/pendientes/`:
  - `CREATE OR ALTER PROCEDURE PRV_GET_CARTERA_CREDITO`, `PRV_GET_CARTERA_COMPROBANTE` y
    `PROC_LIST_INTEG_CLI_CONTADO` (no existen hoy).
  - Alta del webservice con `PROC_INS_METODOS_WEBSERVICES` / `PROC_INS_PARAMS_METODOS_WEBSERV` (usuario
    1522 `USUARIOPRO`).
  - Alta del panel en `PANELES` y `PARAMETROS_PANELES`.
  - Sin cambios de esquema (no hay tablas nuevas). El SP escribe y borra sus propias filas en
    `TABLA_TEMPORAL_FILTRO` (tabla persistente que `PROC_LIST_CONTROL_MOV_CONTABLE` usa como filtro de cuentas).
- **Objetos existentes**: solo se leen o se invocan (`PROC_LIST_CONTROL_MOV_CONTABLE`,
  `PROC_TIPO_CONT_POR_CREDITO`, `PROC_CONTRATO_DE_CREDITO`, `PROC_PROPUESTA_POR_CREDITO`,
  `LUGAR_COBRO_SEGUN_MEDIO`, `MOVIMIENTOS_FONDOS`, `CUOTAS`, `CREDITOS`, `COMPROBANTES`, `CONTRATOS`,
  `PROPUESTA` y catálogos). No se modifica ningún SP, webservice, browser ni reporte existente, así que no
  aplica `JKMT_DONDE_SE_USA`.
- **dependencias.json**: sin cambios (el exportador invoca el webservice por el panel).
- **Divergencia tepic-prod / DESARROLLO**: esperable durante la excepción.
