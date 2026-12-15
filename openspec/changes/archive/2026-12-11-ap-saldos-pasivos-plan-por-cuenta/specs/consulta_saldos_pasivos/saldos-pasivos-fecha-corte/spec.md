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

## MODIFIED Requirements

### Requirement: Exportación detallada tipo mayor
`BTN_EXPORTAR_MAYOR` SHALL descargar un Excel (`WebapiJKMT.exportar` sobre `PROC_LIST_MAYOR_PASIVOS_CORTE`)
con los filtros de la última búsqueda, incluido `CHK_INCLUIR_CANCELADOS`. Por cada pasivo de esa búsqueda, y
en su orden, SHALL traer: el alta al Haber por `DET_MOVIMIENTOS_FONDOS.HABER` (bruto), el débito neteado del
mismo movimiento al Debe si lo hay, y cada pago con fecha ≤ `FECHA_CORTE` al Debe por su importe. El Excel
SHALL NOT incluir una columna de saldo: Haber − Debe de las filas de cada pasivo es su Saldo al corte.

#### Scenario: Pasivo con pagos
- **WHEN** se exporta con el pagaré E-1023-00001613 en la búsqueda (corte 30/06/2026)
- **THEN** el Excel trae una fila Haber 300.000.000 y filas Debe de sus pagos hasta el corte que suman
  100.000.000, y Haber − Debe del pasivo es 200.000.000, igual al Saldo al corte de la grilla

#### Scenario: Pasivo con débito neteado
- **WHEN** se exporta la cuenta 13718 (DIVIDENDOS) de Plenitud con el movimiento 1658839 en la búsqueda
- **THEN** para el proveedor 12535 los renglones de ese movimiento traen el Haber bruto (39.638.737 en total)
  y el débito neteado al Debe (7.927.747 en total), y Haber − Debe de cada pasivo coincide con su Saldo al
  corte

#### Scenario: Excel detallado sin saldo
- **WHEN** el usuario presiona `BTN_EXPORTAR_MAYOR` con pasivos en `GRILLA_SALDOS`
- **THEN** el archivo trae las columnas Debe y Haber y no trae la columna `SALDO` (que
  `PROC_LIST_MAYOR_PASIVOS_CORTE` ya no devuelve)

#### Scenario: Excel detallado sin búsqueda
- **WHEN** `GRILLA_SALDOS` está vacía y el usuario presiona `BTN_EXPORTAR_MAYOR`
- **THEN** no se descarga ningún archivo y se avisa que primero hay que buscar

#### Scenario: Error al generar el Excel detallado
- **WHEN** la exportación del servidor falla
- **THEN** no se descarga ningún archivo y se muestra el error
