# validacion-tercero-centro-costo Specification

## Purpose

Asegura que en el pago de pasivos financieros (`abm/pagos_pasivos_financieros`, proceso 111741393) tanto las cuentas del debe como la cuenta del haber lleven tercero y centro de costo exactamente cuando su configuración contable lo pide, y que el renglón haber del movimiento grabe esos datos.

## Requirements

### Requirement: Reglas de tercero y centro de costo según la configuración de la cuenta
El sistema SHALL validar, para una cuenta de fondos (`CUENTAS_FONDOS.COD_CUENTA`) y los datos cargados para ella, las siguientes reglas en este orden. Ante la primera que falle SHALL devolver `RESULTADO = 0` y el `MENSAJE_ERROR` indicado:

0. La cuenta de fondos no tiene cuenta contable asociada (`CUENTAS_FONDOS.COD_CUENTA_CONTABLE` nula o inexistente en `CUENTAS`) → "La cuenta no tiene cuenta contable asociada".
1. `CUENTAS.ASIGNA_CENTRO_COSTO = 1` (cuenta contable `CUENTAS_FONDOS.COD_CUENTA_CONTABLE`) y sin centro de costo → "La cuenta requiere centro de costo".
2. `CUENTAS.ASIGNA_CENTRO_COSTO = 0` y con centro de costo → "La cuenta no permite asignar centro de costo".
3. Más de uno de cliente / proveedor / empleado cargado → "Solo puede asignar un tercero".
4. Tercero cargado de un tipo cuyo `CUENTAS_FONDOS.ASIGNA_CUENTA_CLIENTE` / `ASIGNA_CUENTA_PROVEEDOR` / `ASIGNA_CUENTA_EMPLEADO` es 0 → "La cuenta no permite asignar cliente" / "... proveedor" / "... empleado".
5. Alguno de `ASIGNA_CUENTA_CLIENTE` / `ASIGNA_CUENTA_PROVEEDOR` / `ASIGNA_CUENTA_EMPLEADO` = 1 y ningún tercero cargado → "La cuenta requiere tercero".

Un flag nulo SHALL tratarse como 0. Las reglas SHALL aplicarse también cuando la cuenta es de fondos (`CUENTAS_FONDOS.ES_FONDOS = 1`). La sucursal SHALL NOT ser obligatoria ni validarse.

#### Scenario: Cuenta sin cuenta contable
- **WHEN** la cuenta de fondos tiene `COD_CUENTA_CONTABLE` nula
- **THEN** el SP devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'La cuenta no tiene cuenta contable asociada'`, sin evaluar las reglas 1 a 5

#### Scenario: Cuenta que exige centro de costo, sin centro de costo
- **WHEN** la cuenta tiene `ASIGNA_CENTRO_COSTO = 1` y no se informa centro de costo
- **THEN** el SP devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'La cuenta requiere centro de costo'`

#### Scenario: Cuenta que no admite centro de costo, con centro de costo
- **WHEN** la cuenta tiene `ASIGNA_CENTRO_COSTO = 0` y se informa un centro de costo
- **THEN** el SP devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'La cuenta no permite asignar centro de costo'`

#### Scenario: Dos terceros cargados
- **WHEN** se informan cliente y proveedor (o cualquier combinación de dos o más terceros)
- **THEN** el SP devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'Solo puede asignar un tercero'`

#### Scenario: Tercero de tipo no habilitado
- **WHEN** la cuenta tiene `ASIGNA_CUENTA_PROVEEDOR = 0` y se informa un proveedor
- **THEN** el SP devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'La cuenta no permite asignar proveedor'`

#### Scenario: Cuenta que exige tercero, sin tercero
- **WHEN** la cuenta tiene al menos un `ASIGNA_CUENTA_*` = 1 y no se informa ningún tercero
- **THEN** el SP devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'La cuenta requiere tercero'`

#### Scenario: Cuenta sin exigencias y sin datos
- **WHEN** la cuenta tiene cuenta contable, `ASIGNA_CENTRO_COSTO = 0` y todos los `ASIGNA_CUENTA_*` = 0, y no se informa ni tercero ni centro de costo
- **THEN** las reglas no generan error (sin regresión respecto del comportamiento actual)

