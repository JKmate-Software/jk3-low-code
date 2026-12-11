# Spec Delta

## ADDED Requirements

### Requirement: Tiempo de respuesta de la consulta
`PRV_GET_SALDOS_PASIVOS_CORTE` SHALL resolver su recorrido partiendo de las cuentas con
`CUENTAS_FONDOS.GENERA_PAGO_PASIVO = 1` y no del rango de fechas de `MOVIMIENTOS_FONDOS`, de modo que el tiempo
de `PROC_LIST_SALDOS_PASIVOS_CORTE` dependa de la cantidad de renglones de las cuentas de pasivo y no del volumen
total de movimientos de fondos del período. Para los mismos filtros, `PROC_LIST_SALDOS_PASIVOS_CORTE` y
`PROC_LIST_MAYOR_PASIVOS_CORTE` SHALL devolver exactamente las mismas filas, importes, totales y orden que antes
del cambio.

#### Scenario: Período amplio en Plenitud
- **WHEN** en plenitud-prod se ejecuta `PROC_LIST_SALDOS_PASIVOS_CORTE` con `P_FECHA_DESDE` 01/01/2026,
  `P_FECHA_HASTA` y `P_FECHA_CORTE` 31/10/2026, sin `P_NRO_DOCUMENTO` ni `P_COD_CUENTA` y
  `P_INCLUIR_CANCELADOS` 0
- **THEN** responde en menos de 15 s (antes 24,4 s) y devuelve las mismas filas y los mismos
  `TOTAL_MONTO_ORIGINAL`, `TOTAL_PAGADO_CORTE` y `TOTAL_SALDO_CORTE` que la versión anterior

#### Scenario: Mismos resultados con filtros
- **WHEN** en DESARROLLO se ejecuta `PROC_LIST_SALDOS_PASIVOS_CORTE` antes y después del cambio con los mismos
  parámetros: sin cuenta, con un `P_COD_CUENTA` puntual, con `P_NRO_DOCUMENTO` y con `P_INCLUIR_CANCELADOS` 1
- **THEN** en cada caso la cantidad de filas, la suma de `MONTO_ORIGINAL`, `PAGADO_CORTE` y `SALDO_CORTE`, y el
  orden de las filas coinciden

#### Scenario: Excel detallado con el mismo contenido
- **WHEN** se ejecuta `PROC_LIST_MAYOR_PASIVOS_CORTE` antes y después del cambio con los mismos parámetros
- **THEN** la cantidad de filas y la suma de `DEBE` y `HABER` coinciden
