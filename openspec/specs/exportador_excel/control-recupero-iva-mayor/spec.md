# exportador_excel/control-recupero-iva-mayor Specification

## Purpose

Permite a contabilidad validar el reporte de recupero de IVA contra el mayor de las cuentas CLIENTES CONTADO
e IVA TRASLADADO. Desde el exportador Excel se listan solo los movimientos de fondos y comprobantes en los
que el reporte y el mayor no coinciden.

## Requirements

### Requirement: Cruce de CLIENTES CONTADO por movimiento de fondos
`PROC_LIST_CRUCE_RECUPERO_IVA(P_FECHA_DESDE, P_FECHA_HASTA)` SHALL comparar, por movimiento de fondos, la
suma de `TOTAL` de `PROC_LIST_RECUPERO_IVA` en el período contra el neto `HABER - DEBE` de la cuenta
contable de `CUENTAS_FONDOS` 13650 (CLIENTES CONTADO) en los asientos de `MOVIMIENTOS_FONDOS` del período.
Devuelve, con `CUENTA = 'CLIENTES CONTADO'`, solo los movimientos cuya diferencia no sea cero.

#### Scenario: Movimiento que coincide no se lista
- **WHEN** se ejecuta `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-18', '2026-09-18')` en tepic-prod
- **THEN** el movimiento 685937 (R-0001-00014729, 31.551,13 en el reporte y en el mayor) no aparece en el resultado

#### Scenario: Totales de CLIENTES CONTADO concilian con el listado
- **WHEN** se ejecuta el listado para un período
- **THEN** la suma de `TOTAL_REPORTE - NETO_MAYOR` de las filas con `CUENTA = 'CLIENTES CONTADO'` es igual a la diferencia entre el `TOTAL` de `PROC_LIST_RECUPERO_IVA` y el neto de la cuenta en los asientos de movimientos de fondos considerados para el mismo período

### Requirement: Cruce de IVA TRASLADADO por comprobante
`PROC_LIST_CRUCE_RECUPERO_IVA` SHALL comparar, por comprobante, la suma de `IVA` de `PROC_LIST_RECUPERO_IVA`
en el período contra el neto `HABER - DEBE` de la cuenta IVA TRASLADADO (`CUENTAS.COD_CUENTA` 4003) en los
asientos del período vinculados por `ASIENTOS_MODULOS` con `MODULO = 'MOD_VENTAS'` y comprobante no anulado.
Devuelve, con `CUENTA = 'IVA TRASLADADO'`, solo los comprobantes cuya diferencia no sea cero.

#### Scenario: Comprobante anulado no entra al mayor
- **WHEN** un comprobante de `MOD_VENTAS` del período tiene `ASIENTOS_MODULOS.COMPROBANTE_ANULADO = 1`
- **THEN** su renglón en la 4003 no se considera en el lado del mayor

#### Scenario: Provisión mensual fuera del cruce
- **WHEN** el período incluye el asiento "PROVISION IVA POR PAGAR" que debita la 4003
- **THEN** ese asiento no se considera, porque no está vinculado a un comprobante de `MOD_VENTAS`

#### Scenario: Totales de IVA TRASLADADO concilian con el listado
- **WHEN** se ejecuta el listado para un período
- **THEN** la suma de `TOTAL_REPORTE - NETO_MAYOR` de las filas con `CUENTA = 'IVA TRASLADADO'` es igual a la diferencia entre el `IVA` de `PROC_LIST_RECUPERO_IVA` y el neto de la 4003 en los asientos `MOD_VENTAS` no anulados del mismo período

### Requirement: Clave del comprobante de IVA
En el cruce de IVA TRASLADADO, cada fila del reporte SHALL cruzarse por su factura hija
(`COD_TALONARIO_FACTURA_HIJA` + `NRO_COMPROBANTE_FACTURA_HIJA`) o, si no la tiene, por el comprobante de
origen (`COD_TALONARIO_ORIGEN` + `NRO_COMPROBANTE_ORIGEN`). Del lado del mayor, la clave es
`ASIENTOS_MODULOS.COD_TALONARIO` + `NRO_COMPROBANTE`.