#### Scenario: Cuenta de fondos con centro de costo configurado
- **WHEN** la cuenta tiene `ES_FONDOS = 1` y `ASIGNA_CENTRO_COSTO = 1` y no se informa centro de costo
- **THEN** el SP devuelve `MENSAJE_ERROR = 'La cuenta requiere centro de costo'` (sin excepción por ser de fondos)

### Requirement: Validación de las cuentas del debe al agregarlas
Al presionar `btnAgregar`, `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` SHALL aplicar las reglas 0 a 5 de tercero y centro de costo sobre `COD_CUENTA` con `COD_CENTRO_COSTO`, `COD_CLIENTE`, `COD_PROVEEDOR` y `COD_EMPLEADO`, sin cambiar su firma. Si alguna regla falla, `BTNAGREGAR_CLICK` SHALL mostrar con `BSAlert` el `MENSAJE_ERROR` devuelto y no agregar el renglón a `GRILLA_CUENTAS_DEBE`.

#### Scenario: Debe rechazado por falta de centro de costo
- **WHEN** en el panel del debe se elige en `selCuentasFondos` una cuenta con `ASIGNA_CENTRO_COSTO = 1`, se carga `IMPORTE`, no se elige `selCentroCosto` y se presiona `btnAgregar`
- **THEN** se muestra "La cuenta requiere centro de costo" y no se inserta fila en `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE`

