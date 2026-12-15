# inconsistencias-cuenta-corriente-proveedor Specification
## Purpose

Detectar y corregir, desde un formulario, los saldos a favor y las cuotas de proveedores que quedaron
inconsistentes con sus pagos y reversiones, dejando registro del estado previo de cada corrección.
Formulario de uso interno de soporte/IT.

## Requirements
### Requirement: Listado de inconsistencias por tipo
El formulario `correccion_saldos_proveedores` SHALL listar, con `PROC_LIST_INCONS_SALDOS_PROV`, las
inconsistencias de cuenta corriente de proveedores de tres tipos: (1) saldo a favor de un movimiento
revertido o anulado, (2) cuota pagada con un movimiento revertido o anulado, (3) cuota de crédito no
anulado cuyo pendiente difiere en 0,01 o más de `MONTO` menos lo pagado. Sin proveedor elegido lista
todos; con proveedor, solo los suyos.

#### Scenario: Saldo a favor de pago revertido
- **WHEN** existe en `SALDOS_A_FAVOR_PROV` el registro 137 del proveedor 1935 con `SALDO` 1.038.180 y su `COD_MOVIMIENTO_FONDO` 245176 tiene `COD_MOVIMIENTO_REVERTIDO` 245179
- **THEN** el listado muestra una fila de tipo 1 con `COD_SALDO_FAVOR` 137, el movimiento 245176, el saldo actual 1.038.180 y el saldo corregido 0

#### Scenario: Cuota pagada con movimiento revertido
- **WHEN** el pago 1 de la cuota 1 del crédito 3993 tiene `MONTO_PAGADO` 299.467,13 y `COD_MOVIMIENTO_FONDO` 234418, revertido por el 234620
- **THEN** el listado muestra una fila de tipo 2 del crédito 3993 con el movimiento 234418 y el importe 299.467,13

#### Scenario: Cuota pendiente inflada
- **WHEN** el crédito 3969 tiene `MONTO` 238.559,36, nada pagado y un pago pendiente con `MONTO_CUOTA` 23.855.936
- **THEN** el listado muestra una fila de tipo 3 del crédito 3969 con pendiente actual 23.855.936 y pendiente correcto 238.559,36

#### Scenario: Diferencia de redondeo
- **WHEN** un crédito de una cuota tiene `MONTO` 21.500.000,01, pagado 21.500.000 y pendiente 0 (crédito 1362)
- **THEN** el listado lo muestra como tipo 3 corregible, con pendiente correcto 0,01

#### Scenario: Crédito consistente
- **WHEN** la suma de `MONTO_PAGADO` más el pendiente de un crédito iguala su `MONTO` con diferencia menor a 0,01 y ningún pago usa un movimiento revertido
- **THEN** el crédito no aparece en el listado

#### Scenario: Filtro por proveedor
- **WHEN** el usuario elige el proveedor 1935 en el selector de proveedor y busca
- **THEN** el listado muestra solo inconsistencias del proveedor 1935

### Requirement: Casos no corregibles
`PROC_LIST_INCONS_SALDOS_PROV` SHALL marcar `CORREGIBLE = 0` con un `MOTIVO` cuando la corrección
automática no es segura: crédito con más de una cuota, con `PUNITORIO`/`GASTOS`/`DESCUENTO`
distintos de 0 o con pagado válido mayor que `MONTO`, o saldo a favor con `SALDO` distinto de `MONTO`
o con `COD_MOVIMIENTO_FONDO_DEV` informado. El formulario nunca envía esas filas a corregir.

#### Scenario: Crédito con pagado mayor que el monto
- **WHEN** un crédito de una cuota tiene `MONTO` 1.531.487,20 y pagos válidos por 1.587.517,21
- **THEN** su fila sale con `CORREGIBLE = 0` y motivo de pagado mayor que el monto

#### Scenario: Fila no corregible seleccionada
- **WHEN** el usuario selecciona filas corregibles y una con `CORREGIBLE = 0` y pulsa corregir
- **THEN** el formulario envía solo las corregibles y avisa cuántas excluyó por no ser corregibles

#### Scenario: Saldo a favor ya consumido
- **WHEN** un saldo a favor de un movimiento revertido tiene `SALDO` menor que `MONTO`
- **THEN** su fila sale con `CORREGIBLE = 0` y motivo de saldo a favor ya aplicado

### Requirement: Corrección de saldo a favor de pago revertido
`PROC_UPD_INCONS_SALDOS_PROV` SHALL borrar de `SALDOS_A_FAVOR_PROV` cada saldo a favor de tipo 1
seleccionado, solo si al momento de corregir sigue cumpliendo las condiciones de tipo 1 corregible.

#### Scenario: Borrado del saldo a favor
- **WHEN** el usuario selecciona la fila del saldo a favor 137 y corrige
- **THEN** el registro 137 ya no existe en `SALDOS_A_FAVOR_PROV` y `GET_TOTAL_PENDIENTE_IMPUTAR` del proveedor 1935 deja de incluir los 1.038.180

#### Scenario: El saldo cambió desde el listado
- **WHEN** entre el listado y la corrección el saldo a favor fue aplicado y su `SALDO` ya no es igual a `MONTO`
- **THEN** no se borra, y la respuesta lo informa como no corregido con su motivo

