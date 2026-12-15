# saldos-pasivos-fecha-corte Specification

## Purpose

Permite a Tesorería consultar el saldo de cada pasivo financiero a una fecha de corte elegida, con totales y
exportación a Excel, para conciliar al cierre sin afectar el circuito de pago de Pagos Pasivos Financieros.

## Requirements

### Requirement: Filtros de la consulta
El formulario `abm/consulta_saldos_pasivos` SHALL ofrecer los filtros `FECHA_DESDE` y `FECHA_HASTA` (fecha
de alta del pasivo), `NRO_DOCUMENTO_IN` (documento del tercero), `COD_CUENTA` (cuenta fondo de pasivos, lista
de `PROC_GET_CUENTAS_FONDOS_PASIVOS`) y `FECHA_CORTE` ("Saldo al"). `FECHA_CORTE` SHALL venir precargada con la
fecha del día al abrir el formulario. `PROC_LIST_SALDOS_PASIVOS_CORTE` SHALL rechazar la consulta, sin devolver
pasivos, con `RESULTADO = 0` y un `MENSAJE_ERROR` que el formulario muestra al usuario, cuando falte
`FECHA_CORTE`, cuando falten los otros cuatro criterios a la vez, o cuando `FECHA_DESDE` sea posterior a
`FECHA_HASTA`.

#### Scenario: Fecha de corte precargada
- **WHEN** el usuario abre el formulario
- **THEN** `FECHA_CORTE` muestra la fecha del día y la grilla `GRILLA_SALDOS` está vacía

#### Scenario: Sin fecha de corte
- **WHEN** el usuario borra `FECHA_CORTE`, completa `FECHA_DESDE` y presiona `BTN_BUSCAR`
- **THEN** no se listan pasivos y se muestra el mensaje de que falta la fecha de corte

#### Scenario: Sin ningún otro criterio
- **WHEN** el usuario deja vacíos `FECHA_DESDE`, `FECHA_HASTA`, `NRO_DOCUMENTO_IN` y `COD_CUENTA`, con
  `FECHA_CORTE` cargada, y presiona `BTN_BUSCAR`
- **THEN** no se listan pasivos y se muestra el mensaje de que falta algún criterio de selección

#### Scenario: Rango de fechas invertido
- **WHEN** `FECHA_DESDE` es posterior a `FECHA_HASTA` y el usuario presiona `BTN_BUSCAR`
- **THEN** no se listan pasivos y se muestra el mensaje de rango de fechas inválido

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

### Requirement: Cálculo del saldo al corte
Para cada pasivo listado, Monto original SHALL ser `DET_MOVIMIENTOS_FONDOS.HABER` menos los `DEBE` del mismo
movimiento, misma cuenta y mismo tercero, aplicados sobre los renglones al haber de ese tercero en orden de
`ITEM` sin superar el haber de cada uno (mismo neteo que Pagos Pasivos Financieros). Pagado al corte SHALL ser
la suma de `PAGOS_PASIVOS.MONTO_PAGADO` de los pagos de esa línea (misma `COD_MOVIMIENTO_FONDO`, `COD_CUENTA`,
`ITEM` y `COD_USUARIO`) cuyo movimiento de pago (`COD_MOVIMIENTO_FONDO_PAGO`) tiene fecha ≤ `FECHA_CORTE` (día
completo) y `COD_MOVIMIENTO_REVERTIDO` nulo. Saldo al corte SHALL ser Monto original − Pagado al corte.

#### Scenario: Pagaré con pagos antes y después del corte
- **WHEN** en Plenitud se consulta con `FECHA_DESDE` 01/01/2026, `FECHA_HASTA` 30/06/2026 y `FECHA_CORTE`
  30/06/2026
- **THEN** el pagaré E-1023-00001613 (`COD_MOVIMIENTO_FONDO` 1336943, cuenta 13702 PAGARES) muestra Monto
  original 300.000.000, Pagado al corte 100.000.000 y Saldo al corte 200.000.000