#### Scenario: Debe rechazado por cuenta sin cuenta contable
- **WHEN** se invoca `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` (por `btnAgregar` o por cualquier otra vía) con una `COD_CUENTA` sin cuenta contable
- **THEN** devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'La cuenta no tiene cuenta contable asociada'`, y no inserta fila en `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE`

#### Scenario: Debe válido se sigue grabando igual
- **WHEN** se agrega una cuenta del debe que cumple todas las reglas
- **THEN** se inserta la fila en `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` con los mismos campos que hoy y se refresca `GRILLA_CUENTAS_DEBE`

### Requirement: Carga de tercero y centro de costo del haber en el bloque de pago
El bloque de pago `CONTROL_FORM_111749714` SHALL ofrecer, debajo de `selCuenta`, un select de sucursal del haber (`selSucursalHaber`), un select de centro de costo del haber (`selCentroCostoHaber`) y búsquedas de cliente, proveedor y empleado del haber (`CLIENTE_HABER_ENT`, `COD_PROVEEDOR_HABER_ENT`, `COD_EMPLEADO_HABER_ENT`). Esas búsquedas SHALL usar los mismos browsers que el debe (`GET_CLIE_X_NOM_O_DOC`, `browproveedor`, `browempleados`), y los anchos SHALL definirse por `RESPONSIVE`.

Al seleccionar una cuenta en `selCuenta`, el formulario SHALL consultar `PROC_GET_CUENTA_FONDO_X_CODIGO` con esa cuenta, sin depender de la caja ni del usuario.

#### Scenario: Cuenta del haber sin cuenta contable
- **WHEN** se elige en `selCuenta` una cuenta cuya cuenta contable es nula o no existe
- **THEN** se muestra "La cuenta no tiene cuenta contable asociada" con `BSAlert`, `selCuenta` queda vacío y se limpian la sucursal, el centro de costo y los terceros del haber

#### Scenario: Mostrar u ocultar terceros según la cuenta del haber
- **WHEN** se selecciona en `selCuenta` una cuenta con cuenta contable
- **THEN** se limpian la sucursal, el centro de costo y los terceros del haber
- **AND** cada uno de `CLIENTE_HABER_ENT`, `COD_PROVEEDOR_HABER_ENT` y `COD_EMPLEADO_HABER_ENT` se muestra solo si el `ASIGNA_CUENTA_*` correspondiente es 1 (un nulo cuenta como 0)
- **AND** `selSucursalHaber` y `selCentroCostoHaber` se muestran solo si `ASIGNA_CENTRO_COSTO` es 1; si no, quedan ocultos y vacíos

#### Scenario: Cuenta de fondos del haber sin caja abierta
- **WHEN** se elige en `selCuenta` una cuenta con `ES_FONDOS = 1` para la cual el usuario no tiene caja abierta
- **THEN** los terceros y el centro de costo del haber se muestran u ocultan según la configuración de la cuenta (el rechazo por caja sigue ocurriendo recién al pagar)

#### Scenario: Limpiar la cuenta del haber
- **WHEN** se limpia `selCuenta`
- **THEN** se limpian la sucursal, el centro de costo y los terceros del haber y se vuelven a mostrar los tres campos de tercero, la sucursal y el centro de costo del haber

#### Scenario: Filtrar centro de costo por sucursal
- **WHEN** se selecciona una sucursal del haber
- **THEN** el select de centro de costo del haber se filtra por la cuenta de `selCuenta` y la sucursal elegida; al limpiar la sucursal se limpia también el centro de costo del haber

#### Scenario: Limpiar el tipo de comprobante
- **WHEN** se limpia `selTipoComprobante`
- **THEN** además de lo que se limpia hoy, se limpian la sucursal, el centro de costo y los terceros del haber

### Requirement: Validación y grabación del haber al pagar
Al presionar `BTN_PAGAR`, `BTN_PAGAR_CLICK` SHALL enviar a `PROC_UPD_SEMI_PAGOS_PASI_JK3` los parámetros `COD_SUCURSAL_HABER`, `COD_CENTRO_COSTO_HABER`, `COD_CLIENTE_HABER`, `COD_PROVEEDOR_HABER` y `COD_EMPLEADO_HABER`, omitiendo los que estén vacíos.

Antes de generar el movimiento, el SP SHALL aplicar las reglas 0 a 5 de tercero y centro de costo sobre todas las cuentas del movimiento:
- primero sobre `COD_CUENTA_HABER`, con los datos del haber;
- después sobre cada renglón de `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` del `FILTRO`, con su `COD_CUENTA`, `COD_CENTRO_COSTO`, `COD_CLIENTE`, `COD_PROVEEDOR` y `COD_EMPLEADO`.

Ante un rechazo de un renglón del debe, el `MENSAJE_ERROR` SHALL identificar la cuenta (descripción de `CUENTAS_FONDOS`) seguida del mensaje de la regla. Cualquier rechazo SHALL ocurrir antes de consumir `GEN_MOVIMIENTOS_FONDOS` y sin grabar nada.

Si todas las reglas pasan:
- El renglón HABER de `DET_MOVIMIENTOS_FONDOS` SHALL llevar el `COD_CLIENTE` / `COD_PROVEEDOR` / `COD_EMPLEADO` informado.
- Si hay centro de costo del haber, SHALL insertarse en `IMPUTACIONES_DET_FONDOS` el renglón haber con `DEBE = 0`, `PORCENTAJE = 100`, `MONTO` igual al total del pago y `COD_SUCURSAL` igual a la sucursal del centro de costo o, si no tiene, a `COD_SUCURSAL_HABER`.
- Si no hay ni sucursal del centro de costo ni `COD_SUCURSAL_HABER`, el SP SHALL rechazar el pago antes de generar el movimiento.

#### Scenario: Pago rechazado por la cuenta del haber
- **WHEN** `selCuenta` tiene una cuenta con `ASIGNA_CENTRO_COSTO = 1`, no se elige centro de costo del haber y se presiona `BTN_PAGAR`
- **THEN** se muestra "La cuenta requiere centro de costo" con `BSAlert` y no se crea ningún `MOVIMIENTOS_FONDOS`

#### Scenario: Pago rechazado por cuenta del haber sin cuenta contable
- **WHEN** se invoca `PROC_UPD_SEMI_PAGOS_PASI_JK3` con un `COD_CUENTA_HABER` sin cuenta contable
- **THEN** devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'La cuenta no tiene cuenta contable asociada'` sin generar movimiento

#### Scenario: Pago rechazado por un renglón del debe ya cargado
- **WHEN** el `FILTRO` tiene en `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` un renglón cuya cuenta exige centro de costo y no lo tiene (cargado antes de la validación, o su cuenta cambió de configuración después de agregarlo), y se presiona `BTN_PAGAR`
- **THEN** el SP devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra esa cuenta y dice "La cuenta requiere centro de costo"; no se consume `GEN_MOVIMIENTOS_FONDOS` ni se crea `MOVIMIENTOS_FONDOS`

