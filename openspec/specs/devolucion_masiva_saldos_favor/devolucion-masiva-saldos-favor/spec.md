# devolucion-masiva-saldos-favor Specification

## Purpose

Permite al usuario de fondos generar en lote, cuando lo decida, las devoluciones de saldos a favor
de clientes (una por saldo o una por cliente), con previsualización y grabación atómica, igual a
como las graba el formulario individual de devolución.

## Requirements

### Requirement: Carga de saldos pendientes por filtros
El formulario `abm/devolucion_masiva_saldos_favor` SHALL cargar en su lote de trabajo
(`SEMI_DEV_SALDOS_FAVOR`, vía `PROC_INS_SEMI_DEV_SALDOS_FAV`) los saldos de `SALDOS_A_FAVOR` con
`SALDO > 0` y `COD_MOVIMIENTO_FONDO_DEV IS NULL`, filtrados por rango de fecha del saldo
(obligatorio), cliente, estado del cliente (ACTIVO / INACTIVO / sin solicitudes) y texto del
concepto del pago original. Un saldo ya cargado en el lote no se duplica.

#### Scenario: Buscar por rango de fechas
- **WHEN** el usuario indica fecha desde y hasta y presiona Buscar
- **THEN** la grilla `GRILLA_SALDOS` muestra los saldos pendientes de ese rango, todos seleccionados, con fecha, comprobante, cliente, estado del cliente, concepto, monto y saldo

#### Scenario: Saldo ya devuelto o en cero
- **WHEN** un saldo del rango tiene `SALDO = 0` o `COD_MOVIMIENTO_FONDO_DEV` con valor
- **THEN** no aparece en la grilla

#### Scenario: Buscar dos veces sobre el mismo lote
- **WHEN** el usuario busca con filtros que vuelven a incluir saldos ya cargados
- **THEN** esos saldos aparecen una sola vez en la grilla

#### Scenario: Falta el rango de fechas
- **WHEN** el usuario presiona Buscar sin fecha desde o hasta
- **THEN** `PROC_INS_SEMI_DEV_SALDOS_FAV` devuelve `RESULTADO = 0` y el formulario muestra el `MENSAJE_ERROR` con `BSAlert`

### Requirement: Importación de saldos desde Excel
El formulario SHALL importar un archivo Excel con columnas de movimiento de fondos origen y código
de cliente (formato de `DEVOLUCIONES.xlsx`, tarea 7130) y cargar al lote, en una sola llamada a
`PROC_INS_SEMI_DEV_SALDOS_XLS`, los saldos pendientes de cada par. Las filas que no corresponden a
un saldo pendiente se informan con su motivo y no se cargan.

#### Scenario: Excel con pares válidos
- **WHEN** el usuario importa un Excel cuyos pares corresponden a saldos pendientes
- **THEN** esos saldos se agregan a `GRILLA_SALDOS` seleccionados

#### Scenario: Excel con filas que no aplican
- **WHEN** una fila del Excel no tiene saldo a favor para ese movimiento y cliente, o el saldo ya fue devuelto o está en cero
- **THEN** el formulario lista esas filas con el motivo ("no existe saldo a favor para ese movimiento y cliente" / "sin saldo pendiente") y no las agrega a la grilla

### Requirement: Selección y totales
El formulario SHALL permitir seleccionar y deseleccionar saldos del lote, de a uno o todos
(`PROC_SEL_SEMI_DEV_SALDOS_FAV`), y mostrar la cantidad y el importe total de los seleccionados.
Limpiar SHALL descartar el lote (`PROC_DEL_SEMI_DEV_SALDOS_FAV`).

#### Scenario: Deseleccionar un saldo
- **WHEN** el usuario deselecciona un saldo de `GRILLA_SALDOS`
- **THEN** la cantidad y el total seleccionados se recalculan sin ese saldo y el saldo no se devuelve al generar

#### Scenario: Limpiar
- **WHEN** el usuario presiona Limpiar
- **THEN** las filas del lote en `SEMI_DEV_SALDOS_FAVOR` se borran y la grilla queda vacía

