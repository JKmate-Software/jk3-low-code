# Validación de ticket #75123 — configurar los comprobantes de debitos automaticos

**Veredicto:** Se resuelve sin desarrollo: configuración del vínculo cuentas de fondos → plan de
cuentas, más corrección de dos cargas por soporte, con confirmación del cliente.

Cliente: Suscripciones del Cielo SA (base de prueba: trelew-test) · Proceso del ticket: 151
"Presentación e Imputación de Deb. Automáticos (CBU)" · Contacto: Julieta · Asignado: Roberto Gomez.

## Estado al 2026-10-29 y cómo retomar

Análisis terminado (validación + exploración sobre trelew-test). **No se publicó nada en el ticket ni
se creó tarea todavía.** Próximos pasos, en orden:

1. **Responder al cliente**: revisar el borrador de "Mensaje al cliente" y publicarlo en el ticket
   (visible para el cliente, `P_ES_INTERNO: false`).
2. **Antes de corregir datos**: confirmar en la base real del cliente que los errores B1 y B2 están
   igual que en trelew-test (copia de prueba, puede estar desactualizada).
3. **Con la respuesta del contador**: cambiar `CUENTAS_FONDOS.COD_CUENTA_CONTABLE` de las cuentas de
   fondos 13, 14 y 19 y regenerar el pasaje contable desde la fecha que indique.
4. **Corrección de datos (soporte)**: B1 y B2.
5. **Aparte**: Mayor de Cuentas de Fondos (WEB), en su propio ticket o tarea.
6. Opcional: cargar la tarea de soporte con `crear-tarea-dev`, asociada al ticket #75123.

**Revisado 2026-11-03:** el ticket no tiene mensajes nuevos desde el 27/10 (sigue EN TRÁMITE, asignado
a Roberto) y el análisis sigue vigente. Antes de publicar el mensaje, conviene alinear con Franco y
Sebastián: la nota interna le asigna a Roberto el Mayor de Cuentas de Fondos, y este análisis ubica la
causa del reclamo en el vínculo de las cuentas de fondos con el plan de cuentas.

**trelew-test, revisada otra vez el 2026-11-03:** tiene movimientos hasta el 28/10/2026 (último
`COD_MOVIMIENTO_FONDO` 2324), así que es posterior al ticket. Todo sigue igual:
- Vínculos: fondos 13 y 7 → 48; 14 y 8 → 49; 15, 19 y 23 → 56 (gasto); 4 → 9.
- Saldos (sin anulados): fondo 13 = 1.601.485 · fondo 14 = 328.020 · puente 19 = 545.253,97 acreedor.
  Los últimos movimientos en esas cuentas son del 21/10.
- B1 (926 a 936) y B2 (1272, 1273): siguen con tipo 21 y contra la cuenta 19, sin anular ni revertir.
- Asientos: ningún movimiento de los tipos 15, 18, 21, 22 o 23 cargado después de abril de 2026 tiene
  asiento (el último es el 850, del 10/02). El pase que vio el cliente sigue sin estar en la copia.

## Pedido literal
> "AL PASAR TODO A LA CONTABILIDAD ME DI CUENTA QUE NO ESTA REGISTRANDO BIEN LOS COMPROBANTES Y VAN A
> PARAR A CUALQUIER CUENTA"
>
> "cuando registro los debitos tengo 2 comprobantes 1 global y otro individual"
>
> "el global [...] tiene el objetivo que aparezca la cuenta debitos automaticos y se de de baja a cobros
> de tarjeta, que esa segunda luego se cancela con la tipo de comprobante individual. y la cuenta
> debitos master tenga saldo y la depure cuando la empresa pague esos cobros"
>
> "en el individual aparece en el debe el cobro de tarjeta que se cancela con el global y disminuye
> deudores por ventas [...]"
>
> "estos movimientos no estan yendo a la cuenta de debitos automaticos"

Notas internas (27/10):
> Franco Lehmann: "La descripcion del ticket no esta bien, seba ya reviso esos temas. Hay que ver que el
> mayor de cuentas fondos imprima." / "no anda el formulario abm/mayordecuentasfondos [...] Parece que
> no guarda los filtros"
>
> Sebastián Flores: "Es WEB, parecería que no guarda los Filtros de manera correcta en el form:
> abm/mayordecuentasfondos"

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | "Configurar los comprobantes de débitos automáticos" porque al pasar a contabilidad "van a parar a cualquier cuenta". |
| **Solución implícita** | Reconfigurar los tipos de comprobante (global e individual) y sus cuentas. |
| **Objetivo / necesidad** | Que en **contabilidad** exista una cuenta "Débitos automáticos" (Visa / Master) con el saldo pendiente de cobro a la tarjeta, depurable cuando la tarjeta paga, y que la cuenta puente "Cobros de tarjeta" se cancele entre global e individual sin ensuciar otras cuentas. |
| **Contexto y motivo** | Lo detectó "al pasar todo a la contabilidad". Esquema esperado: Global = Débitos automáticos (D) / Cobros de tarjeta (H); Individual = Cobros de tarjeta (D) / Deudores por ventas (H). |
| **Reglas o restricciones citadas** | Cobros de tarjeta es una cuenta puente; Débitos automáticos queda con saldo hasta el pago de la tarjeta. |
| **Apertura** | No. |

