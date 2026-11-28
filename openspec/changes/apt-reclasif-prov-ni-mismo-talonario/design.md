# Design

## Context

- `PROC_INS_RECLASIF_SALDO_PROV` (change archivado `apt-ticket-75494-cambio-proveedor-no-identificado`)
  recibe tipo y talonario del formulario, valida que el tipo sea `Movimientos varios` y valida el período
  cerrado con la empresa de ese tipo. Numera con `PROC_GET_INS_NRO_COMP_FONDO`, que con talonario toma el
  siguiente número (`PROC_GET_NRO_COMPGENERAR`) e inserta en `COMPROBANTES`.
- Su único consumidor (`JKMT_DONDE_SE_USA`) es este formulario.
- En DESARROLLO, todos los pagos del proveedor no identificado son tipo 10692 `Anticipo a Proveedores`
  (`TIPO_COMPROBANTE` `Pago`, empresa 1), talonario 10535.

## Goals / Non-Goals

**Goals:** movimiento nuevo con el tipo y el talonario del pago original; el formulario deja de pedirlos.

**Non-Goals:** cambiar el asiento (renglones DEBE/HABER), la fecha, el saldo nuevo ni la reversión;
reutilizar el número del pago original.

## Decisions

1. **Número nuevo del mismo talonario, no el número original.** `COMPROBANTES` se identifica por
   (talonario, número) y el original ya existe; "mismo talonario" es la misma serie con el número
   siguiente, igual que cualquier comprobante de ese talonario.
2. **Quitar los parámetros del SP en vez de ignorarlos.** No hay otros consumidores y un parámetro que
   no se usa confunde. Se ajusta el webservice (`eliminar_parametro_webservice` + `modificar_webservice`)
   y el JS en la misma tanda, porque el SP nuevo rompe la llamada actual.
3. **Validar tipo/talonario y período cerrado por saldo**, en el pase de validación previo, así
   `RESULTADO = 0` sigue sin dejar cambios a medias. El período cerrado usa la empresa del tipo de cada
   pago (antes, la del tipo elegido).
4. **Sin validar permisos del usuario sobre el tipo o el talonario** (antes los filtraba
   `PROC_GET_TIPO_COMP_X_TCUSUMOD`): el comprobante lo define el pago original, no el operador. Supuesto
   a confirmar en la prueba funcional.
5. **Pago sin talonario: se rechaza** con mensaje en vez de numerar con `NRO_COMPROBANTE_FONDO`. En
   DESARROLLO no hay casos; si aparecen, se define aparte.
6. **Eliminar `ddlTipCom` y `ddlTal`** con `eliminar_control` (no ocultarlos): no tienen uso. El código JS
   que los usa se quita de `FORM_SCRIPTS`/`FORM_ONLOAD` (se reescribe el evento completo y se relee).

## Risks / Trade-offs

- [El movimiento nuevo es tipo `Pago` (`Anticipo a Proveedores`) en vez de `Movimientos varios`: listados
  de pagos o anticipos por tipo podrían contarlo como un pago más] -> en la prueba, revisar el listado
  de anticipos/pagos del proveedor real y del no identificado.
- [Un tipo `Pago` con asiento asociado propio (`COD_ASIENTO_ASOCIADO`) pisa las cuentas de los
  renglones] -> verificar el asiento generado en la prueba.
- [`RevertirMovimientosFondos` podría tratar distinto un movimiento tipo `Pago`] -> probar revertir una
  reclasificación nueva.
- [Consume números del talonario de anticipos] -> esperado por el pedido.

## Migration Plan

Aplicar el script en DESARROLLO, ajustar webservice y formulario, compilar y probar. Rollback: aplicar
`rollback/apt-reclasif-mismo-talonario-proc-ins-rollback.sql` y restaurar los parámetros del webservice
y los controles (o liberar el formulario sin enviar, si todavía no se envió).
