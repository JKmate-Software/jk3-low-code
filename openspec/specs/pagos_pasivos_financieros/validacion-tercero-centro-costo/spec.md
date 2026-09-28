# validacion-tercero-centro-costo Specification

## Purpose

Asegura que en el pago de pasivos financieros (`abm/pagos_pasivos_financieros`, proceso 111741393) tanto las cuentas del debe como la cuenta del haber lleven tercero y centro de costo exactamente cuando su configuración contable lo pide, y que el renglón haber del movimiento grabe esos datos.

## Requirements

### Requirement: Reglas de tercero y centro de costo según la configuración de la cuenta
El sistema SHALL validar, para una cuenta de fondos (`CUENTAS_FONDOS.COD_CUENTA`) y los datos cargados para ella, las siguientes reglas en este orden, devolviendo `RESULTADO = 0` y el `MENSAJE_ERROR` indicado ante la primera que falle:

1. `CUENTAS.ASIGNA_CENTRO_COSTO = 1` (cuenta contable `CUENTAS_FONDOS.COD_CUENTA_CONTABLE`) y sin centro de costo → "La cuenta requiere centro de costo".
2. `CUENTAS.ASIGNA_CENTRO_COSTO = 0` y con centro de costo → "La cuenta no permite asignar centro de costo".
3. Más de uno de cliente / proveedor / empleado cargado → "Solo puede asignar un tercero".
4. Tercero cargado de un tipo cuyo `CUENTAS_FONDOS.ASIGNA_CUENTA_CLIENTE` / `ASIGNA_CUENTA_PROVEEDOR` / `ASIGNA_CUENTA_EMPLEADO` es 0 → "La cuenta no permite asignar cliente" / "... proveedor" / "... empleado".
5. Alguno de `ASIGNA_CUENTA_CLIENTE` / `ASIGNA_CUENTA_PROVEEDOR` / `ASIGNA_CUENTA_EMPLEADO` = 1 y ningún tercero cargado → "La cuenta requiere tercero".

Un flag nulo SHALL tratarse como 0. Si la cuenta de fondos no tiene cuenta contable asociada, las reglas 1 y 2 SHALL NOT aplicarse. Las reglas SHALL aplicarse igual cuando la cuenta es de fondos (`CUENTAS_FONDOS.ES_FONDOS = 1`). La sucursal SHALL NOT ser obligatoria ni validarse.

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
- **WHEN** la cuenta tiene `ASIGNA_CENTRO_COSTO = 0` y todos los `ASIGNA_CUENTA_*` = 0, y no se informa ni tercero ni centro de costo
- **THEN** las reglas no generan error (sin regresión respecto del comportamiento actual)

#### Scenario: Cuenta de fondos con centro de costo configurado
- **WHEN** la cuenta tiene `ES_FONDOS = 1` y `ASIGNA_CENTRO_COSTO = 1` y no se informa centro de costo
- **THEN** el SP devuelve `MENSAJE_ERROR = 'La cuenta requiere centro de costo'` (sin excepción por ser de fondos)

### Requirement: Validación de las cuentas del debe al agregarlas
Al presionar `btnAgregar`, `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` SHALL aplicar las reglas de tercero y centro de costo sobre `COD_CUENTA` con `COD_CENTRO_COSTO`, `COD_CLIENTE`, `COD_PROVEEDOR` y `COD_EMPLEADO`, sin cambiar su firma, y `BTNAGREGAR_CLICK` SHALL mostrar el `MENSAJE_ERROR` devuelto con `BSAlert` sin agregar el renglón a `GRILLA_CUENTAS_DEBE`.

#### Scenario: Debe rechazado por falta de centro de costo
- **WHEN** en el panel del debe se elige en `selCuentasFondos` una cuenta con `ASIGNA_CENTRO_COSTO = 1`, se carga `IMPORTE`, no se elige `selCentroCosto` y se presiona `btnAgregar`
- **THEN** se muestra "La cuenta requiere centro de costo" y no se inserta fila en `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE`