#### Scenario: Pago rechazado por un renglón del debe con más de un tercero o sin cuenta contable
- **WHEN** un renglón del debe del `FILTRO` tiene dos terceros cargados, o su cuenta no tiene cuenta contable
- **THEN** el pago se rechaza con el mensaje de la regla correspondiente identificando la cuenta, sin generar movimiento

#### Scenario: Centro de costo del haber sin sucursal
- **WHEN** se elige un centro de costo del haber cuya `CENTROS_COSTOS.COD_SUCURSAL` es nula y no se elige sucursal del haber
- **THEN** el SP devuelve `RESULTADO = 0` y `MENSAJE_ERROR = 'El centro de costo no tiene sucursal, seleccione una sucursal'` sin generar movimiento (la imputación exige sucursal)

#### Scenario: Pago con tercero y centro de costo en el haber
- **WHEN** se paga con una cuenta del haber que exige proveedor y centro de costo, informando ambos
- **THEN** el renglón HABER de `DET_MOVIMIENTOS_FONDOS` tiene `COD_PROVEEDOR` informado y existe su fila en `IMPUTACIONES_DET_FONDOS` con `DEBE = 0`, `PORCENTAJE = 100` y `MONTO` igual al total

#### Scenario: Pago sin exigencias en el haber
- **WHEN** se paga con una cuenta del haber sin centro de costo ni tercero configurados y sin cargar esos datos
- **THEN** el movimiento se graba igual que hoy, sin tercero en el renglón haber y sin `IMPUTACIONES_DET_FONDOS` del haber

#### Scenario: Renglones del debe sin cambios
- **WHEN** se realiza un pago en el que todos los renglones del debe cumplen las reglas
- **THEN** los renglones del debe en `DET_MOVIMIENTOS_FONDOS` e `IMPUTACIONES_DET_FONDOS` se graban igual que hoy

### Requirement: Mostrar u ocultar terceros y centro de costo del debe según la cuenta
Al seleccionar una cuenta en `selCuentasFondos`, el formulario SHALL consultar `PROC_GET_CUENTA_FONDO_X_CODIGO` con esa cuenta, sin depender de la caja ni del usuario. Con el resultado SHALL hacer lo siguiente:
- Si no devuelve filas (cuenta sin cuenta contable), mostrar con `BSAlert` "La cuenta no tiene cuenta contable asociada" y limpiar `selCuentasFondos`.
- Si devuelve una fila, mostrar `CLIENTE_ENT`, `COD_PROVEEDOR_ENT` y `COD_EMPLEADO_ENT` solo cuando su `ASIGNA_CUENTA_CLIENTE` / `ASIGNA_CUENTA_PROVEEDOR` / `ASIGNA_CUENTA_EMPLEADO` sea 1 (un nulo cuenta como 0).
- Mostrar `selSucursal` y `selCentroCosto` solo cuando `ASIGNA_CENTRO_COSTO` sea 1; en caso contrario, ocultarlos y limpiarlos.

Al limpiar `selCuentasFondos` SHALL limpiarse sucursal, centro de costo e `IMPORTE` y volver a mostrarse los tres terceros, la sucursal y el centro de costo.

#### Scenario: Cuenta del debe sin cuenta contable
- **WHEN** se elige en `selCuentasFondos` una cuenta cuya `CUENTAS_FONDOS.COD_CUENTA_CONTABLE` es nula o no existe en `CUENTAS`
- **THEN** se muestra "La cuenta no tiene cuenta contable asociada" con `BSAlert` y `selCuentasFondos` queda vacío

#### Scenario: Cuenta del debe que solo admite proveedor y sin centro de costo
- **WHEN** se elige una cuenta con `ASIGNA_CUENTA_PROVEEDOR = 1`, `ASIGNA_CUENTA_CLIENTE` nulo, `ASIGNA_CUENTA_EMPLEADO = 0` y `ASIGNA_CENTRO_COSTO = 0`
- **THEN** solo queda visible `COD_PROVEEDOR_ENT`, y `selSucursal` y `selCentroCosto` quedan ocultos y vacíos

#### Scenario: Cuenta de fondos sin caja abierta
- **WHEN** se elige una cuenta con `ES_FONDOS = 1` para la cual el usuario no tiene caja abierta
- **THEN** los terceros, la sucursal y el centro de costo se muestran u ocultan según la configuración de la cuenta, igual que en cualquier otra cuenta
