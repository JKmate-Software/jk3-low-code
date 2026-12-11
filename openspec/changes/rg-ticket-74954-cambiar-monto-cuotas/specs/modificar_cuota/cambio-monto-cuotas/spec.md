## Purpose

Permite corregir desde Modificar Cuotas Periódicas el monto de cuotas periódicas impagas de un contrato,
eligiendo las cuotas en la grilla, sin tocar cuotas que ya fueron pagadas, rendidas, emitidas, facturadas o
imputadas, y dejando registro del cambio.

## ADDED Requirements

### Requirement: Cambiar el monto de las cuotas seleccionadas
El botón `BTN_CAMBIAR_MONTO` de la solapa `TAB_CUOTA` SHALL abrir el modal `MODAL_CAMBIAR_MONTO` con la
cantidad de cuotas seleccionadas en `GRID_CUOTAS` y un campo `MONTO_NUEVO` (importe mayor a cero). Al
confirmar, SHALL llamar una sola vez al webservice `PROC_SET_MONTO_CUOTAS_PER` con el contrato, la lista de
cuotas (`CUOTA;PAGO`) y el monto, y recargar la grilla.

#### Scenario: Sin selección
- **WHEN** el usuario presiona `BTN_CAMBIAR_MONTO` sin filas seleccionadas en `GRID_CUOTAS`
- **THEN** se muestra "Seleccione al menos una cuota" y no se abre el modal

#### Scenario: Monto inválido
- **WHEN** el usuario confirma `MODAL_CAMBIAR_MONTO` con `MONTO_NUEVO` vacío o menor o igual a cero
- **THEN** se muestra un aviso y no se llama al webservice

#### Scenario: Cambio exitoso
- **WHEN** el usuario selecciona tres cuotas impagas sin comprobantes e ingresa 15000
- **THEN** las tres quedan con `MONTO` 15000 y `TOTAL = MONTO + GASTOS + PUNITORIO - DESCUENTO`, se muestra
  el detalle de cuotas cambiadas y `GRID_CUOTAS` se recarga

### Requirement: Solo se modifican cuotas no usadas
`PROC_SET_MONTO_CUOTAS_PER` SHALL cambiar `MONTO` solo en cuotas del contrato con `ANULADO = 0` y sin
`FECHA_PAGO`, `FECHA_RENDICION`, `COD_MOVIMIENTO_FONDO`, `COD_PREIMPRESION`, `NRO_COMPROBANTE_EMISION`,
`NRO_COMPROBANTE_FACTURACION`, `NRO_COMPROBANTE_IMPUTACION`, `COD_REFERENCIA_COBRO`,
`COD_MOVIMIENTO_TRAS_ANT` ni `REFINANCIADO_POR`, con `EN_CONVENIO` y `COBRADO_VIA_MOBIL` en 0 o nulos,. Las
cuotas partidas (`PAGO > 1`) se tratan igual que las demás. Cada cuota que no cumpla SHALL quedar salteada con su motivo, sin cortar el resto.

#### Scenario: Selección mixta
- **WHEN** la selección incluye una cuota con `FECHA_PAGO` y dos sin usar
- **THEN** se cambian las dos sin usar y el resultado informa la cuota pagada como salteada con el motivo
  "pagada"

#### Scenario: Ninguna modificable
- **WHEN** todas las cuotas seleccionadas tienen comprobante de facturación
- **THEN** no se modifica ninguna cuota y se informa cada una como salteada

#### Scenario: Cuota de otro contrato o inexistente
- **WHEN** la lista trae una `CUOTA;PAGO` que no existe en el contrato
- **THEN** se informa como salteada con el motivo "no existe en el contrato"

### Requirement: Descuentos y gastos recalculados
Después de cambiar montos, `PROC_SET_MONTO_CUOTAS_PER` SHALL recalcular descuentos y gastos fijos del
contrato con `PROC_APLIC_DESC_RECAR_CUO_PER` y dejar `TOTAL` consistente en las cuotas cambiadas.

#### Scenario: Descuento porcentual vigente
- **WHEN** el contrato tiene un descuento fijo del 10% y se cambia una cuota a 20000
- **THEN** la cuota queda con `DESCUENTO` 2000 y `TOTAL` 18000 (más gastos y punitorio si los tiene)

### Requirement: Registro del cambio como contacto
Si el cambio modificó al menos una cuota, ModificarCuota SHALL registrar un contacto con
`registrarContactoModCuota(codConfiguracion, "CAMBIO DE MONTO", detalle)`, donde el detalle lista cada cuota
cambiada con su monto anterior y el nuevo. Un fallo del registro se suma al mensaje de éxito, sin deshacer
el cambio.

#### Scenario: Contacto registrado
- **WHEN** se cambian las cuotas 12 y 13 de 10000 a 15000 con `CATM_MODCU` configurada
- **THEN** queda en `MENSAJES_CLIENTES` un contacto "CUOTA MODIFICADA DESDE MODIFICAR CUOTAS PERIODICAS -
  CAMBIO DE MONTO - CUOTA 12 PAGO 1: 10000 -> 15000, CUOTA 13 PAGO 1: 10000 -> 15000"

#### Scenario: Sin cuotas cambiadas
- **WHEN** todas las cuotas seleccionadas fueron salteadas
- **THEN** no se registra contacto
