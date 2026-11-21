# Spec Delta

## Purpose

Permite a contabilidad validar el reporte de recupero de IVA contra el mayor de la cuenta CLIENTES CONTADO,
listando desde el exportador Excel solo los movimientos de fondos en los que ambos no coinciden.

## ADDED Requirements

### Requirement: Cruce por movimiento de fondos
`PROC_LIST_CRUCE_RECUPERO_IVA(P_FECHA_DESDE, P_FECHA_HASTA)` SHALL comparar, por movimiento de fondos, la
suma de `TOTAL` de `PROC_LIST_RECUPERO_IVA` en el período contra el neto `HABER - DEBE` de la cuenta
contable de `CUENTAS_FONDOS` 13650 (CLIENTES CONTADO) en los asientos de `MOVIMIENTOS_FONDOS` del período,
y devolver solo los movimientos cuya diferencia no sea cero.

#### Scenario: Movimiento que coincide no se lista
- **WHEN** se ejecuta `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-18', '2026-09-18')` en tepic-prod
- **THEN** el movimiento 685937 (R-0001-00014729, 31.551,13 en el reporte y en el mayor) no aparece en el resultado

#### Scenario: Totales del período concilian con el listado
- **WHEN** se ejecuta el listado para un período
- **THEN** la suma de `TOTAL_REPORTE - NETO_MAYOR` de las filas devueltas es igual a la diferencia entre el total de `PROC_LIST_RECUPERO_IVA` y el neto de la cuenta en los asientos de movimientos de fondos considerados para el mismo período

### Requirement: Clave del traslado de anticipo
Las filas del reporte que tengan traslado de anticipo SHALL cruzarse por el movimiento del traslado
(identificado por `COD_TALONARIO_TRASLADO` y `NRO_COMPROBANTE_TRASLADO`), porque el asiento a CLIENTES
CONTADO está en el traslado y no en el anticipo original. Las demás filas se cruzan por `COD_MOVIMIENTO_FONDO`.

#### Scenario: Anticipo trasladado coincide
- **WHEN** se ejecuta el listado del 18/09/2026 y el reporte trae el enganche 683981 trasladado por T-AC00-00016947 (movimiento 686305) por 1.000
- **THEN** ni 683981 ni 686305 aparecen como diferencia

### Requirement: Omitir reversiones
El lado del mayor SHALL excluir los movimientos de fondos revertidos (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO` no nulo) y los movimientos de reversión referenciados por ellos, sin importar si el original y la reversión caen en el mismo período.

#### Scenario: Recibo revertido el mismo día
- **WHEN** se ejecuta el listado del 18/09/2026 y el recibo 685947 (3.937,50) fue revertido por 685958
- **THEN** ninguno de los dos movimientos aparece en el resultado

#### Scenario: Reversión en otro período
- **WHEN** un recibo del período fue revertido por un movimiento de un período posterior
- **THEN** el recibo no se considera en el lado del mayor del período del recibo

### Requirement: Clasificación de cada diferencia
Cada fila devuelta SHALL indicar `CLASIFICACION`: `SOLO_REPORTE` (sin neto en el mayor), `SOLO_MAYOR`
(sin filas en el reporte), `REDONDEO` (ambos lados presentes y diferencia absoluta de hasta 0,05) o
`IMPORTE_DISTINTO` (ambos lados presentes y diferencia mayor a 0,05).

#### Scenario: Diferencia de redondeo
- **WHEN** el movimiento 686010 suma 4.070,00 en el reporte y 4.069,99 en el mayor
- **THEN** se lista con `CLASIFICACION = 'REDONDEO'` y `DIFERENCIA = 0.01`

#### Scenario: Movimiento solo en el mayor
- **WHEN** un movimiento de fondos del período tiene neto en CLIENTES CONTADO y no aparece en el reporte
- **THEN** se lista con `CLASIFICACION = 'SOLO_MAYOR'`, `TOTAL_REPORTE = 0` y `NETO_MAYOR` con el neto de la cuenta

### Requirement: Datos de cada fila
Cada fila SHALL incluir el movimiento cruzado (`COD_MOVIMIENTO_FONDO`), su fecha, tipo y número de comprobante, cliente (código y nombre), `TOTAL_REPORTE`, `NETO_MAYOR`, `DIFERENCIA` (`TOTAL_REPORTE - NETO_MAYOR`) y `CLASIFICACION`, ordenadas por diferencia absoluta descendente.

#### Scenario: Fila identificable sin consultar otra pantalla
- **WHEN** la contadora exporta el listado
- **THEN** cada fila trae comprobante y cliente suficientes para ubicar el movimiento en el sistema

### Requirement: Validación de parámetros
`PROC_LIST_CRUCE_RECUPERO_IVA` SHALL devolver una única fila con `RESULTADO = 0` y `MENSAJE_ERROR` cuando falte `P_FECHA_DESDE` o `P_FECHA_HASTA`, o cuando `P_FECHA_DESDE` sea posterior a `P_FECHA_HASTA`; en el resto de los casos cada fila lleva `RESULTADO = 1`.

#### Scenario: Rango invertido
- **WHEN** se ejecuta con `P_FECHA_DESDE = '2026-09-30'` y `P_FECHA_HASTA = '2026-09-01'`
- **THEN** devuelve una fila con `RESULTADO = 0` y un mensaje que indica que la fecha desde es posterior a la fecha hasta

### Requirement: Panel del exportador
El exportador `abm/exportador_excel` SHALL ofrecer el panel "Control Recupero de IVA vs Clientes Contado", con parámetros Fecha Desde (`P_FECHA_DESDE`) y Fecha Hasta (`P_FECHA_HASTA`), que genera el Excel desde el webservice `PROC_LIST_CRUCE_RECUPERO_IVA`.

#### Scenario: Exportar el control de un mes
- **WHEN** el usuario elige el panel en `cbPaneles`, presiona `btnConstruir`, carga 01/09/2026 y 30/09/2026 y presiona `btnExportar`
- **THEN** se descarga un Excel con las diferencias de septiembre de 2026
