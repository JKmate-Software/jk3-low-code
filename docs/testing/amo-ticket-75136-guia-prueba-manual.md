# Guía de prueba manual: bloqueo de fecha futura en Movimientos de Fondos (ticket #75136)

Change: `amo-movfondos-bloquear-fecha-futura`. Reemplaza las pruebas con Claude in Chrome de las
tasks 4.1 a 4.3 y cubre la verificación manual de 5.1 y 5.2. Todo se prueba contra **DESARROLLO**.

## Qué cambió

Al presionar **Grabar** en `abm/movimientosfondos` (1002011621) o `abm/movimientosfondosV2`
(1126613965), si la **Fecha** es posterior a hoy aparece:

> La fecha del movimiento no puede ser posterior a la fecha actual.

y el movimiento no se graba. Las fechas de hoy y anteriores se graban como siempre. Con la fecha
vacía sigue saliendo "La fecha del movimiento de fondo es inválida.".

## Antes de empezar

- Refrescá el navegador con **Ctrl+F5** para que tome el JS nuevo.
- Abrí las herramientas de desarrollador (**F12**), en la pestaña **Consola**, para ver si aparece
  algún error en rojo.
- Abrí los formularios **desde el menú del módulo Fondos**, no por URL ni desde el "Modulo Selector".
  Primero elegí el módulo **Fondos**: la cabecera tiene que mostrar ese módulo, no "Modulo Selector".
  Si no hay módulo activo aparece "No se pudo identificar el módulo activo.", los combos de Tipo
  Comprobante y Talonario quedan vacíos y no se puede probar nada. Ese aviso no es parte del cambio.

## Datos de prueba (empresa 23)

La fecha solo se puede editar si el talonario tiene `EDITAR_FECHA`. En DESARROLLO hay talonarios así
de Cobro y de Depósito, pero no de pago ni de transferencia:

| Tipo de comprobante | Talonario | Para qué |
|---|---|---|
| COBRO FAC CTDO (1073741833), tipo Cobro | RECIBO DE COBRO AUT (1073742085) | pasos 1, 2, 4, 5 y 6 |
| DEPOSITO BANCARIO (1073741828), tipo Depósito | DEPOSITO ITAU (1073741830) | paso 3 (otro tipo de comprobante) |

Para la transferencia (paso 3b) el campo Fecha está deshabilitado. Para probarla igual, en la
**Consola** ejecutá `$("#FECHA").prop("disabled", false)` después de elegir el talonario.

En cada paso completá el movimiento **balanceado**: una cuenta al debe y una al haber con el mismo
importe. Así ninguna otra validación salta antes que la de la fecha.

## Paso 1: fecha muy futura (task 4.1)

1. En `abm/movimientosfondos`, elegí **COBRO FAC CTDO** y el talonario **RECIBO DE COBRO AUT**.
2. Fecha: **15/03/2032**. Cargá el movimiento balanceado y presioná **Grabar**.
3. **Esperado:** aparece "La fecha del movimiento no puede ser posterior a la fecha actual.", no se
   muestra el "Cargando" y no se graba nada.

## Paso 2: mañana (task 4.2)

1. Mismo formulario y talonario, con la fecha de **mañana**.
2. **Esperado:** el mismo mensaje y no se graba.

## Paso 3: otros tipos de comprobante (task 4.2)

1. Repetí el paso 1 con **DEPOSITO BANCARIO** / **DEPOSITO ITAU**. **Esperado:** el mismo mensaje.
2. (3b) Elegí un tipo de comprobante de **transferencia de fondos**, habilitá la fecha desde la
   consola (ver arriba), poné 15/03/2032 y presioná Grabar. **Esperado:** el mismo mensaje.

## Paso 4: formulario V2 (task 4.2)

1. Repetí los pasos 1 y 2 en `abm/movimientosfondosV2`.
2. **Esperado:** el mismo mensaje y no se graba.

## Paso 5: fecha vacía (task 4.3)

1. En cualquiera de los dos formularios, borrá la fecha y presioná **Grabar**.
2. **Esperado:** "La fecha del movimiento de fondo es inválida.", igual que antes.

## Paso 6: hoy y fecha anterior (task 5.1, genera movimientos reales)

1. En `abm/movimientosfondos`, grabá un movimiento balanceado con la fecha de **hoy**. Después, otro
   con una fecha **anterior** (por ejemplo, ayer).
2. Repetí lo mismo en `abm/movimientosfondosV2`.
3. **Esperado:** los cuatro se graban como siempre, sin mensajes nuevos. Anotá el número de cada
   movimiento (o sacá una captura).

## Paso 7: modal desde Pago a Proveedores (task 5.2)

1. Desde `abm/pagoaproveedores`, armá un pago y abrí el modal de Movimiento de Fondos.
2. Si la fecha está habilitada (o habilitándola por consola), poné una fecha futura y presioná
   **Grabar**.
3. **Esperado:** el mismo mensaje y no se graba.

## Qué devolver

Para cada paso: OK, o qué pasó en su lugar. Del paso 6, los números de movimiento o la captura.
Además, cualquier error en rojo que haya aparecido en la Consola.
