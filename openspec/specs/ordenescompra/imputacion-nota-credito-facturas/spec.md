# ordenescompra/imputacion-nota-credito-facturas Specification

## Purpose

Permite que, al grabar una Nota de Crédito de proveedor en Cuenta Corriente desde `ordenescompra`
(1002011537), el operador la impute en el mismo acto a una o varias facturas del proveedor con saldo
pendiente, dejando el remanente como saldo a favor.

## Requirements

### Requirement: Paso de imputación al grabar una NC en Cuenta Corriente

Cuando `param_modalidad = 'NOTACREDITO'` y la condición de compra es "Cuenta Corriente", al grabar
(`BTNGRABAR` -> `grabarFacturaProveedor()`) el formulario SHALL mostrar el modal de imputación después
de actualizar la cabecera semi (`setSemiProvUpdJK3`) y antes de ejecutar el grabado definitivo
(`seguirEjecutando()` -> `guardarSemiComprteProv`). El grabado definitivo MUST ejecutarse solo cuando
el operador cierra el modal con Aceptar u Omitir.

El paso SHALL aplicar a todos los clientes (sin precompilador). No SHALL mostrarse para NC de contado
(con movimiento de fondos) ni para las demás modalidades (`FACTURACIONPROVEEDORES`, `NOTADEBITO`,
`ORDENCOMPRA`, `NOTAPEDIDO`).

#### Scenario: NC en Cuenta Corriente abre el modal antes de grabar

- **WHEN** el operador graba una NC con condición de compra "Cuenta Corriente"
- **THEN** se ejecuta `setSemiProvUpdJK3`
- **AND** se abre el modal de imputación
- **AND** `guardarSemiComprteProv` todavía no se ejecutó

#### Scenario: NC de contado no muestra el paso

- **WHEN** el operador graba una NC con condición de compra "Contado"
- **THEN** el flujo sigue igual que hoy (modal `MODALMOVFONDOS`) y no se muestra el modal de
  imputación

#### Scenario: Proveedor sin facturas con saldo

- **WHEN** el proveedor de la NC no tiene facturas con cuotas pendientes en la empresa de la NC
- **THEN** no se muestra el modal de imputación
- **AND** el grabado continúa como hoy (NC completa como saldo a favor)

### Requirement: Listado de facturas imputables

Al abrir el modal, `PROC_INS_SEMI_IMPUT_NC_PROV` SHALL llenar el staging `SEMI_IMPUTACIONES_NC_PROV`
con un lote de una fila por factura del proveedor de la NC con cuotas pendientes
(`CUOTAS_PROVEEDORES.FECHA_PAGO IS NULL`, `ANULADO = 0`, `MONTO_CUOTA > 0`) en la empresa de la NC,
tal como las carga `PROC_CARGAR_CREDITOS_CUOTAS_JK3` con `SOLO_DEUDA = 1` (sin notas de débito). El lote
MUST identificarse por un `FILTRO` (la `TRANSACCION` de esa carga) grabado en
`SEMI_COMPROBANTES_PROVEEDORES.FILTRO_IMPUTACION` de la NC; si la NC ya tenía un lote, MUST
reemplazarse.

El modal SHALL listar las filas del lote. Cada fila MUST mostrar selección, número de comprobante,
fecha, vencimiento más próximo, saldo pendiente (suma de `MONTO_CUOTA` de sus cuotas pendientes) y un
monto a imputar editable; todas empiezan sin seleccionar y con monto 0.

El modal MUST mostrar el total de la NC, el total imputado y el remanente, recalculados al editar
cualquier monto.

#### Scenario: Factura con varias cuotas pendientes

- **WHEN** una factura tiene dos cuotas pendientes de 3.000 y 2.000
- **THEN** aparece en una sola fila con saldo 5.000

#### Scenario: Reapertura del modal reemplaza el lote

- **WHEN** el operador abre el modal, cierra sin grabar y vuelve a grabar la misma NC
- **THEN** el lote anterior se borra y `SEMI_COMPROBANTES_PROVEEDORES.FILTRO_IMPUTACION` apunta al
  lote nuevo