## Señales de alerta

- **Reporta un error, pero puede ser otra interpretación**: el comprobante registra en Fondos exactamente como describe el cliente; lo que no coincide es la contabilidad, por cómo están vinculadas las cuentas de fondos al plan de cuentas. No es un error del proceso de débitos.
- **Toca datos con impacto contable**: cambiar el vínculo afecta los pasajes contables de todo lo que use esas cuentas de fondos, y los asientos ya pasados quedan con las cuentas viejas.
- **La descripción del ticket no coincide con el diagnóstico interno** (señal no listada en el skill): la nota interna atribuye todo al Mayor de Cuentas de Fondos. Puede tener su propio problema, pero no explica lo que el cliente ve en contabilidad.

## Verificación en el sistema (trelew-test)

### Tipos de comprobante (Fondos): coinciden con el esquema del cliente

| Tipo | Código | Debe | Haber |
|---|---|---|---|
| 21 RECIBO GLOBAL DE COBRO VISA | RGDV | 13 Débito Automático Visa | 19 Cobro de Tarjetas |
| 22 RECIBO GLOBAL DE COBRO MASTER | RGCM | 14 Débito Automático Mastercard | 19 Cobro de Tarjetas |
| 18 Recibo Individual Visa Débito | RECVISADEB | 19 Cobro de Tarjetas | 4 Deudores por venta |
| 23 Recibo Individual Master | RIM | 19 Cobro de Tarjetas | 4 Deudores por venta |

Acreditación de la tarjeta (tipo 15 "ACREDITACION MACRO CLIC"): D 6 Banco Macro (+ comisiones 15, 26,
28) / H 13 o 14 (depura Débitos automáticos).

### A. Vínculo cuenta de fondos → cuenta contable (`CUENTAS_FONDOS.COD_CUENTA_CONTABLE`): causa del reclamo

| Cuenta de fondos | Cuenta contable vinculada | Comparte la cuenta contable con |
|---|---|---|
| 13 Débito Automático Visa | 48 · 1.02.03.00 Tarjeta Visa Crédito a cobrar | fondo 7 Tarjeta Visa |
| 14 Débito Automático Mastercard | 49 · 1.02.04.00 Tarjeta Mastercard a cobrar | fondo 8 Tarjeta Mastercard |
| **19 Cobro de Tarjetas** (puente) | **56 · 6.09.00.00 Comisiones de tarjetas (gasto)** | fondos 15 y 23 Comisiones de tarjetas |
| 4 Deudores por venta | 9 · 1.02.01.00 Deudores por venta | — |

- En el plan de cuentas (`CUENTAS`) no existe una cuenta "Débitos automáticos" ni una cuenta puente para cobros de tarjeta.
- Las cuentas de fondos 13, 14 y 19 **solo se usan en el circuito de débitos** (tipos 12, 13, 15, 18, 21, 22, 23): cambiarles la cuenta contable no afecta otros cobros. Los cupones de caja usan los fondos 7 y 8.
- `CUENTAS_TIPOS_COMPROBANTES` del tipo 18 tiene Debe/Haber invertidos (13 D / 19 H), pero no interviene: los recibos individuales reales usan D 19 / H 4.

### B. Dos errores de carga que dejan saldo en la cuenta puente

Saldo de la cuenta puente 19: **545.253,97 acreedor** = 352.840 (B1) + 192.413,97 (B2). Corregidos
ambos, queda en 0.

| # | Fecha | Movimientos | Qué pasó | Efecto |
|---|---|---|---|---|
| B1 | 12/05/2026 (emisión 13, Visa del 09/05) | `COD_MOVIMIENTO_FONDO` 926 a 935 (10 clientes: 248, 270, 325, 311, 351, 313, 473, 480, 468, 506) + 936 (global, 176.420) | Los 10 recibos individuales se generaron con el tipo **global 21** en vez del individual 18 | DA Visa con 176.420 de más; puente con 352.840 sin cancelar; **Deudores por venta sin descontar a esos 10 clientes** |
| B2 | 21/05/2026 | 1272 (149.303,12) y 1273 (43.110,85) | Acreditación MACRO CLIC imputada contra la cuenta puente 19 en vez de contra DA Visa 13 | DA Visa sin depurar 192.413,97; puente con saldo |