### Requirement: Rearmado de la cuota del crédito
Para cada crédito de tipo 2 o 3 seleccionado, `PROC_UPD_INCONS_SALDOS_PROV` SHALL rearmar su cuota
sin borrar ni renumerar pagos: el pago con movimiento revertido o anulado queda sin pagar con
`MONTO_CUOTA` 0, cada pago cancelado queda con `MONTO_CUOTA` igual a `MONTO` menos lo pagado antes,
y el saldo real queda en un único pago pendiente final.

#### Scenario: Crédito con pago revertido y cuota inflada
- **WHEN** se corrige el crédito 3993 (`MONTO` 898.401,37; pago 1 con movimiento revertido; pago 2 de 898.401,37 cancelado con el movimiento 235188; pago 3 pendiente de 88.642.268,50)
- **THEN** el pago 1 queda con `MONTO_PAGADO` 0, sin `FECHA_PAGO` ni `COD_MOVIMIENTO_FONDO` y con `MONTO_CUOTA` 0; el pago 2 queda con `MONTO_CUOTA` 898.401,37; el pago 3 queda con `MONTO_CUOTA` 0
- **AND** `PROC_PAGOS_PROVEEDORES` del proveedor 2036 ya no trae cuotas pendientes del crédito 3993

#### Scenario: Crédito pagado completo con pendiente inflado
- **WHEN** se corrige el crédito 4042 (`MONTO` 20.000.000,46; pago 1 cancelado por 20.000.000,46 con `MONTO_CUOTA` 2.000.000.046; pago 2 pendiente de 1.980.000.045,54)
- **THEN** el pago 1 queda con `MONTO_CUOTA` 20.000.000,46 y el pago 2 con `MONTO_CUOTA` 0

#### Scenario: Crédito sin pagos con pendiente inflado
- **WHEN** se corrige el crédito 3969 (`MONTO` 238.559,36, un único pago pendiente de 23.855.936)
- **THEN** ese pago queda con `MONTO_CUOTA` 238.559,36

#### Scenario: Último pago cancelado con saldo real pendiente
- **WHEN** tras el rearmado lo pagado es menor que `MONTO` y el último pago del crédito está cancelado
- **THEN** se agrega un pago nuevo (`PAGO` máximo + 1) sin pagar, con `MONTO_CUOTA` igual al saldo y el `FECHA_VENCIMIENTO` del pago 1

#### Scenario: Crédito al que le falta el pendiente
- **WHEN** se corrige el crédito 8659 (`MONTO` 620.400; pago 1 con `MONTO_CUOTA` 620.400 cancelado por 206.800; pago 2 con `MONTO_CUOTA` 206.800 cancelado por 206.800)
- **THEN** el pago 2 queda con `MONTO_CUOTA` 413.600 y se agrega el pago 3, sin pagar, con `MONTO_CUOTA` 206.800

#### Scenario: El crédito dejó de ser corregible
- **WHEN** entre el listado y la corrección el crédito pasó a tener más de una cuota o pagado mayor que `MONTO`
- **THEN** no se modifica, y la respuesta lo informa como no corregido con su motivo

### Requirement: Corrección atómica y resultado
`PROC_UPD_INCONS_SALDOS_PROV` SHALL aplicar todas las filas seleccionadas en una sola llamada y
transacción, y devolver `RESULTADO`, `MENSAJE_ERROR`, la cantidad corregida y la no corregida. Si no
recibe filas devuelve `RESULTADO = 0`. Un error de base deshace toda la corrección.

#### Scenario: Corrección exitosa
- **WHEN** el usuario corrige 3 filas corregibles
- **THEN** el formulario informa 3 corregidas y 0 no corregidas, y vuelve a cargar el listado

#### Scenario: Solo los casos elegidos
- **WHEN** hay 5 filas corregibles y el operador selecciona 2 y corrige
- **THEN** se modifican solo esas 2 y las otras 3 siguen apareciendo en el listado

#### Scenario: Sin filas seleccionadas
- **WHEN** el usuario pulsa corregir sin filas seleccionadas
- **THEN** el formulario avisa que no hay filas seleccionadas y no llama a `PROC_UPD_INCONS_SALDOS_PROV`

#### Scenario: Error del webservice
- **WHEN** `PROC_UPD_INCONS_SALDOS_PROV` falla o devuelve `RESULTADO` distinto de 1
- **THEN** el formulario muestra el error con `BSAlert` y no lo oculta

### Requirement: Registro de cada corrección
Cada corrección aplicada SHALL insertar una fila en `CORRECCIONES_SALDOS_PROV` con el tipo, el
proveedor, la clave corregida, el usuario, la fecha y hora, y el estado anterior y nuevo de las filas
tocadas en texto (`DETALLE_ANTERIOR`, `DETALLE_NUEVO`), suficiente para restaurarlas a mano.

#### Scenario: Registro del rearmado
- **WHEN** se rearma el crédito 3993
- **THEN** `CORRECCIONES_SALDOS_PROV` tiene una fila con `TIPO_INCONSISTENCIA` 2, `COD_CREDITO_PROVEEDOR` 3993 y en `DETALLE_ANTERIOR` los tres pagos con su `MONTO_CUOTA`, `MONTO_PAGADO`, `FECHA_PAGO` y `COD_MOVIMIENTO_FONDO` previos

#### Scenario: Registro del saldo a favor borrado
- **WHEN** se borra el saldo a favor 137
- **THEN** `CORRECCIONES_SALDOS_PROV` tiene una fila con `TIPO_INCONSISTENCIA` 1, `COD_SALDO_FAVOR` 137 y en `DETALLE_ANTERIOR` todos los campos del registro borrado