#### Scenario: Factura hija que coincide no se lista
- **WHEN** una cuota cobrada del período tiene factura hija con el mismo IVA en el reporte y en el renglón de la 4003 de su asiento FAC COMPLEMENTARIAS
- **THEN** ese comprobante no aparece en el resultado

#### Scenario: Comprobante de contado se cruza por el comprobante de origen
- **WHEN** una fila de COMPROBANTES CONTADO del reporte no tiene factura hija y su comprobante de origen tiene asiento FAC VENTAS con el mismo IVA en la 4003
- **THEN** ese comprobante no aparece en el resultado

### Requirement: Clave del traslado de anticipo
En el cruce de CLIENTES CONTADO, las filas del reporte que tengan traslado de anticipo SHALL cruzarse por el
movimiento del traslado (identificado por `COD_TALONARIO_TRASLADO` y `NRO_COMPROBANTE_TRASLADO`), porque el
asiento a CLIENTES CONTADO está en el traslado y no en el anticipo original. Las demás filas se cruzan por
`COD_MOVIMIENTO_FONDO`.

#### Scenario: Anticipo trasladado coincide
- **WHEN** se ejecuta el listado del 18/09/2026 y el reporte trae el enganche 683981 trasladado por T-AC00-00016947 (movimiento 686305) por 1.000
- **THEN** ni 683981 ni 686305 aparecen como diferencia de CLIENTES CONTADO