- El 23/07 pasó lo mismo que en B2 (2077, 2078), pero lo revirtieron (2080, 2081) y lo volvieron a cargar bien (2082, 2083): el usuario conoce el esquema.
- DA Visa (fondo 13) tiene hoy 1.601.485 pendientes; corregidos B1 y B2, quedarían 1.232.651,03.
- El puente Master cuadra (global 386.192 = individuales 386.192).

### No verificado

- Asientos contables reales: en trelew-test casi nada tiene asiento (1 de 20 globales Visa, 0 de 9 Master, 6 de 86 individuales Visa). Es probable que la copia no tenga el pase que vio el cliente.
- Si las cuotas de los 10 clientes de B1 figuran pagas o pendientes en su cuenta corriente.
- Por qué B1 salió con el tipo 21 (error de operación en la imputación o configuración). Solo pasó en ese lote.
- Que B1 y B2 estén igual en la base real del cliente.
- Adjuntos del ticket (3 imágenes del cliente, 1 de la nota de Franco) y qué revisó Sebastián.
- Mayor de Cuentas de Fondos (WEB, fuera de `JK3-ADA/Forms/`).

## Alternativas

| # | Alternativa | Resuelve | Riesgo | Afecta |
|---|---|---|---|---|
| 1 | Lo pedido: reconfigurar los tipos de comprobante | Nada: ya están como el cliente describe | Romper la imputación de Fondos que sí está bien | Todo el circuito de débitos |
| 2 | **Recomendada — sin desarrollo**: (A) el contador define las cuentas contables de DA Visa, DA Master y puente; se vinculan a los fondos 13, 14 y 19 y se regenera el pasaje contable desde la fecha que indique. (B) soporte corrige B1 y B2 | Lo que el cliente ve en contabilidad y el saldo del puente | Bajo: los fondos 13/14/19 solo se usan en débitos; B1 toca el saldo de 10 clientes | Pasajes contables de esas 3 cuentas; cuenta corriente de 10 clientes |
| 3 | Prevención opcional (configuración): que la acreditación MACRO CLIC no admita la cuenta puente 19 | Evita que se repita B2 | Bajo | Usuarios que cargan acreditaciones |
| 4 | Aparte, interno: corregir filtros/impresión del Mayor de Cuentas de Fondos (WEB) | Que puedan ver y depurar los saldos desde Fondos | Bajo; fuera de este repo | Usuarios del mayor de fondos |

## Mensaje al cliente

> Hola Julieta, entendemos que lo que necesitan es que, en la contabilidad, los débitos automáticos
> queden en su propia cuenta con el saldo pendiente de cobro a la tarjeta, que la cuenta puente de
> cobros de tarjeta se cancele entre el comprobante global y el individual, y poder depurar ese saldo
> cuando la tarjeta paga.
>
> Revisamos la configuración: los comprobantes global e individual registran tal cual lo describiste.
> Lo que hace que en contabilidad "vayan a cualquier cuenta" es a qué cuenta contable está asociada
> cada cuenta de fondos:
> - "Débito Automático Visa" y "Débito Automático Mastercard" van a "Tarjeta Visa Crédito a cobrar" y
>   "Tarjeta Mastercard a cobrar", las mismas que usan los cupones de tarjeta cobrados en caja.
> - "Cobro de Tarjetas" va a "Comisiones de tarjetas", que es una cuenta de gasto.
>
> Se corrige sin desarrollo, ajustando ese vínculo. Además encontramos dos cargas que dejan saldo en
> la cuenta "Cobro de Tarjetas":
> - En la imputación del débito Visa del 12/05, los recibos de 10 clientes se generaron como recibo
>   global en vez de individual, así que a esos clientes no se les descontó la deuda.
> - La acreditación de la tarjeta del 21/05 se imputó contra "Cobro de Tarjetas" en vez de contra
>   "Débito Automático Visa".
>
> Para avanzar necesitamos que nos confirmes:
> 1. ¿Quieren cuentas contables nuevas para "Débitos automáticos Visa", "Débitos automáticos Master" y
>    para la cuenta puente "Cobros de tarjeta", o prefieren usar cuentas que ya existan? (Si son
>    nuevas, ¿con qué código y nombre las da de alta el contador?)
> 2. Los asientos ya pasados a contabilidad, ¿los regeneramos desde qué fecha?
> 3. ¿Nos autorizan a corregir las dos cargas del 12/05 y del 21/05?

## Pendiente

- Publicar el mensaje en el ticket, después de revisarlo — Roberto.
- Respuesta del cliente: cuentas contables, fecha de regeneración, autorización para corregir B1 y B2 — cliente / contador.
- Constatar B1 y B2 en la base real y el estado de las cuotas de los 10 clientes de B1 — Roberto.
- Ver los adjuntos del ticket y confirmar con Sebastián qué revisó — Roberto.
- Mayor de Cuentas de Fondos (WEB): seguirlo por separado.