### Requirement: Selección de facturas con importe

Cada vez que el operador selecciona o deselecciona una factura, o cambia su monto, el formulario SHALL
llamar a `PROC_SET_SEMI_IMPUT_NC_PROV` con el `FILTRO`, la factura, el estado de selección y el importe,
y MUST repintar el total imputado y el remanente con lo que devuelve. Al seleccionar, el formulario
SHALL proponer como importe el menor entre el saldo de la factura y el remanente. Deseleccionar MUST
dejar el monto de esa factura en 0.

#### Scenario: Totales se recalculan

- **WHEN** la NC es de 10.000 y el operador selecciona una factura con 5.000 y otra con 2.500
- **THEN** el modal muestra imputado 7.500 y remanente 2.500

#### Scenario: Deseleccionar una factura

- **WHEN** el operador deselecciona la factura de 2.500
- **THEN** su fila del lote queda con `SELECCIONADO = 0` y `MONTO = 0`
- **AND** el modal muestra imputado 5.000 y remanente 5.000

### Requirement: Validación de montos

Al seleccionar una factura, su importe MUST ser mayor a 0 y menor o igual al saldo pendiente de esa
factura, y la suma de los importes seleccionados del lote MUST ser menor o igual al total de la NC.
`PROC_SET_SEMI_IMPUT_NC_PROV` MUST validar antes de modificar el staging; si falla, devuelve
`RESULTADO <> 1` con `MENSAJE_ERROR`, la fila no cambia y el formulario MUST mostrar el mensaje con
`BSAlert` y restaurar la celda. Los SPs MUST NOT usar `WHEN ... DO` para manejar estos errores.

#### Scenario: Monto mayor al saldo de la factura

- **WHEN** el operador carga 6.000 en una factura con saldo 5.000
- **THEN** se muestra un error y la fila del lote conserva sus valores anteriores

#### Scenario: Suma mayor al total de la NC

- **WHEN** la NC es de 10.000, ya hay 8.000 seleccionados y el operador selecciona otra factura por 2.500
- **THEN** se muestra un error y esa factura sigue sin seleccionar

### Requirement: Omitir o imputar parcialmente

El operador SHALL poder cerrar el modal con Omitir (que deselecciona todo el lote vía
`PROC_SET_SEMI_IMPUT_NC_PROV`) o con Aceptar sin ninguna factura seleccionada, y la NC MUST grabarse
exactamente como hoy: una fila en `SALDOS_A_FAVOR_PROV` con `MONTO = SALDO = TOTAL`. Si imputa
una parte, `SALDOS_A_FAVOR_PROV.SALDO` MUST quedar en `TOTAL - suma imputada`.

#### Scenario: Omitir

- **WHEN** el operador presiona Omitir
- **THEN** la NC se graba y `SALDOS_A_FAVOR_PROV.SALDO = TOTAL`
- **AND** ninguna cuota de `CUOTAS_PROVEEDORES` queda con `COD_COMPROBANTE_PROVEEDOR` = la NC

#### Scenario: Imputación parcial

- **WHEN** la NC es de 10.000 y el operador imputa 7.500 entre dos facturas
- **THEN** `SALDOS_A_FAVOR_PROV.SALDO = 2.500` para esa NC

### Requirement: Aplicación por cuotas en el formato canónico

Al grabar, el monto de cada factura seleccionada del lote SHALL aplicarse sobre sus cuotas pendientes en orden de `CUOTA`,
`PAGO` ascendente, usando la misma lógica de imputación de cuota que `imputacion_comprobantes_compras`
(`PRV_IMPUTAR_CUOTA_PROV`, compartido con `PROC_SET_SEMICRECUOPROV_JK3`): cada cuota imputada MUST quedar en `CUOTAS_PROVEEDORES` con
`FECHA_PAGO`, `COD_COMPROBANTE_PROVEEDOR` = la NC, `NRO_COMPROBANTE` y `MONTO_PAGADO`; si una cuota
queda cubierta en parte, MUST crearse un pago nuevo (`PAGO + 1`) por el resto, pendiente.

