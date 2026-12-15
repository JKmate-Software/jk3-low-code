**Tarea JKmate:** #7131 -- Formulario de devoluciones masivas de saldos a favor de clientes (una por cliente o una por saldo)

# Proposal

## Why

Plenitud devuelve saldos a favor de clientes en lote varias veces al año (oct-2026: 1306 saldos,
tarea 6729; dic-2026: 449 saldos, tarea 7130). Hoy no hay forma de hacerlo desde el sistema: cada
vez se escribe, simula y ejecuta un SP descartable (`TMP_DEV_SALDOS_FAVOR_6729`,
`TMP_DEV_SALDOS_FAVOR_7130`) contra producción. El formulario actual `abm/devolucion_saldos_favor`
(100841290) devuelve de a un cliente y a mano, y la persona que devuelve saldos no es
necesariamente la que los consulta en `abm/saldos_favor_clientes` (111741628).

## What Changes

- Formulario nuevo `abm/devolucion_masiva_saldos_favor` para generar devoluciones de saldos a favor
  en lote, cuando el usuario lo decida:
  - Carga de saldos pendientes por filtros (rango de fechas del saldo, cliente, estado del
    cliente, concepto del pago) o por importación de un Excel con pares movimiento origen +
    cliente (como `DEVOLUCIONES.xlsx` de la tarea 7130), informando las filas del Excel que no
    corresponden a un saldo pendiente.
  - Grilla con selección y totales (cantidad e importe seleccionados).
  - Modalidad: una devolución por saldo o una por cliente (agrupa los saldos del cliente con la
    misma fecha de devolución).
  - Fecha de devolución única; los saldos con fecha posterior se devuelven con su propia fecha.
  - Cuenta haber (por defecto 13797, 28109501 ANTICIPOS PLANES), tipo de comprobante "Devolución
    saldo a favor" y talonario elegidos en pantalla, no fijos en el código.
  - Previsualización sin grabar (cantidad de devoluciones e importe por fecha y cliente) y
    generación de todo el lote en una sola transacción: si una devolución falla, no se graba
    ninguna.
  - Resultado con los comprobantes y movimientos generados.
- Cada devolución se graba igual que la del formulario individual: carga las tablas `SEMI_*` del
  movimiento de fondos y llama a `PROC_GRABAR_MOV_FONDOS_JK3` (el mismo SP que usa el ABM
  `abm/movimientosfondos` al guardar), con usuario de caja, usuario y módulo del operador.
- Cuentas del debe como el formulario individual (`PROC_CUENTAS_DEBE_DEV_SALFAVOR`): la cuenta del
  haber del pago original y, si tenía varias, el saldo prorrateado entre ellas, redondeado a 2
  decimales con el ajuste en la última línea (debe = haber). Los scripts de las tareas 6729/7130
  omitían esos pagos; este formulario no.
- Fuera de alcance: saldos que vienen de una nota de crédito (sin pago de origen; se siguen
  devolviendo con el formulario individual), generar el asiento contable (sigue en la importación contable habitual),
  revertir o anular devoluciones en lote (circuito actual de reversión de movimientos) y modificar
  el formulario individual 100841290.

## Capabilities

### New Capabilities
- `devolucion_masiva_saldos_favor/devolucion-masiva-saldos-favor`: selección de saldos a favor
  pendientes (filtros o Excel), previsualización y generación atómica de devoluciones por saldo o
  por cliente, con prorrateo de cuentas, numeración del talonario y marca de los saldos devueltos.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario afectado**: nuevo, `JK3-ADA/Forms/<cod>-devolucion_masiva_saldos_favor/` (el código
  lo asigna `crear_formulario`). Referencias de solo lectura: `100841290-devolucion_saldos_favor`
  (en `JK3-ADA/Inspect/`), `100385020-generar_traslado_anticipo_cl` (combos de tipo de comprobante
  y talonario).
- **Tools MCP**: `crear_formulario` (vía `jkmate-form-catalogo`), `crear_control`,
  `agregar_columna_grilla`, `crear_evento_formulario`/`crear_evento_control`,
  `crear_webservice_desde_procedure`, `linkear_webservice_formulario`, `compilar_y_previsualizar`;
  al final, `enviar_formulario_vcs` (vía `jkmate-form-checkout`).
- **Base de datos** (scripts en `db-scripts/devolucion_masiva_saldos_favor/pendientes/`), todos
  objetos nuevos:
  - Excepción `EX_DEV_SALDOS_FAVOR` y tabla de staging `SEMI_DEV_SALDOS_FAVOR`.
  - SPs `PROC_INS_SEMI_DEV_SALDOS_FAV`, `PROC_INS_SEMI_DEV_SALDOS_XLS`,
    `PROC_GET_SEMI_DEV_SALDOS_FAV`, `PROC_SEL_SEMI_DEV_SALDOS_FAV`, `PROC_DEL_SEMI_DEV_SALDOS_FAV`,
    `PROC_GET_SEMI_DEV_SAL_PREVIEW`, `PROC_UPD_SEMI_DEV_SALDOS_FAV` y los privados
    `PRV_GET_NRO_TENTATIVO_TAL`, `PRV_GET_CTAS_DEBE_DEV_SALDO`, `PRV_GET_PLAN_DEV_SALDOS_FAV` y
    `PRV_VAL_PARAMS_DEV_SALDOS`.
  - Sin cambios sobre objetos existentes: `PROC_GRABAR_MOV_FONDOS_JK3`,
    `PROC_GET_PROX_NRO_COMPROB_GEN`, `PROC_GET_TIPO_COMP_X_TCUSUMOD`,
    `PROC_GET_TALONARIOS_ACT_X_TC` y `PROC_BUSCAR_CUENTAS_FONDOS_JK3` solo se invocan.
- **Dependencias a declarar** en `dependencias/dependencias.json` del formulario nuevo: webservices
  de los SPs públicos de arriba, más `PROC_GET_TIPO_COMP_X_TCUSUMOD`,
  `PROC_GET_TALONARIOS_ACT_X_TC` y `PROC_BUSCAR_CUENTAS_FONDOS_JK3` (datasets de los combos) y
  `PROC_GET_FORMATO_COMPROBANTE` (impresión de una devolución generada).
- **Prerrequisito**: el script 38 del repositorio de migraciones (`apt-movfondos-total-exacto`,
  modifica `PROC_GRABAR_MOV_FONDOS_JK3`) está pendiente en DESARROLLO; aplicarlo antes de probar.
