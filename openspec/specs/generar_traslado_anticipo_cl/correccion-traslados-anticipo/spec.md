# generar_traslado_anticipo_cl/correccion-traslados-anticipo Specification

## Purpose

Define cómo se detectan, listan para contabilidad y corrigen en fondos los traslados de anticipos de
clientes ya generados que están duplicados, exceden el anticipo o tienen el vínculo de la cuota en el
traslado equivocado.

## Requirements

### Requirement: Cobros a revisar
La corrección MUST revisar cada cobro de origen de traslados vigentes (tipo 10895, `ANULADO = 0`, sin reversión) que cumpla al menos una condición: la suma de sus traslados supera su `TOTAL` en más de $1, tiene un traslado con `TOTAL <= 0`, o tiene un traslado con `TOTAL > 0` al que no apunta ninguna cuota ni cuota periódica.

#### Scenario: Recibo con tres traslados
- **WHEN** se corre el diagnóstico y A-H001-00032420 ($86.940) tiene traslados por $86.940, $85.365 y $0
- **THEN** sus tres traslados quedan registrados en `FIX_TRASL_ANT_CLI_CASOS`

#### Scenario: Diferencia de redondeo
- **WHEN** la suma de los traslados de R-0001-00004895 supera su total en $0,71 y todos tienen cuotas
- **THEN** el cobro no se revisa

### Requirement: Clasificación de cada traslado
Los traslados de un cobro revisado MUST clasificarse en orden de carga (`FECHA_HORA_CARGA`, después `COD_MOVIMIENTO_FONDO`), acumulando el importe correcto contra el `TOTAL` del cobro: `CERO` si su total es ≤ 0, `DUPLICADO` si el cobro ya estaba cubierto, `EXCESO` si lo cubre solo en parte y `OK` en otro caso.

#### Scenario: Primer contabilizado se queda
- **WHEN** el cobro A-H001-00032378 tiene T-AC00-00000519 (cargado el 2026-03-07) y T-AC00-00014194 (2026-04-28), ambos por $16.275
- **THEN** T-AC00-00000519 queda `OK` y T-AC00-00014194 `DUPLICADO` con ajuste de $16.275

#### Scenario: Traslado por el doble
- **WHEN** el cobro A-H004-00032311 ($62.000) tiene un único traslado T-AC00-00014581 por $124.000
- **THEN** queda `EXCESO` con importe correcto de $62.000 y ajuste de $62.000

#### Scenario: Traslado en cero
- **WHEN** T-AC00-00015531 tiene `TOTAL` = 0
- **THEN** queda `CERO` con ajuste de $0

### Requirement: Listado para el asiento de ajuste
`FIX_TRASL_ANT_CLI_CASOS` MUST registrar por traslado: cobro de origen, cliente, número, fecha, asiento, total, clase, importe correcto, importe de ajuste y las cuentas contables (código y descripción) de sus renglones debe y haber, para listar el ajuste por mes y par de cuentas.

#### Scenario: Ajuste mensual
- **WHEN** contabilidad consulta los casos con `IMPORTE_AJUSTE <> 0` agrupados por mes de `FECHA` y cuentas
- **THEN** obtiene, por mes, cada par de cuentas debe/haber con la cantidad de traslados y el importe a revertir

### Requirement: Simulación sin cambios
`PROC_FIX_TRASLADOS_ANT_CLI` con `P_SIMULAR = 1` MUST llenar `FIX_TRASL_ANT_CLI_CASOS` y devolver el resumen sin modificar movimientos, comprobantes, cuotas ni cuotas periódicas.

#### Scenario: Corrida de prueba
- **WHEN** se ejecuta `PROC_FIX_TRASLADOS_ANT_CLI(1, <usuario>)`
- **THEN** devuelve cantidades e importe total de ajuste y ninguna fila de `MOVIMIENTOS_FONDOS`, `CUOTAS` o `CUOTAS_PERIODICAS` cambia

### Requirement: Desvincular duplicados y traslados en cero
Con `P_SIMULAR = 0`, cada traslado `DUPLICADO` o `CERO` MUST quedar con `COD_MOVIMIENTO_FONDO_ASOC` y `COD_MOVIMIENTO_TRAS_ANT` en `NULL` y una observación con la tarea 6933, sin cambiar su total, su detalle ni su asiento.

#### Scenario: Duplicado del recibo A-H001-00032420
- **WHEN** se aplica la corrección
- **THEN** T-AC00-00015176 y T-AC00-00015531 dejan de estar asociados a A-H001-00032420 y conservan su `COD_ASIENTO_CONTABLE`

### Requirement: Partir el traslado con exceso
Con `P_SIMULAR = 0`, cada traslado `EXCESO` MUST quedar por el importe correcto (total, renglones de `DET_MOVIMIENTOS_FONDOS` y neto del comprobante) y MUST crearse un movimiento nuevo del mismo tipo y talonario por el exceso, con las mismas cuentas, sin cobro asociado y con el mismo `COD_ASIENTO_CONTABLE`.

#### Scenario: Traslado de $124.000
- **WHEN** se aplica la corrección sobre T-AC00-00014581
- **THEN** T-AC00-00014581 queda en $62.000 asociado a A-H004-00032311 y hay un traslado nuevo por $62.000 sin asociar, con el asiento de T-AC00-00014581

### Requirement: Reapuntar las cuotas al traslado correcto
Las cuotas y cuotas periódicas de un cobro revisado MUST apuntar a un traslado `OK` o `EXCESO` del mismo cobro: al único si hay uno solo, o al de igual importe que su grupo (crédito en cuotas; configuración + comprobante de facturación en cuotas periódicas) si hay varios. Nunca MUST quedar en `NULL`.

#### Scenario: Un solo traslado válido
- **WHEN** las cuotas 145527/0/1 y 145527/0/2 apuntan a T-AC00-00015531 (`CERO`) y el único traslado válido es T-AC00-00253061
- **THEN** ambas quedan apuntando a T-AC00-00253061

#### Scenario: Varios traslados válidos por importe
- **WHEN** las cuotas del crédito 145764 ($94.850) apuntan a T-AC00-00014356 ($1.575) y existe T-AC00-00014354 por $94.850 sin cuotas
- **THEN** las cuotas del crédito 145764 quedan apuntando a T-AC00-00014354

### Requirement: Casos sin resolución automática
Si un cobro revisado no tiene traslados válidos, o algún grupo no coincide con exactamente un traslado válido, o dos grupos coinciden con el mismo traslado, o un traslado `EXCESO` no tiene exactamente dos renglones, todos sus traslados MUST quedar con `ESTADO = 'MANUAL'` y el cobro no se modifica.

#### Scenario: Importes que no coinciden
- **WHEN** las cuotas de R-SBR0-00001128 no coinciden por importe con sus traslados migrados
- **THEN** sus filas quedan `MANUAL` y sus movimientos y cuotas no cambian

### Requirement: Respaldo y reejecución
Todo valor modificado MUST respaldarse antes en `FIX_TRASL_ANT_CLI_RESP`. Una segunda ejecución con `P_SIMULAR = 0` MUST NOT modificar traslados ya marcados como `APLICADO`.

#### Scenario: Segunda ejecución
- **WHEN** se ejecuta la corrección por segunda vez sin casos nuevos
- **THEN** no cambia ninguna fila de movimientos ni de cuotas y no se agregan respaldos