### Requirement: Parámetros de la devolución
El formulario SHALL pedir modalidad (una por saldo / una por cliente), fecha de devolución, tipo de
comprobante (tipo "Devolución saldo a favor" habilitado para el usuario y módulo), talonario de
ese tipo, cuenta haber (por defecto la cuenta de código 28109501, `COD_CUENTA` 13797 en Plenitud,
si existe) y concepto opcional. Sin tipo, talonario, cuenta o fecha no se previsualiza ni genera.

#### Scenario: Falta un parámetro
- **WHEN** el usuario presiona Previsualizar o Generar sin fecha, tipo de comprobante, talonario o cuenta haber
- **THEN** el SP correspondiente devuelve `RESULTADO = 0` con el dato faltante en `MENSAJE_ERROR` y no se graba nada

#### Scenario: Cuenta haber no habilitada para el tipo
- **WHEN** el usuario previsualiza o genera con una cuenta haber que no está habilitada al haber para el tipo de comprobante elegido (`CUENTAS_TIPOS_COMPROBANTES`)
- **THEN** el SP devuelve `RESULTADO = 0` con "La cuenta haber no esta habilitada al haber para el tipo de comprobante" y no se graba nada

#### Scenario: Cuenta que exige centro de costo o tercero
- **WHEN** se genera y alguna cuenta de una devolución exige centro de costo o tercero según `PROC_VAL_CC_3RO_MOV_FONDO` (con `PRJ_PLENITUD`)
- **THEN** la generación falla con `EX_DEV_SALDOS_FAVOR` y el mensaje de esa validación ("Las siguientes cuentas no tienen CC: …"), y no se graba ninguna devolución

#### Scenario: Sin saldos seleccionados
- **WHEN** el lote no tiene ningún saldo seleccionado
- **THEN** Previsualizar y Generar devuelven `RESULTADO = 0` con "No hay saldos seleccionados"

### Requirement: Agrupamiento y fecha de cada devolución
Cada devolución SHALL tener la fecha de devolución elegida, salvo los saldos con fecha posterior,
que se devuelven con su propia fecha. En modalidad por saldo, cada saldo genera una devolución; en
modalidad por cliente, una devolución por cliente y fecha de devolución, con todos sus saldos.

#### Scenario: Saldo posterior a la fecha de devolución
- **WHEN** la fecha de devolución es 27/11/2026 y un saldo seleccionado tiene fecha 01/12/2026
- **THEN** su devolución se genera con fecha 01/12/2026

#### Scenario: Modalidad por cliente con fechas distintas
- **WHEN** la modalidad es por cliente y un cliente tiene un saldo del 20/11/2026 y otro del 01/12/2026, con fecha de devolución 27/11/2026
- **THEN** se generan dos devoluciones para ese cliente: una del 27/11/2026 y otra del 01/12/2026

#### Scenario: Modalidad por saldo
- **WHEN** la modalidad es por saldo y un cliente tiene tres saldos seleccionados
- **THEN** se generan tres devoluciones para ese cliente

### Requirement: Asiento de cada devolución
Cada devolución SHALL generar un movimiento de fondos y un comprobante del tipo y talonario
elegidos, con: al debe, por cada saldo, la cuenta del haber de su pago original por el saldo; al
haber, la cuenta elegida por el total. Debe y haber SHALL ser iguales. El concepto es el ingresado
o, si se deja vacío, "Devolucion " + concepto del pago original (por saldo) o "Devolucion saldos a
favor" (por cliente).

#### Scenario: Pago con una cuenta al haber
- **WHEN** se devuelve un saldo de 3.630 cuyo pago original tiene una sola cuenta al haber (13563)
- **THEN** el movimiento tiene una línea al debe en 13563 por 3.630 y una línea al haber en la cuenta elegida por 3.630

#### Scenario: Pago con varias cuentas al haber
- **WHEN** se devuelve un saldo de 100 cuyo pago original tiene al haber 13563 por 200 y 13564 por 100 (total 300)
- **THEN** el debe tiene 13563 por 66,67 y 13564 por 33,33 (la diferencia de redondeo va a la última línea) y el haber, la cuenta elegida por 100

#### Scenario: Concepto vacío en modalidad por saldo
- **WHEN** el concepto queda vacío y el pago original tiene concepto "PAGO IND.1000895324"
- **THEN** el movimiento y el comprobante tienen concepto "Devolucion PAGO IND.1000895324" (cortado a 50 caracteres)

