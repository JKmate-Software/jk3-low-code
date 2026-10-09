# Imputar una Nota de Crédito de proveedor a facturas

Cuando carga una **Nota de Crédito de proveedor en Cuenta Corriente**, ahora puede aplicarla en el mismo momento a una o varias facturas pendientes de ese proveedor. Ya no hace falta ir después a *Imputación de comprobantes de compras*.

## Cuándo aparece

Al presionar **Grabar** en una Nota de Crédito con condición de compra **Cuenta Corriente**, se abre la ventana **"Imputar a facturas"**.

- Si el proveedor no tiene facturas con saldo pendiente, la ventana no aparece y la Nota de Crédito se graba como siempre, con todo su importe como saldo a favor.
- Las Notas de Crédito de **contado** siguen igual que antes.

## Cómo se usa

En la parte superior de la ventana hay tres importes:

- **Total NC**: el importe de la Nota de Crédito.
- **Imputado**: la suma de lo que va asignando a las facturas.
- **Remanente (saldo a favor)**: lo que falta asignar.

La grilla lista las facturas del proveedor que tienen saldo pendiente, con su número, fecha, vencimiento, saldo e importe a imputar.

1. **Seleccione una factura** marcando la casilla de la primera columna. El sistema propone como importe el saldo de la factura, o lo que quede de la Nota de Crédito si es menor.
2. **Si quiere otro importe**, escríbalo en la columna **Importe a imputar**. Si escribe un importe en una factura sin marcar, la fila se marca sola. Si pone 0, la fila se desmarca.
3. **Para quitar una factura**, desmarque su casilla y su importe vuelve a 0.
4. La casilla del **encabezado** marca las facturas en orden hasta agotar el importe de la Nota de Crédito. Si la desmarca, se desmarcan todas.

Los totales de arriba se actualizan con cada cambio.

## Para terminar

- **Aceptar**: graba la Nota de Crédito con las imputaciones que eligió. Lo que no asignó queda como saldo a favor del proveedor, disponible para usarlo más adelante.
- **Omitir**: graba la Nota de Crédito sin imputar nada, con todo su importe como saldo a favor, igual que antes.

## Controles del sistema

- El importe de una factura no puede superar su saldo pendiente.
- La suma de lo imputado no puede superar el total de la Nota de Crédito.
- Si el importe de una factura cubre más de una cuota, se aplica primero a la cuota más antigua.
- Si alguna factura seleccionada se paga desde otro lugar mientras usted está cargando la Nota de Crédito, el sistema avisa al grabar y no guarda nada. Así puede revisar y volver a intentar.

## Después de grabar

- Las imputaciones se ven en **Imputación de comprobantes de compras**, igual que las que se hacen a mano. Desde ahí también se pueden deshacer.
- Para dar de baja una Nota de Crédito que ya tiene imputaciones, primero hay que deshacerlas, como ocurre hoy con cualquier comprobante imputado.
- **Asociar** la Nota de Crédito a una factura (el campo de comprobante asociado) sigue funcionando como siempre y es independiente de la imputación.
