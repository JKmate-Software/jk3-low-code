# correccion-iva-exento-migrado Specification

## Purpose

Corregir las facturas migradas de Intelisis cuyo renglón de un artículo de criptas exento quedó grabado
con IVA y que todavía tienen saldo, dejándolas como una factura exenta de JakeMate sin cambiar su total, con
simulación previa y respaldo reversible.

## Requirements

### Requirement: Alcance de la corrección
`PROC_FIX_IVA_CRIPTAS_MIGRADAS` SHALL tomar solo los renglones de `DET_COMPROBANTES` cuyo artículo pertenece
a un subgrupo de las agrupaciones 11003, 11014, 11015 o 11016, con `IVA_DISCRIMINADO + IVA_NO_DISCRIMINADO
<> 0`, en comprobantes con `ANULADO = 0`, `FECHA <= P_FECHA_HASTA` y con saldo (ver "Solo facturas con
saldo"). Los demás renglones y comprobantes no se modifican.

#### Scenario: Renglón de cripta exenta migrado con IVA y con saldo
- **WHEN** se ejecuta `PROC_FIX_IVA_CRIPTAS_MIGRADAS('2025-12-31', 0)` y la factura 10407 M-0001-00068795
  (2012) tiene un renglón de la agrupación 11014 con `IVA_DISCRIMINADO` 6.756,965, y su crédito está
  VIGENTE, sin baja y con cuotas sin rendir
- **THEN** ese renglón y su factura se corrigen

#### Scenario: Agrupación gravada fuera de alcance
- **WHEN** una factura tiene un renglón de la agrupación 11002, 11004 u 11005 con IVA
- **THEN** ese renglón y la cabecera conservan su IVA

#### Scenario: Factura de 2026
- **WHEN** una factura con renglón de la agrupación 11014 o 11015 con IVA tiene fecha en 2026
- **THEN** no se modifica

#### Scenario: Renglón ya corregido
- **WHEN** se vuelve a ejecutar el SP sobre facturas ya corregidas
- **THEN** no encuentra renglones con IVA en esas agrupaciones, no modifica nada y no agrega filas a
  `RESPALDOS_FIX_IVA_CRIPTAS`

### Requirement: Solo facturas con saldo
El SP SHALL tomar un comprobante solo si su `COD_CREDITO` apunta a un crédito que cumple todo esto:
`FECHA_BAJA` nula, `ANULADO = 0`, un estado de deuda con `ESTADOS_DEUDAS.ACTIVA = 1` y al menos una cuota
con `ANULADO <> 1` y `FECHA_RENDICION` nula.

#### Scenario: Factura de contado sin crédito
- **WHEN** una factura con el mismo síntoma no tiene `COD_CREDITO` (por ejemplo, 10407 M-0001-00008506)
- **THEN** no se modifica

#### Scenario: Crédito dado de baja o con estado no activo
- **WHEN** el crédito de la factura tiene `FECHA_BAJA`, está anulado o tiene un estado de deuda con
  `ACTIVA = 0` (por ejemplo, 2011 CANCELADO o 2017 CONCLUIDO)
- **THEN** la factura no se modifica

#### Scenario: Crédito sin cuotas pendientes de rendir
- **WHEN** el crédito está VIGENTE pero todas sus cuotas no anuladas tienen `FECHA_RENDICION`
- **THEN** la factura no se modifica

### Requirement: Renglón corregido como exento
Cada renglón alcanzado SHALL quedar con `CONDICION_IMPUESTO = 'Exento'`, `NETO` igual al `TOTAL` previo,
`IVA_DISCRIMINADO = 0` e `IVA_NO_DISCRIMINADO = 0`. `TOTAL`, `NETO_CALC` e `IVA_CALC` son columnas calculadas
y no se escriben: `TOTAL` no cambia, `NETO_CALC` queda igual a `TOTAL` e `IVA_CALC` en 0. `IMPORTE` y
`CANTIDAD` no cambian.

#### Scenario: Renglón de 48.987,999
- **WHEN** el renglón de 10407 M-0001-00068795 tiene `NETO` 42.231,034, `IVA_DISCRIMINADO` 6.756,965 y
  `TOTAL` 48.987,999
- **THEN** queda con `CONDICION_IMPUESTO` 'Exento', `NETO` 48.987,999, `NETO_CALC` 48.987,999, IVA en 0 y
  `TOTAL` 48.987,999

### Requirement: Descuentos del renglón con el patrón exento
Cada fila de `DET_COMPROBANTES_DESCUENTOS` del renglón alcanzado (`TABLA_DETALLE = 'DET_COMPROBANTES'` y
`ORDEN_DETALLE = ORDEN` del renglón) SHALL quedar con `IMPORTE` sin cambios y `NETO`, `NO_GRAVADO`, `EXENTO`,
`IVA_DISCRIMINADO` e `IVA_NO_DISCRIMINADO` en 0. Sus columnas calculadas `TOTAL`, `NETO_CALC` e `IVA_CALC`
quedan en 0, como el descuento de una factura exenta nativa (10407 M-0001-00138329: `IMPORTE` 5.500 y todo
lo demás en 0).

#### Scenario: Descuento migrado al doble
- **WHEN** el descuento de 10407 M-0001-00068795 tiene `IMPORTE` 6.564,8, `EXENTO` 6.564,8, `NETO` 5.659,31,
  `IVA_DISCRIMINADO` 905,49 y `TOTAL` 13.129,6
- **THEN** queda con `IMPORTE` 6.564,8 y `TOTAL`, `NETO`, `EXENTO`, `IVA_DISCRIMINADO`, `NETO_CALC` e
  `IVA_CALC` en 0

### Requirement: Cabecera sin cambio de total
La cabecera en `COMPROBANTES` SHALL sumar a `NETO` y restar de `IVA` el IVA del renglón alcanzado menos el
IVA de sus descuentos. `TOTAL`, `EXENTO` y `NO_GRAVADO` no cambian. `TOTAL` es calculada en `COMPROBANTES` y
no se escribe: queda igual porque el ajuste pasa de `IVA` a `NETO`. El IVA de otros renglones no alcanzados
se conserva.

#### Scenario: Factura con descuento
- **WHEN** 10407 M-0001-00068795 tiene `NETO` 36.571,724, `IVA` 5.851,476 y `TOTAL` 42.423,2
- **THEN** queda con `NETO` 42.423,2 (± 0,001 por el redondeo del migrado), `IVA` 0 y `TOTAL` 42.423,2

#### Scenario: Factura con otro renglón gravado
- **WHEN** una factura tiene, además del renglón alcanzado, otro renglón con IVA
- **THEN** la cabecera conserva en `IVA` el IVA de ese otro renglón

### Requirement: Respaldo previo reversible
Antes de modificar una fila, el SP SHALL guardar en `RESPALDOS_FIX_IVA_CRIPTAS` sus valores originales
(cabecera, renglón y cada descuento), con la tabla de origen y su clave, para poder revertir la corrección
con un `UPDATE` desde el respaldo.

#### Scenario: Respaldo de una factura corregida
- **WHEN** se corrige 10407 M-0001-00068795
- **THEN** `RESPALDOS_FIX_IVA_CRIPTAS` tiene una fila de `COMPROBANTES`, una de `DET_COMPROBANTES` y una de
  `DET_COMPROBANTES_DESCUENTOS` con los importes previos (por ejemplo, la de cabecera con `NETO`
  36.571,724 e `IVA` 5.851,476)

### Requirement: Modo simulación
Con `P_SIMULAR = 1` el SP SHALL devolver el mismo resumen que una ejecución real (facturas, renglones,
descuentos e IVA a corregir) sin modificar ni respaldar ninguna fila.

#### Scenario: Simulación hasta 2025
- **WHEN** se ejecuta `PROC_FIX_IVA_CRIPTAS_MIGRADAS('2025-12-31', 1)` en tepic-prod antes de corregir
- **THEN** devuelve `RESULTADO` 1 con 11 facturas, 11 renglones, 8 descuentos, `IVA_RENGLONES` 44.862,887
  e `IVA_CABECERAS` igual a `IVA_RENGLONES` menos el IVA de los descuentos (3.419,834), y
  `RESPALDOS_FIX_IVA_CRIPTAS` sigue vacía (números del relevamiento del 2026-11-23; pueden bajar si algún
  crédito termina de rendir antes de ejecutar)

### Requirement: Validación de parámetros
El SP SHALL devolver `RESULTADO = 0` con un `MENSAJE_ERROR` y sin modificar nada si `P_FECHA_HASTA` o
`P_SIMULAR` son nulos, si `P_SIMULAR` no es 0 ni 1, o si `P_FECHA_HASTA` es posterior a 2025-12-31.

#### Scenario: Fecha posterior al tope
- **WHEN** se ejecuta `PROC_FIX_IVA_CRIPTAS_MIGRADAS('2026-03-31', 1)`
- **THEN** devuelve `RESULTADO` 0 con un mensaje que indica que la corrección solo aplica hasta
  2025-12-31

#### Scenario: Parámetro nulo
- **WHEN** se ejecuta el SP con `P_SIMULAR` nulo
- **THEN** devuelve `RESULTADO` 0 con un mensaje de parámetro faltante