### Requirement: Grabación igual a la del formulario individual
Cada devolución SHALL grabarse mediante `PROC_GRABAR_MOV_FONDOS_JK3`, con usuario de caja, usuario
y módulo del operador, y SHALL marcar cada saldo devuelto con `SALDO = 0` y
`COD_MOVIMIENTO_FONDO_DEV` igual al movimiento de su devolución. El asiento contable no se genera
(queda para la importación contable habitual).

#### Scenario: Saldo devuelto
- **WHEN** se genera la devolución de un saldo
- **THEN** `SALDOS_A_FAVOR.SALDO = 0` y `COD_MOVIMIENTO_FONDO_DEV` apunta al `COD_MOVIMIENTO_FONDO` de la devolución, y el movimiento tiene `COD_USUARIO` y `MODULO` del operador

### Requirement: Numeración del talonario
Las devoluciones de un lote SHALL numerarse en forma correlativa en el talonario elegido, tanto si
el talonario tiene numeración automática (generador) como si no, sin números repetidos y dejando
`NUMEROS_EMITIR` del talonario en el último número + 1.

#### Scenario: Talonario con numeración automática
- **WHEN** se generan 3 devoluciones en un talonario con `NUMERACION_AUTOMATICA = 1` cuyo último comprobante es D-0001-00003039
- **THEN** las devoluciones son D-0001-00003040, D-0001-00003041 y D-0001-00003042, y `NUMEROS_EMITIR` queda en 3043

### Requirement: Previsualización sin grabar
Previsualizar (`PROC_GET_SEMI_DEV_SAL_PREVIEW`) SHALL mostrar, sin grabar nada, las devoluciones
que se generarían: cliente, fecha, cantidad de saldos e importe, más el total por fecha, con la
misma modalidad, fechas y prorrateo que la generación.

#### Scenario: Previsualizar y luego generar
- **WHEN** el usuario previsualiza y después genera sin cambiar el lote ni los parámetros
- **THEN** la cantidad de devoluciones, sus fechas e importes generados coinciden con los previsualizados

#### Scenario: Previsualizar no graba
- **WHEN** el usuario previsualiza
- **THEN** no se crea ningún movimiento ni comprobante y ningún saldo cambia

### Requirement: Generación atómica y sin duplicados
Generar (`PROC_UPD_SEMI_DEV_SALDOS_FAV`) SHALL grabar todas las devoluciones del lote o ninguna.
Antes de grabar SHALL verificar que todos los saldos seleccionados sigan pendientes con el mismo
saldo; si alguno cambió, no graba nada e informa cuáles.

#### Scenario: Un saldo fue devuelto por otro usuario
- **WHEN** entre la carga del lote y Generar otro usuario devuelve uno de los saldos seleccionados
- **THEN** `PROC_UPD_SEMI_DEV_SALDOS_FAV` devuelve `RESULTADO = 0` indicando el saldo, y no se graba ninguna devolución

#### Scenario: Falla la grabación de una devolución
- **WHEN** `PROC_GRABAR_MOV_FONDOS_JK3` falla en la devolución N del lote
- **THEN** el SP lanza `EX_DEV_SALDOS_FAVOR` con el detalle, no queda grabada ninguna devolución del lote y el formulario muestra el error

#### Scenario: Repetir el proceso
- **WHEN** después de generar, el usuario vuelve a buscar el mismo rango
- **THEN** los saldos devueltos ya no aparecen y no se pueden devolver de nuevo

### Requirement: Resultado de la generación
Después de generar, el formulario SHALL mostrar las devoluciones generadas (cliente, fecha,
comprobante, movimiento, importe) y permitir imprimir una de ellas con `PROC_GET_FORMATO_COMPROBANTE`.
El lote generado SHALL descartarse.

#### Scenario: Generación exitosa
- **WHEN** `PROC_UPD_SEMI_DEV_SALDOS_FAV` devuelve `RESULTADO = 1`
- **THEN** la grilla `GRILLA_RESULTADO` lista cada devolución con su `NRO_COMPROBANTE` y `COD_MOVIMIENTO_FONDO`, `GRILLA_SALDOS` queda vacía y el formulario muestra "Se generaron N devoluciones por un total de X"
