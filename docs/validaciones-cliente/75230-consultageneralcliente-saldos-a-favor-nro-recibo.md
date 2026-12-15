# Validación de alcance — Consulta General de Cliente: número de recibo en Saldos a Favor

## Pedido recibido

> En Consulta General de Cliente, pestaña Saldos a Favor, mostrar el número del documento que
> originó cada saldo, también cuando el saldo no viene de un comprobante del talonario sino de un
> recibo de cobro (cargo automático, anticipo o excedente de pago).
>
> Hoy la pestaña muestra Talonario, Nro Comprobante, Fecha y Saldo. Cuando el saldo nace de un
> recibo, solo aparece el talonario y el número queda en blanco, aunque el recibo existe y tiene
> número.
>
> Hay dos formas posibles de mostrarlo: en la misma columna "Nro Comprobante" o en una columna nueva
> "Recibo". Cuál de las dos se usa queda a confirmar.
>
> Caso de ejemplo: cliente REYES LOPEZ ISABEL XIOMARA (DNI 0101-1969-00240), saldo a favor de
> L 1,895.25 del 27/10/2026, talonario CONTADO PUNTO CBU. Lo originó el recibo Z-0017-00037852 (cargo
> automático BAC, pago cuota 3 del contrato 8002279), pero la pestaña no muestra ese número.
>
> CRITERIO DE ACEPTACIÓN
> - Dado un saldo a favor originado por un comprobante del talonario, la pestaña sigue mostrando su
>   número de comprobante como hasta ahora.
> - Dado un saldo a favor originado por un recibo de cobro, la pestaña muestra el número del recibo.
> - El número mostrado coincide con el que figura en el recibo impreso y en la pestaña Pagos Clientes.
> - Si un saldo no tiene ningún documento de origen, la celda queda vacía sin generar errores en la
>   pantalla.
> - El buscador de la pestaña permite encontrar el saldo por el número de recibo.

(Ticket #75230)

## Cómo funciona hoy

- Al buscar un cliente, la pestaña **Saldos a Favor** lista sus saldos que todavía tienen importe
  pendiente, del más reciente al más antiguo, con las columnas Talonario, Nro Comprobante, Fecha y
  Saldo. Los saldos que ya se aplicaron o devolvieron por completo no aparecen.
- Cuando el saldo se generó desde un **comprobante del talonario**, la columna "Nro Comprobante"
  muestra ese número.
- Cuando el saldo se generó desde un **recibo de cobro**, el sistema sí guarda a qué recibo
  corresponde, pero la pestaña solo muestra el número de los comprobantes del talonario. Por eso la
  columna queda en blanco. El talonario sí aparece porque se toma del recibo.
- El número de ese recibo es el mismo que se ve en la pestaña **Pagos Clientes** para ese cobro.
- La lista de Saldos a Favor no tiene hoy un cuadro de búsqueda propio. Para ubicar un saldo hay que
  recorrer la lista.

## Qué haríamos

1. Mostrar en la pestaña Saldos a Favor el número del recibo cuando el saldo se generó desde un
   cobro, de una de estas dos formas (ver punto 1 a confirmar):

   **Opción A: en la misma columna "Nro Comprobante"**

   | Talonario | Nro Comprobante | Fecha | Saldo |
   |---|---|---|---|
   | CONTADO PUNTO CBU | Z-0017-00037852 | 27/10/2026 | 1,895.25 |
   | (talonario del comprobante) | (nro. del comprobante) | ... | ... |

   **Opción B: en una columna nueva "Recibo"**

   | Talonario | Nro Comprobante | Recibo | Fecha | Saldo |
   |---|---|---|---|---|
   | CONTADO PUNTO CBU | | Z-0017-00037852 | 27/10/2026 | 1,895.25 |
   | (talonario del comprobante) | (nro. del comprobante) | | ... | ... |

2. Mantener sin cambios los saldos que vienen de un comprobante del talonario: siguen mostrando su
   número como hasta ahora.
3. Dejar la celda vacía, sin errores, cuando un saldo no tenga documento de origen.
4. Si lo confirman (punto 2), agregar un cuadro de búsqueda a la lista de Saldos a Favor para poder
   encontrar un saldo escribiendo el número de recibo o de comprobante.

## Puntos a confirmar antes de implementar

1. ¿Cómo prefieren ver el número del recibo: **Opción A** (en la misma columna "Nro Comprobante") u
   **Opción B** (columna nueva "Recibo")? Nuestra sugerencia es la A: una sola columna siempre
   muestra el documento de origen. La B sirve si necesitan distinguir de un vistazo qué saldos vienen
   de un cobro.
2. En el pedido mencionan "el buscador de la pestaña". Como hoy esa lista no tiene buscador propio,
   ¿quieren que lo agreguemos como parte de este cambio? (sí / no)
3. ¿Les alcanza con ver el número del recibo, o también quieren poder abrir el recibo desde esta
   pestaña, como se hace hoy en Pagos Clientes? (solo ver el número / también abrir el recibo)
4. ¿Está bien que la pestaña siga mostrando solo los saldos con importe pendiente (sin los ya
   aplicados o devueltos por completo)? (sí / no)

## Fuera de alcance (salvo que confirmen lo contrario)

- Corregir, aplicar o devolver saldos, o reimputar a la cuota los cargos automáticos que no llegaron
  a imputarse: este cambio solo muestra de dónde salió cada saldo.
- Mostrar el documento con el que un saldo se aplicó o se devolvió (solo se muestra el que lo
  originó).
- Cambios en otras pestañas de la Consulta General de Cliente, en reportes o en el recibo impreso.

---

Quedamos a la espera de la confirmación de estos puntos para dimensionar el desarrollo y arrancar
el change correspondiente.
