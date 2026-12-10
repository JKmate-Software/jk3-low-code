# Spec Delta

## MODIFIED Requirements

### Requirement: Universo de pasivos
La consulta SHALL listar las líneas de `DET_MOVIMIENTOS_FONDOS` con `HABER > 0` de cuentas con
`CUENTAS_FONDOS.GENERA_PAGO_PASIVO = 1`, de movimientos cuyo tipo de comprobante no es "Reversión de fondos",
con fecha de alta (`MOVIMIENTOS_FONDOS.FECHA`) dentro del rango `FECHA_DESDE`/`FECHA_HASTA` (días completos;
un extremo vacío no limita) y que cumplan los filtros `COD_CUENTA` y `NRO_DOCUMENTO_IN` cuando vengan
cargados. SHALL excluir los pasivos con fecha de alta posterior a `FECHA_CORTE` y los pasivos cuyo movimiento
de alta tiene `COD_MOVIMIENTO_REVERTIDO` no nulo. Con `CHK_INCLUIR_CANCELADOS` sin marcar (valor por defecto)
SHALL excluir además los pasivos con saldo al corte menor o igual a 0 (mismo criterio que Pagos Pasivos
Financieros, que oculta los pasivos cancelados o sobrepagados); marcado, SHALL listarlos.

#### Scenario: Alta posterior a la fecha de corte
- **WHEN** un pasivo tiene fecha de alta 10/07/2026, el rango es 01/01/2026–31/12/2026 y `FECHA_CORTE` es
  30/06/2026
- **THEN** el pasivo no aparece en `GRILLA_SALDOS`

#### Scenario: Alta revertida
- **WHEN** el movimiento de alta de un pasivo tiene `COD_MOVIMIENTO_REVERTIDO` no nulo
- **THEN** el pasivo no aparece en `GRILLA_SALDOS`, cualquiera sea `FECHA_CORTE` o `CHK_INCLUIR_CANCELADOS`

#### Scenario: Pasivo cancelado al corte
- **WHEN** los pagos de un pasivo con fecha ≤ `FECHA_CORTE` suman su Monto original o más y
  `CHK_INCLUIR_CANCELADOS` está sin marcar
- **THEN** el pasivo no aparece en `GRILLA_SALDOS`

#### Scenario: Incluir cancelados
- **WHEN** en Plenitud se consulta la cuenta 13768 (PRESTAMOS COMFAMA) con `FECHA_DESDE` y `FECHA_HASTA`
  15/08/2026, `FECHA_CORTE` igual o posterior al último pago y `CHK_INCLUIR_CANCELADOS` marcado
- **THEN** los renglones del movimiento N-0101-00000063 (`COD_MOVIMIENTO_FONDO` 1537256) de esa cuenta
  aparecen con Saldo al corte 0, y con el check sin marcar no aparecen

#### Scenario: Limitación de pagos revertidos
- **WHEN** un pago con fecha ≤ `FECHA_CORTE` se revirtió después (sus filas de `PAGOS_PASIVOS` se borran al
  revertir)
- **THEN** ese pago no se descuenta y el Saldo al corte sale más alto que el real; es una limitación aceptada
  por el cliente que se documenta en la guía de usuario del formulario

### Requirement: Grilla y totales
`GRILLA_SALDOS` SHALL mostrar, por pasivo y en este orden de columnas, Fecha, Nro. documento, Monto original,
Pagado al corte, Saldo al corte, Comprobante, Tercero, Cuenta fondo, Concepto y Leyenda, con las filas
ordenadas por fecha de alta y cuenta. El formulario SHALL mostrar los totales de Monto original, Pagado al
corte y Saldo al corte de las filas listadas, calculados por `PROC_LIST_SALDOS_PASIVOS_CORTE`. Cada búsqueda
nueva SHALL reemplazar las filas y los totales anteriores, y vaciar `GRILLA_PAGOS`, también cuando la
búsqueda falla o no devuelve filas.

#### Scenario: Columnas de la grilla
- **WHEN** el usuario abre el formulario
- **THEN** `GRILLA_SALDOS` muestra las columnas Fecha, Nro. documento, Monto original, Pagado al corte, Saldo
  al corte, Comprobante, Tercero, Cuenta fondo, Concepto y Leyenda, en ese orden, sin columna Empresa