#### Scenario: Debe válido se sigue grabando igual
- **WHEN** se agrega una cuenta del debe que cumple todas las reglas
- **THEN** se inserta la fila en `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` con los mismos campos que hoy y se refresca `GRILLA_CUENTAS_DEBE`

### Requirement: Carga de tercero y centro de costo del haber en el bloque de pago
El bloque de pago `CONTROL_FORM_111749714` SHALL ofrecer, debajo de `selCuenta`, un select de sucursal del haber, un select de centro de costo del haber y búsquedas de cliente, proveedor y empleado del haber (mismos browsers que el debe: `GET_CLIE_X_NOM_O_DOC`, `browproveedor`, `browempleados`), con los anchos definidos por `RESPONSIVE`.

#### Scenario: Mostrar u ocultar terceros según la cuenta del haber
- **WHEN** se selecciona una cuenta en `selCuenta`
- **THEN** los campos de cliente, proveedor y empleado del haber se muestran solo si la cuenta tiene el `ASIGNA_CUENTA_*` correspondiente = 1, y se limpian la sucursal, el centro de costo y los terceros del haber

#### Scenario: Limpiar la cuenta del haber
- **WHEN** se limpia `selCuenta`
- **THEN** se limpian la sucursal, el centro de costo y los terceros del haber y se vuelven a mostrar los tres campos de tercero

#### Scenario: Filtrar centro de costo por sucursal
- **WHEN** se selecciona una sucursal del haber
- **THEN** el select de centro de costo del haber se filtra por la cuenta de `selCuenta` y la sucursal elegida; al limpiar la sucursal se limpia también el centro de costo del haber

#### Scenario: Limpiar el tipo de comprobante
- **WHEN** se limpia `selTipoComprobante`
- **THEN** además de lo que se limpia hoy, se limpian la sucursal, el centro de costo y los terceros del haber

### Requirement: Validación y grabación del haber al pagar
Al presionar `BTN_PAGAR`, `BTN_PAGAR_CLICK` SHALL enviar a `PROC_UPD_SEMI_PAGOS_PASI_JK3` los parámetros `COD_SUCURSAL_HABER`, `COD_CENTRO_COSTO_HABER`, `COD_CLIENTE_HABER`, `COD_PROVEEDOR_HABER` y `COD_EMPLEADO_HABER` (omitidos cuando están vacíos). El SP SHALL aplicar las reglas de tercero y centro de costo sobre `COD_CUENTA_HABER` antes de generar el movimiento, de modo que un rechazo no consuma `GEN_MOVIMIENTOS_FONDOS` ni grabe nada. Si pasa, el renglón HABER de `DET_MOVIMIENTOS_FONDOS` SHALL llevar `COD_CLIENTE` / `COD_PROVEEDOR` / `COD_EMPLEADO` informados, y si hay centro de costo SHALL insertarse en `IMPUTACIONES_DET_FONDOS` el renglón haber con `DEBE = 0`, `PORCENTAJE = 100`, `MONTO` = total del pago y `COD_SUCURSAL` = la sucursal del centro de costo o, si no tiene, `COD_SUCURSAL_HABER`. Si ninguna de las dos está informada, el SP SHALL rechazar el pago antes de generar el movimiento.

#### Scenario: Pago rechazado por la cuenta del haber
- **WHEN** `selCuenta` tiene una cuenta con `ASIGNA_CENTRO_COSTO = 1`, no se elige centro de costo del haber y se presiona `BTN_PAGAR`
- **THEN** se muestra "La cuenta requiere centro de costo" con `BSAlert` y no se crea ningún `MOVIMIENTOS_FONDOS`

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
- **WHEN** se realiza un pago válido
- **THEN** los renglones del debe en `DET_MOVIMIENTOS_FONDOS` e `IMPUTACIONES_DET_FONDOS` se graban igual que hoy