#### Scenario: Monto que cubre una cuota y parte de la siguiente

- **WHEN** una factura tiene cuotas pendientes de 3.000 (cuota 1) y 2.000 (cuota 2) y se imputan 4.000
- **THEN** la cuota 1 queda con `MONTO_PAGADO = 3.000` y `COD_COMPROBANTE_PROVEEDOR` = la NC
- **AND** la cuota 2 queda con `MONTO_PAGADO = 1.000`
- **AND** existe un pago nuevo de la cuota 2 por 1.000, sin `FECHA_PAGO`

#### Scenario: Lo imputado se ve y se desimputa desde imputacion_comprobantes_compras

- **WHEN** después de grabar, el operador abre `imputacion_comprobantes_compras` en modo
  `CANCELAR_ASIGNACION` para ese proveedor
- **THEN** ve las cuotas imputadas por la NC
- **AND** al desimputarlas, `SALDOS_A_FAVOR_PROV.SALDO` de la NC vuelve a subir en el mismo monto

#### Scenario: Baja de una NC imputada

- **WHEN** el operador intenta dar de baja la NC desde `baja_comprobantes_proveedores` sin desimputar
- **THEN** la baja no se completa (igual que hoy con imputaciones manuales)
- **AND** después de desimputar todas sus cuotas, la baja se completa

### Requirement: Grabado atómico

La imputación MUST aplicarse en la misma transacción que el alta de la NC
(`PROC_GUARDAR_SEMI_COMPPROVEEDOR`). Antes de insertar nada, el SP MUST revalidar la selección del lote
(suma <= total de la NC, cada monto <= saldo, y cada cuota involucrada todavía pendiente en
`CUOTAS_PROVEEDORES` con el mismo monto). Si la validación falla, el SP MUST devolver `RESULTADO <> 1`
con `MENSAJE_ERROR` y salir sin haber grabado la NC, su saldo a favor ni ninguna imputación; MUST NOT
usar `WHEN ... DO` para deshacer cambios. Al terminar de aplicar, el lote MUST borrarse del staging.
El formulario MUST mostrar el mensaje y no continuar con los pasos posteriores de `seguirEjecutando()`
(asociación, stock, borrado de semi, asiento).

#### Scenario: Cuota pagada entre el modal y el grabado

- **WHEN** una cuota seleccionada se paga desde otro formulario antes de que el operador grabe
- **THEN** `guardarSemiComprteProv` devuelve `RESULTADO <> 1` con un mensaje que identifica la factura
- **AND** no existe la NC en `COMPROBANTES_PROVEEDORES` ni en `SALDOS_A_FAVOR_PROV`
- **AND** los datos semi de la NC siguen disponibles para reintentar

### Requirement: Sin cambios fuera del flujo de imputación

La asociación a una factura (`COMP_ASOCIADO`, `PROC_SET_COMPR_ASOC_PROV`) MUST seguir funcionando igual
e independiente de la imputación. Las demás modalidades del formulario MUST comportarse igual que
antes del cambio. La imputación y desimputación manual desde `imputacion_comprobantes_compras`
(`PROC_SET_SEMICRECUOPROV_JK3`, que pasa a delegar en `PRV_IMPUTAR_CUOTA_PROV`) MUST dar el mismo
resultado que antes del cambio.

#### Scenario: Imputación manual desde imputacion_comprobantes_compras sin cambios

- **WHEN** el operador imputa desde `imputacion_comprobantes_compras` un comprobante con saldo a una
  cuota, cubriéndola en parte
- **THEN** la cuota queda con `FECHA_PAGO`, el comprobante y `MONTO_PAGADO`, existe un pago nuevo
  (`PAGO + 1`) pendiente por el resto, y el `SALDOS_A_FAVOR_PROV.SALDO` del comprobante baja en el monto
  imputado, igual que antes del cambio

#### Scenario: Asociación e imputación a facturas distintas

- **WHEN** el operador asocia la NC a la factura A e imputa montos a las facturas B y C
- **THEN** la asociación queda con la factura A y las imputaciones sobre B y C