#### Scenario: Mismo pagaré con corte posterior
- **WHEN** se consulta con el mismo rango y `FECHA_CORTE` 01/09/2026
- **THEN** el pagaré E-1023-00001613 muestra Pagado al corte 150.000.000 y Saldo al corte 150.000.000

#### Scenario: Corte en la fecha del día
- **WHEN** `FECHA_CORTE` es la fecha del día y los demás filtros son los mismos que en Pagos Pasivos
  Financieros (111741393)
- **THEN** el Saldo al corte de cada pasivo coincide con su columna Monto (`MONTO_PASIVO`) en Pagos Pasivos
  Financieros

#### Scenario: Dividendo con retención en el mismo movimiento
- **WHEN** en Plenitud se consulta la cuenta 13718 (DIVIDENDOS) con `FECHA_CORTE` igual o posterior al
  31/03/2026 y el movimiento 1658839 tiene para el proveedor 12535 renglones con `HABER` 39.638.737 y `DEBE`
  7.927.747
- **THEN** la suma de Monto original de ese proveedor en ese movimiento es 31.710.990

#### Scenario: Renglón cancelado en su propio movimiento
- **WHEN** el movimiento 1091964 tiene un renglón de la cuenta 13718 con `DEBE` = `HABER` = 139.677
- **THEN** el renglón no aparece en `GRILLA_SALDOS` (Monto original 0, saldo no mayor que 0)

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

### Requirement: Exportación a Excel
`BTN_EXPORTAR` SHALL descargar un archivo Excel generado por la exportación estándar de la plataforma
(`WebapiJKMT.exportar`) con los mismos filtros de la última búsqueda, de modo que tenga las mismas filas que
`GRILLA_SALDOS`. Las columnas y su formato son los que arma esa exportación.

#### Scenario: Exportar la consulta
- **WHEN** la grilla tiene filas y el usuario presiona `BTN_EXPORTAR`
- **THEN** se descarga `Saldos pasivos al <fecha de corte>` con una fila por pasivo de la grilla

#### Scenario: Error al generar el Excel
- **WHEN** la exportación del servidor falla
- **THEN** no se descarga ningún archivo y se muestra el error

#### Scenario: Exportar sin datos
- **WHEN** la grilla está vacía y el usuario presiona `BTN_EXPORTAR`
- **THEN** no se descarga ningún archivo y se avisa que primero hay que buscar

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

### Requirement: Botones ocupados mientras procesan
Mientras `BTN_BUSCAR` espera la respuesta de `PROC_LIST_SALDOS_PASIVOS_CORTE`, o `BTN_EXPORTAR` la de
`WebapiJKMT.exportar`, ese botón SHALL quedar deshabilitado y mostrar un spinner delante de su texto
(`botonCargando` en `SCRIPTS`). Al terminar la llamada, con éxito o con error, SHALL volver a su texto y quedar
habilitado.

#### Scenario: Búsqueda en curso
- **WHEN** el usuario presiona `BTN_BUSCAR` y la consulta todavía no respondió
- **THEN** `BTN_BUSCAR` está deshabilitado con el spinner, y al llegar la respuesta vuelve a "Buscar" habilitado

#### Scenario: Exportación que falla
- **WHEN** el usuario presiona `BTN_EXPORTAR` y la exportación falla (incluido un runtime sin
  `WebapiJKMT.exportar`)
- **THEN** se muestra el error y `BTN_EXPORTAR` vuelve a "Excel" habilitado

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

### Requirement: Pagos Pasivos Financieros no cambia
La consulta SHALL ser de solo lectura y SHALL NOT modificar el formulario `abm/pagos_pasivos_financieros`
(111741393), sus SPs (`PROC_LLENAR_SEMI_PAGOS_PAS_JK3`, `PROC_GET_SEMI_PAGOS_PASI_JK3`,
`PROC_UPD_SEMI_PAGOS_PASI_JK3`) ni ningún dato.

#### Scenario: Pago después de consultar saldos
- **WHEN** el usuario consulta saldos a fecha de corte y después carga y paga pasivos en Pagos Pasivos
  Financieros
- **THEN** Pagos Pasivos Financieros muestra el saldo pendiente actual y paga igual que antes del change