### Requirement: Omitir reversiones
En el cruce de CLIENTES CONTADO, el lado del mayor SHALL excluir los movimientos de fondos revertidos (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO` no nulo) y los movimientos de reversión referenciados por ellos, sin importar si el original y la reversión caen en el mismo período.

#### Scenario: Recibo revertido el mismo día
- **WHEN** se ejecuta el listado del 18/09/2026 y el recibo 685947 (3.937,50) fue revertido por 685958
- **THEN** ninguno de los dos movimientos aparece como diferencia de CLIENTES CONTADO

#### Scenario: Reversión en otro período
- **WHEN** un recibo del período fue revertido por un movimiento de un período posterior
- **THEN** el recibo no se considera en el lado del mayor del período del recibo

### Requirement: Clasificación de cada diferencia
Cada fila devuelta SHALL indicar `CLASIFICACION`, con el mismo criterio en ambas cuentas:
- `SOLO_REPORTE`: sin neto en el mayor.
- `SOLO_MAYOR`: sin filas en el reporte.
- `REDONDEO`: ambos lados presentes y diferencia absoluta de hasta 0,05.
- `IMPORTE_DISTINTO`: ambos lados presentes y diferencia mayor a 0,05.
- `NC_COMPENSADA` (solo IVA TRASLADADO, prevalece sobre las anteriores): una nota de crédito que está solo
  en el mayor y una factura del mismo cliente presente en ambos lados, cuyas diferencias suman hasta 0,05 en
  valor absoluto. Se marcan las dos filas; cada NC se empareja con una sola factura y viceversa.

#### Scenario: Diferencia de redondeo
- **WHEN** el movimiento 686010 suma 4.070,00 en el reporte y 4.069,99 en el mayor de CLIENTES CONTADO
- **THEN** se lista con `CUENTA = 'CLIENTES CONTADO'`, `CLASIFICACION = 'REDONDEO'` y `DIFERENCIA = 0.01`

#### Scenario: Movimiento solo en el mayor
- **WHEN** un movimiento de fondos del período tiene neto en CLIENTES CONTADO y no aparece en el reporte
- **THEN** se lista con `CLASIFICACION = 'SOLO_MAYOR'`, `TOTAL_REPORTE = 0` y `NETO_MAYOR` con el neto de la cuenta

#### Scenario: Nota de crédito solo en el mayor de IVA
- **WHEN** una nota de crédito de ventas del período debita la 4003, no aparece en el reporte y no hay una factura del mismo cliente que la compense
- **THEN** se lista con `CUENTA = 'IVA TRASLADADO'`, `CLASIFICACION = 'SOLO_MAYOR'` y `NETO_MAYOR` negativo

#### Scenario: Nota de crédito que compensa una factura de servicio
- **WHEN** se ejecuta `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')` en tepic-prod y N-0001-00004390 (cliente 253044) debita 502,41 de la 4003 mientras S-0002-00000070 del mismo cliente figura en el reporte con 502,42 menos que en el mayor
- **THEN** ambas filas se listan con `CLASIFICACION = 'NC_COMPENSADA'` y con sus diferencias sin cambios (+502,41 y -502,42); lo mismo vale para N-0001-00004407 / S-0003-00000039 y N-0001-00004408 / S-0003-00000038

#### Scenario: NC de cancelación sin factura que la compense
- **WHEN** las NC G-0001-00000040 a 45 de septiembre 2026 debitan la 4003 y no hay factura de sus clientes con la diferencia opuesta
- **THEN** siguen listándose con `CLASIFICACION = 'SOLO_MAYOR'`

### Requirement: Datos de cada fila
Cada fila SHALL incluir `CUENTA`, `COD_MOVIMIENTO_FONDO` (solo en CLIENTES CONTADO), fecha, tipo y número
de comprobante, cliente (código y nombre), `TOTAL_REPORTE`, `NETO_MAYOR`, `DIFERENCIA`
(`TOTAL_REPORTE - NETO_MAYOR`) y `CLASIFICACION`. Las filas se ordenan por cuenta (primero CLIENTES
CONTADO) y después por diferencia absoluta descendente.

#### Scenario: Importe del reporte según la cuenta
- **WHEN** se lista una diferencia
- **THEN** `TOTAL_REPORTE` es la suma de `TOTAL` del reporte si `CUENTA = 'CLIENTES CONTADO'` y la suma de `IVA` si `CUENTA = 'IVA TRASLADADO'`

#### Scenario: Fila identificable sin consultar otra pantalla
- **WHEN** la contadora exporta el listado
- **THEN** cada fila trae cuenta, comprobante y cliente suficientes para ubicar el movimiento o la factura en el sistema

### Requirement: Validación de parámetros
`PROC_LIST_CRUCE_RECUPERO_IVA` SHALL devolver una única fila con `RESULTADO = 0` y `MENSAJE_ERROR` en estos casos:
- falta `P_FECHA_DESDE` o `P_FECHA_HASTA`;
- `P_FECHA_DESDE` es posterior a `P_FECHA_HASTA`;
- no se encuentra la cuenta contable de CLIENTES CONTADO o la cuenta IVA TRASLADADO.

En el resto de los casos, cada fila lleva `RESULTADO = 1`.

#### Scenario: Rango invertido
- **WHEN** se ejecuta con `P_FECHA_DESDE = '2026-09-30'` y `P_FECHA_HASTA = '2026-09-01'`
- **THEN** devuelve una fila con `RESULTADO = 0` y un mensaje que indica que la fecha desde es posterior a la fecha hasta

### Requirement: Panel del exportador
El exportador `abm/exportador_excel` SHALL ofrecer el panel "Control Recupero de IVA vs Mayor", que genera
el Excel desde el webservice `PROC_LIST_CRUCE_RECUPERO_IVA`. Sus parámetros son Fecha Desde
(`P_FECHA_DESDE`) y Fecha Hasta (`P_FECHA_HASTA`).

#### Scenario: Exportar el control de un mes
- **WHEN** el usuario elige el panel en `cbPaneles`, presiona `btnConstruir`, carga 01/09/2026 y 30/09/2026 y presiona `btnExportar`
- **THEN** se descarga un Excel con las diferencias de septiembre de 2026 de ambas cuentas