#### Scenario: Totales de la consulta
- **WHEN** la consulta devuelve pasivos
- **THEN** `LBL_TOTAL_ORIGINAL`, `LBL_TOTAL_PAGADO` y `LBL_TOTAL_SALDO` muestran la suma de cada columna de
  importes de `GRILLA_SALDOS`

#### Scenario: Búsqueda sin resultados
- **WHEN** una búsqueda válida no encuentra pasivos
- **THEN** `GRILLA_SALDOS` y `GRILLA_PAGOS` quedan vacías, los totales quedan en 0 y se avisa que no hay
  pasivos para los filtros

## ADDED Requirements

### Requirement: Pagos del pasivo seleccionado
Al seleccionar un pasivo en `GRILLA_SALDOS`, `GRILLA_PAGOS` SHALL mostrar sus pagos (`PAGOS_PASIVOS` de esa
línea) cuyo movimiento de pago tiene fecha ≤ `FECHA_CORTE` de la última búsqueda y no está revertido, con
Fecha, Comprobante, Tipo de comprobante, Concepto e Importe pagado, ordenados por fecha. La suma de Importe
pagado SHALL ser igual al Pagado al corte del pasivo. Al deseleccionarlo, `GRILLA_PAGOS` SHALL quedar vacía.

#### Scenario: Pagos de un pagaré con corte intermedio
- **WHEN** en Plenitud, con `FECHA_DESDE` 01/01/2026, `FECHA_HASTA` y `FECHA_CORTE` 30/06/2026, el usuario
  selecciona el pagaré E-1023-00001613 (`COD_MOVIMIENTO_FONDO` 1336943, cuenta 13702)
- **THEN** `GRILLA_PAGOS` lista sus pagos hasta el 30/06/2026, que suman 100.000.000 (su Pagado al corte), y
  no los posteriores

#### Scenario: Pasivo sin pagos
- **WHEN** el usuario selecciona un pasivo con Pagado al corte 0
- **THEN** `GRILLA_PAGOS` queda vacía y se avisa que el pasivo no tiene pagos al corte

#### Scenario: Error al traer los pagos
- **WHEN** `PROC_LIST_PAGOS_PASIVO_CORTE` falla o devuelve `RESULTADO = 0`
- **THEN** `GRILLA_PAGOS` queda vacía y se muestra el error

### Requirement: Exportación detallada tipo mayor
`BTN_EXPORTAR_MAYOR` SHALL descargar un Excel (`WebapiJKMT.exportar` sobre `PROC_LIST_MAYOR_PASIVOS_CORTE`)
con los filtros de la última búsqueda, incluido `CHK_INCLUIR_CANCELADOS`. Por cada pasivo de esa búsqueda, y
en su orden, SHALL traer: el alta al Haber por `DET_MOVIMIENTOS_FONDOS.HABER` (bruto), el débito neteado del
mismo movimiento al Debe si lo hay, y cada pago con fecha ≤ `FECHA_CORTE` al Debe por su importe, con el saldo
acumulado del pasivo en cada fila.

#### Scenario: Pasivo con pagos
- **WHEN** se exporta con el pagaré E-1023-00001613 en la búsqueda (corte 30/06/2026)
- **THEN** el Excel trae una fila Haber 300.000.000 y filas Debe de sus pagos hasta el corte que suman
  100.000.000, y el saldo acumulado de la última fila es 200.000.000, igual al Saldo al corte de la grilla

#### Scenario: Pasivo con débito neteado
- **WHEN** se exporta la cuenta 13718 (DIVIDENDOS) de Plenitud con el movimiento 1658839 en la búsqueda
- **THEN** para el proveedor 12535 los renglones de ese movimiento traen el Haber bruto (39.638.737 en total)
  y el débito neteado al Debe (7.927.747 en total), y Haber − Debe de cada pasivo coincide con su Saldo al
  corte

#### Scenario: Excel detallado sin búsqueda
- **WHEN** `GRILLA_SALDOS` está vacía y el usuario presiona `BTN_EXPORTAR_MAYOR`
- **THEN** no se descarga ningún archivo y se avisa que primero hay que buscar

#### Scenario: Error al generar el Excel detallado
- **WHEN** la exportación del servidor falla
- **THEN** no se descarga ningún archivo y se muestra el error
