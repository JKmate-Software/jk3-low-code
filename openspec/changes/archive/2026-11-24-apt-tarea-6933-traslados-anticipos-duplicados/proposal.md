**Tarea JKmate:** #6933 -- Detectar traslados de anticipos de clientes duplicados o que no correspondan (Recupero de IVA Tepic)

# Proposal

## Why

En Tepic hay anticipos de clientes trasladados más de una vez o por un importe que no corresponde
(caso testigo: el recibo A-H001-00032420, de $86.940, tiene tres traslados: T-AC00-00253061 por
$86.940, T-AC00-00015176 por $85.365 y T-AC00-00015531 por $0). Esto infla la cuenta de anticipos
trasladados en contabilidad y hace que el listado de Recupero de IVA (`PROC_LIST_RECUPERO_IVA`) tome
el traslado equivocado: no cierra contra el mayor. Las causas siguen activas en el formulario
`abm/generar_traslado_anticipo_cl`, así que los casos se siguen generando.

## What Changes

- **Diagnóstico y listado de casos** en tepic-prod, con las cuentas contables afectadas y el importe
  de ajuste por mes, para que contabilidad registre un asiento mensual de ajuste. Patrones relevados
  al 2026-11-24:
  - **A. Traslado duplicado** (4 recibos, $120.230): más de un traslado vigente sobre el mismo
    recibo, cuya suma supera el total del recibo.
  - **B. Traslado por un importe mayor al recibo** (6 casos, $87.475): un único traslado JK3 por el
    doble (o más) de lo que corresponde.
  - **C. Vínculo de la cuota en otro traslado** (≈30 traslados): las cuotas del crédito apuntan a un
    traslado hermano (a veces uno de $0) en lugar del suyo, y el listado de Recupero de IVA usa el
    importe equivocado.
- **Corrección en fondos** (sin tocar asientos contables):
  - A: queda vigente el primer traslado contabilizado; los demás se desvinculan del recibo de origen
    y de las cuotas.
  - B: se **parte** el movimiento de traslado en el importe correcto (sigue vinculado) y un
    movimiento nuevo por el exceso, desvinculado, que comparte el asiento original.
  - C y traslados de $0: las cuotas y cuotas periódicas se reapuntan al traslado correcto (nunca a
    `NULL`).
- **Corrección de la causa** en los dos SP del formulario:
  - `PROC_GET_MOV_TRASL_CLI`: deja de multiplicar el importe por cada comprobante del crédito y por
    cada renglón pasivo del recibo, y no ofrece renglones en $0.
  - `PROC_GEN_MOV_TRASL_ANT_CLI_JK3`: no genera traslados en $0, rechaza trasladar un anticipo ya
    trasladado o por encima del total del recibo (doble click, cuotas migradas sin marca) y no pisa
    la marca de una cuota que ya tiene traslado.

## Capabilities

### New Capabilities
- `generar_traslado_anticipo_cl/traslado-anticipo-cliente`: reglas de generación del traslado de
  anticipos de clientes (importe, un solo traslado por anticipo, vínculo cuota → traslado).
- `generar_traslado_anticipo_cl/correccion-traslados-anticipo`: diagnóstico, listado contable y
  corrección de los traslados ya generados con duplicado, exceso o vínculo equivocado.

### Modified Capabilities
<!-- Ninguna: openspec/specs/ no tiene specs del formulario generar_traslado_anticipo_cl. -->

## Impact

- **Formulario afectado:** `abm/generar_traslado_anticipo_cl` (`JK3-ADA/Forms/100385020-generar_traslado_anticipo_cl/`).
  No se tocan controles ni eventos: sin tools MCP de estructura.
- **Cambios de BD:**
  - `PROC_GET_MOV_TRASL_CLI` (`CREATE OR ALTER`, misma firma). Consumidor (`JKMT_DONDE_SE_USA`):
    webservice `Get_Mov_Trasl_Cli` → `abm/generar_traslado_anticipo_cl`, `BTN_ACTUALIZAR`
    (riesgo MEDIO: cambia la lógica interna, misma firma).
  - `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` (`CREATE OR ALTER`, misma firma). Consumidor: webservice
    `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` → `abm/generar_traslado_anticipo_cl`, `BTN_PROCESAR`
    (riesgo MEDIO: lógica interna; devuelve `RESULTADO = 0` en dos validaciones nuevas).
  - Objetos temporales solo en tepic-prod para la corrección: tablas `FIX_TRASL_ANT_CLI_CASOS` y
    `FIX_TRASL_ANT_CLI_RESP`, y SP `PROC_FIX_TRASLADOS_ANT_CLI`. Se borran al validar el resultado.
  - Datos en tepic-prod: `MOVIMIENTOS_FONDOS`, `DET_MOVIMIENTOS_FONDOS`, `COMPROBANTES` (traslados
    partidos), `CUOTAS` y `CUOTAS_PERIODICAS` (`COD_MOVIMIENTO_TRAS_ANT`).
- **Contabilidad:** no se modifican asientos existentes; el ajuste es un asiento manual por mes que
  arma contabilidad con el listado.
- **Recupero de IVA:** `PROC_LIST_RECUPERO_IVA` no cambia; con las cuotas bien vinculadas toma el
  traslado y el importe correctos.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
