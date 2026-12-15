# Informe de actividades — Contabilidad — Desarrollo Urbano de Tepic

06/12/2026 · Lic. Andrés Peláez

**Para:** Contadora Ana Patricia, encargada del área contable. **Período:** 22 al 28 de noviembre de 2026. Complementa el informe gerencial del mismo período: la numeración de los ítems es la misma.

## Resumen

En la semana el reporte de ISR quedó alineado con el archivo depurado de Intelisis: folio fiscal por producto, estatus de otorgamiento al corte, fechas de baja por contrato y las columnas de producto y agrupación. En el recupero de IVA se cerró la diferencia de $636.12 de septiembre con el mayor y quedó un listado de control mensual. En contabilidad se registraron 19 asientos de ajuste por las notas de crédito reemitidas en 2026 y se agregó un listado que integra el saldo de Clientes Contado. Quedan varias revisiones a cargo del área, detalladas al final.

## Detalle por ítem

### 1.1 ISR: folio fiscal por producto

**Situación anterior:** con el archivo "Depurado" de Intelisis, el folio fiscal coincidía solo en 14,072 de 21,363 renglones. El reporte repetía en todos los productos de una propuesta el folio de su primera venta. En 512 propuestas informaba el folio de la venta de contado de $1.

**Qué cambió:**

- Cada producto toma el folio de la factura de su artículo. Se considera equivalente ATAU-5000 = ATAU-4820.
- Se incluyen 4 contratos de contado de $1 que son el segundo producto de una venta: MA8796, MA8824, BR4273 y BR4737.

**Impacto en datos:**

| Concepto | Antes | Después |
| --- | ---: | ---: |
| Renglones con el mismo folio que Intelisis | 14,072 | 21,363 |
| Folios repetidos entre contratos | 6,407 | 0 |
| Renglones del reporte al 31/12/2025 | 21,363 | 21,367 |

Los importes no cambian.

**Referencia:** Tarea 6904, Ticket 72215. En producción desde el 23/11/2026.

### 1.2 ISR: estatus de otorgamiento al corte

**Situación anterior:** el área informó diferencias con Intelisis:

| Concepto | Diferencia informada |
| --- | ---: |
| Saldo | −$399,437.05 |
| Devolución sin IVA | $37,902.29 |
| Cancelación | $402,213.05 y $22,110.09 |

El estatus de otorgamiento no se había comparado nunca. El reporte informaba el estatus del día de la consulta, no el del 31/12/2025.

**Análisis:** cruzamos los 21,367 renglones por folio.

- Todas las diferencias de importe son de la situación C (7 contratos, 9 renglones), que se resolvió con la opción B que eligió el área el 21/11. La diferencia de devolución corresponde entera al contrato MA8506.
- Hay 14 pares de PVA con el saldo cruzado entre sus dos productos, que en conjunto suman 0.
- El otorgamiento difería en 291 renglones.

**Qué cambió:**

- Un contrato cancelado con baja hasta la fecha del reporte sale "Otorgado".
- Si su primer servicio es posterior a esa fecha, sale "No Otorgado".
- Por criterio de IT del 26/11, los contratos CEN6084, CEN6364 y CEN7134 pasaron a "No Otorgado", como en Intelisis, porque no tienen ningún servicio cargado.

**Impacto en datos:**

- Las diferencias de otorgamiento bajaron de 291 a 44 con el cálculo al corte, y a 40 con la corrección de esos 3 contratos (4 renglones). IT aceptó las 40.
- Los importes no cambian.

**A tener en cuenta:** tomamos como "Otorgado" a todo contrato cancelado. Es un criterio nuestro del 24/11; si el área ve otro, lo ajustamos.

**Referencia:** Tareas 6937 y 6982, Ticket 72215. En producción desde el 25/11/2026 (cálculo) y el 27/11/2026 (3 contratos).

### 1.3 ISR: fecha de baja por contrato

**Situación anterior:** en una propuesta migrada con varios productos, la cancelación de uno daba de baja a todos. Por ejemplo, en la propuesta 98128, los contratos vigentes 119846 y 119847 salían con la baja del 119848 (11/04/2022).

**Qué cambió:** cada contrato toma la última cancelación concluida de su propio producto. El alcance estimado es de 252 contratos vigentes, de 213 propuestas, que dejan de salir dados de baja.

**Impacto en datos:** había 457 contratos cancelados con la fecha 01/01/1900, una fecha inválida que dejó la migración. Los corregimos así:

- 205 tomaron la fecha de cancelación de Intelisis.
- 252 quedaron con la fecha 31/07/2016.
- Todos quedaron con el motivo de baja 4.

El ISR de 2025 no cambia: 21,367 renglones, con los mismos saldos y cancelaciones. Hay respaldo para volver atrás.

**A tener en cuenta:** la fecha 31/07/2016 para los contratos sin fecha en Intelisis es un criterio nuestro. Si el área prefiere otra, la cambiamos.

**Referencia:** Tarea 7008, Ticket 72215. En producción desde el 27/11/2026.

### 1.4 ISR: tipo de contrato, categoría y cesiones

**Situación anterior:**

- "Tipo de contrato" y "Categoría" mostraban el tipo de propuesta y el tipo de cliente, no el producto y su agrupación, como el archivo de Intelisis.
- Las cesiones de derechos registradas en JakeMate (216 trámites sobre 213 contratos, todos de 2026) no aparecían en el reporte.

**Qué cambió:**

- "Tipo de contrato" muestra los productos de la factura y "Categoría", sus agrupaciones. Si hay varios, se muestran juntos.
- Para una cesión registrada hasta la fecha del reporte, se muestran el nuevo titular y la fecha, y el contrato sale "Otorgado".

**Impacto en datos:**

- De los 21,382 renglones de Intelisis, 20,565 coinciden exactamente. Los 817 restantes son ATAU-5000 contra ATAU-4820, con la misma agrupación.
- Al 31/12/2025, el reporte no cambia.
- Al 30/11/2026, 20 contratos muestran la cesión: 10 estaban en "No Otorgado", 8 en "Parcialmente Otorgado" y 2 ya eran "Otorgado". Las filas (23,764) y los importes no cambian.

**A tener en cuenta:** la columna de cesión sale vacía al 31/12/2025, aunque el archivo de Intelisis tiene 86 renglones con cesiones migradas. Lo tenemos anotado para revisarlo.

**Referencia:** Tareas 7014 y 7016, Ticket 72215. En producción desde el 27/11/2026.

### 1.5 ISR: ventas de contado de 2026

**Situación anterior:** el reporte de enero de 2026 incluía 20 ventas de contado. La regla que excluye el contado solo se aplicaba a las ventas migradas.

**Qué cambió:** la regla vale para todas las ventas.

**Impacto en datos:**

- En enero de 2026, el reporte pasó de 21,621 a 21,601 renglones.
- En todo 2026 dejan de salir 165 contratos de contado.
- El reporte de 2025 no cambia.

**Referencia:** Tarea 6951, Ticket 72215. En producción desde el 25/11/2026.

### 2.1 Recupero de IVA: correcciones del reporte

**Situación anterior:**

- El plazo en meses salía en 0 en los créditos migrados, como los de los contratos 124848 y 129132, porque se tomaba de la factura de migración.
- Las facturas de criptas migradas de Intelisis tenían el IVA discriminado aunque el artículo es exento: 26,270 facturas hasta 2025, con $57,184,571.73 de IVA inexistente. Ese IVA aparecía en el recupero cada vez que se cobraba una cuota.
- Un traslado de anticipo que salda dos grupos de cuotas se repartía dos veces: $636 más $87.72 de IVA.

**Qué cambió:**

- El plazo sale de la condición de venta del crédito; en los punitorios es 0, como definió el área el 23/11.
- El traslado se reparte una sola vez, por grupo.

**Impacto en datos:**

- Asignamos a 427 créditos migrados la condición de venta de Intelisis, con la tabla que aportó IT:

  | Condición de venta | Créditos |
  | --- | ---: |
  | 68 | 349 |
  | 166 | 46 |
  | 189 | 24 |
  | 294 | 5 |
  | 293 | 2 |
  | 292 | 1 |

  En septiembre, las filas de créditos con plazo 0 bajaron de 24 a 8.
- Corregimos solo las facturas de criptas con saldo pendiente: 11 facturas, con $44,862.89 de IVA quitado de los renglones y el total sin cambio ($300,462.15). En septiembre, el IVA del reporte bajó $124.14.
- Hay respaldo de las dos correcciones.

**A tener en cuenta:**

- Los 349 créditos que pasaron a la condición 68 se informan ahora en CTA CTE CONTADO.
- Las facturas de criptas sin saldo (24,472 de contado y 1,787 de créditos cancelados o concluidos) conservan el IVA migrado, como se avisó al área el 24/11.
- Las 8 facturas de criptas de 2026 (IVA de $4,780.13) no se tocaron. Es un criterio nuestro; si el área prefiere corregirlas, lo hacemos.
- Quedan 1,154 créditos sin condición de venta; la lista se entregó a IT el 24/11.

**Cómo verificarlo:** en el reporte de recupero de IVA, los contratos 124848 y 129132 tienen que mostrar un plazo de 12 meses.

**Referencia:** Tareas 5963 y 6958. En producción desde el 23, 24 y 26/11/2026.

### 2.2 Recupero de IVA: control contra el mayor

**Situación anterior:** la conciliación del recupero de IVA contra el mayor se hacía a mano. Quedaba sin explicar una diferencia de $636.12 en septiembre.

**Qué cambió:** hay un listado nuevo en el exportador de Excel, "Control Recupero de IVA vs Mayor". Cruza el reporte contra las cuentas Clientes Contado e IVA Trasladado y muestra solo las diferencias. Las notas de crédito de contado que se anulan con su factura de servicio se marcan como compensadas. Con septiembre tarda unos 4 minutos.

**Impacto en datos** (septiembre de 2026):

| Cuenta | Antes | Después |
| --- | ---: | ---: |
| Clientes Contado | $636.12 | $0.12 |
| IVA Trasladado | $1,934.57 | $1,846.85 |

La diferencia en IVA Trasladado responde a estas causas:

| Causa | Importe | Qué falta |
| --- | ---: | --- |
| Notas de crédito de la serie G-0001 | $1,157.39 | Se corrige en un pedido aparte, sobre los asientos |
| Asiento de factura hija con IVA de una cuota no cobrada | −$257.20 | Se corrige en un pedido aparte, sobre los asientos |
| Diferencia de período, esperada | $824.83 | Nada |
| Cobros sin factura hija | $124.15 | A revisar |
| Línea de tasa 0% | −$0.39 | A definir |
| Redondeos | — | Nada |

**Referencia:** Tareas 5963 y 6958. En producción desde el 25 y 26/11/2026.

### 3.1 DIOT: comprobantes no deducibles

**Situación anterior:** renglones de comprobantes de tipos no deducibles se habían cargado con todo el importe en no gravado, sin el IVA del artículo.

**Qué cambió e impacto en datos:**

- Corregimos 48 comprobantes de enero a noviembre según la planilla "Correccion Articulos No Deducibles": 46 quedaron exactos y 2 (8766 y 17619) con una diferencia de redondeo. El total y el asiento de cada comprobante no cambian.
- La corrección automática desde el 01/10 ajustó 17 renglones de 15 comprobantes, por $8,330.90:
  - 13 renglones pasaron al 16%, por $7,797.90;
  - 4 renglones pasaron a no gravado, por $533.00.
- A los proveedores 13040, 13491 y 13492 se les asoció su alícuota de IVA.
- Pasamos a tasa 0% el artículo CAFE-1054 en 2 renglones, de los proveedores 12249 y 12334.
- Hay respaldo de todas las correcciones.

**A tener en cuenta:** la corrección abarca meses cuya DIOT puede estar ya presentada. Conviene revisar si alguna requiere una declaración complementaria.

**Pendiente:** 21 comprobantes de la planilla quedaron sin corregir. Entre ellos hay 8 marcados "A CONFIRMAR", el 8806 y el 19127 en revisión, el 8771 por el tipo de comprobante y el 22562 por el total.

**Referencia:** Ticket 73822, Tarea 6938. En producción desde el 24/11/2026.

### 3.2 Herramienta de corrección de IVA de comprobantes

**Qué cambió:** la pantalla "Reclasificar artículos de comprobantes de proveedores" corrige el IVA de comprobantes ya cargados según la configuración actual del artículo:

- Primero muestra una vista previa por renglón y se aplica a los renglones elegidos.
- Guarda un historial con opción de deshacer.
- No cambia el total, las retenciones ni el asiento.
- El artículo se elige por código y descripción.

Queda para el perfil de IT.

**Referencia:** Tarea 6953, Ticket 73822. Terminado; llega con la próxima actualización del sistema.

### 3.3 Cambio de artículo en comprobantes contabilizados

**Qué cambió:** en Modificar Comprobantes de Proveedores, sobre un comprobante ya contabilizado:

- Se puede cambiar un artículo exento por uno de tasa 0%, y al revés, si la cuenta es la misma.
- En los tipos con IVA no computable, se admite cualquier artículo de la misma cuenta. El desglose de IVA se recalcula sin cambiar el total, las cuotas ni el asiento.

**A tener en cuenta:** el cambio entre exento y tasa 0% solo se puede probar con la configuración de Tepic. Lo vamos a verificar cuando llegue a producción.

**Referencia:** Tarea 6935. Terminado; llega con la próxima actualización del sistema.

### 3.4 Cambio de tipo de comprobante de proveedor

**Situación anterior:** en Modificar Comprobantes de Proveedores, el sistema decía "Proceso realizado exitosamente", pero el comprobante seguía con el tipo anterior. Se detectó con el comprobante 0-0000-BE59DF40 de GRUPO OCTANO ($142.00), que siguió como "Factura Cajas Chicas".

**Qué cambió:** el cambio de tipo se graba. Si la validación lo rechaza (por ejemplo, porque el proveedor ya tiene ese número con ese tipo), no se guarda nada y el sistema muestra el motivo.

**Cómo verificarlo:** el 23/11 cambiamos en producción el comprobante 0-0000-00078989 de TIENDAS SORIANA de "Factura Cajas Chicas" a "Factura Cajas Chicas No Deducible".

**A tener en cuenta:**

- El comprobante de GRUPO OCTANO sigue con el tipo anterior; el área ya puede cambiarlo desde la pantalla.
- Si a algún usuario no le graba el cambio, tiene que borrar la caché del navegador.

**Referencia:** Tarea 6898. En producción desde el 23/11/2026.

### 3.6 Proveedor no identificado

**Qué cambió:** la pantalla "Cambio de proveedor no identificado" lista los saldos a favor del "Proveedor no identificado" y permite pasarlos al proveedor real:

- Por cada saldo genera un movimiento: debe al proveedor real y haber al no identificado, en la misma cuenta de anticipo.
- El movimiento sale con el tipo y la serie del pago original ("Anticipo a Proveedores").
- El saldo del no identificado queda en 0 y el proveedor real recibe el anticipo.

Además, revertir una devolución de saldos a favor ahora devuelve el saldo correctamente. El sistema no permite revertir una reasignación cuyo anticipo ya se aplicó, ni un pago cuyo saldo ya se devolvió o se reasignó.

**Pendiente del área:** dar de alta el proveedor "PROVEEDOR NO IDENTIFICADO", que está pendiente desde el informe anterior. Después, validar el circuito: contabilización, imputación y reversión.

**Referencia:** Ticket 75494, Tarea 6895. Terminado; llega con la próxima actualización del sistema.

### 4.1 Asientos de ajuste de notas de crédito

**Situación anterior:** el mayor de 2026 seguía con los asientos de las notas de crédito originales. Eran las notas por descuento emitidas con el importe doble (reemitidas el 19/10) y las notas por descuento sin prorrateo (ítem 4.2).

**Qué cambió:** registramos 19 asientos de ajuste de tipo Diario, con fecha del último día de cada mes y con centros de costo:

| Concepto | Asientos | Período | Importe |
| --- | ---: | --- | ---: |
| Notas con importe doble | 8 | Enero a agosto de 2026 | $737,041.26 |
| Notas de descuento sin prorrateo | 11 | Enero a noviembre de 2026 | $237,134.36 |

Del primer importe, $732,500.08 corresponden a Clientes Contado. Los asientos coinciden con el Excel de cada período y los controles de antes y después no muestran diferencias. El recupero de IVA no se ve afectado.

**A tener en cuenta:** esas notas de crédito no se tienen que regenerar ni volver a pasar a contabilidad, porque el ajuste quedaría contado dos veces.

**Pendientes del área:**

- Revisar los casos que van a la cuenta 3974: N-0001-00005591, N-0002-00000679 y N-0000-00000259.
- Revisar las cuentas que entran (543, 570, 573 y 548) y las que salen (50, 249, 1313/1316 y 812/818).
- Revisar el exceso de $2,775.26 en Clientes Contado, repartido en 9 asientos.
- Definir qué hacer con la nota N-0002-00002967.

El área puede editar los asientos que correspondan.

**Referencia:** Tareas 7013 y 6957, Ticket 72215. En producción desde el 27/11/2026.

### 4.2 Refacturación de notas de crédito por descuento

**Situación anterior:** hasta el 12/11, las notas de crédito por descuento cargaban todo el descuento en el primer producto de la factura, sin prorratear. Caso testigo: la nota N-0001-00006499.

**Qué cambió:** el 26/11 refacturamos por sustitución las 1,782 notas afectadas. Se emitió una nota nueva con el descuento prorrateado y se canceló la original con el motivo 01. Por ejemplo, la N-0001-00006499 pasó a ser la N-0001-00006775.

**Impacto en datos:**

- De las 1,782 notas, 1,759 tenían mal el reparto y 23 tenían mal el IVA.
- Los totales no cambian: $663,462.85.
- El IVA de las 23 notas bajó de $537.52 a $279.22.
- El ajuste contable, de $237,134.36, está incluido en el ítem 4.1.

**A tener en cuenta:**

- Al 27/11 había 253 notas nuevas timbradas y 128 cancelaciones procesadas. El timbrado terminó el 01/12/2026; lo detallaremos en el próximo informe.
- Hay 8 notas con importe doble de agosto que no estaban en el universo del ítem 4.1. Solo la N-0001-00003828 tiene $36,541.44 de más. Las tratamos en una tarea aparte.

**Referencia:** Tarea 6979, Ticket 72215. En curso.

### 4.3 Notas de crédito rechazadas al timbrar

**Situación anterior:** el lote de notas de crédito reemitidas el 25/11 fue rechazado por el servicio de timbrado (errores CFDI40119 y CFDI40221), porque tenía importes de IVA con tres decimales.

**Qué cambió:** corregimos las alícuotas de las 1,743 notas (3,695 renglones de IVA), con respaldo previo.

**Pendiente:** reintentar el timbrado de las 1,743 notas. No tenemos registro de que ya se haya hecho.

**Referencia:** Tarea 6957. En curso.

### 4.4 Traslados de anticipos duplicados

**Situación anterior:** algunos anticipos se habían trasladado más de una vez, o por más del importe del recibo. Caso testigo: el anticipo A-H001-00032420, con tres traslados. Eso inflaba la cuenta de enganches y el recupero de IVA tomaba el traslado equivocado.

**Qué cambió:** corregimos los movimientos de fondos, sin tocar asientos:

- Desvinculamos los duplicados.
- Partimos los excesos.
- Reapuntamos 33 cuotas.

Además preparamos el listado contable, con un asiento de ajuste por mes.

**Impacto en datos:**

| Concepto | Casos | Importe |
| --- | ---: | ---: |
| Traslados duplicados | 5 | $120,230.01 |
| Traslados por más del recibo | 6 | $87,700.00 |
| **Total del ajuste** | **11** | **$207,930.01** |

El ajuste abarca 6 meses: debe a Clientes Contado y haber a Enganches. Quedan 9 casos que requieren revisión manual y no se tocaron. Hay respaldo para volver atrás.

**Pendiente del área:** registrar los asientos de ajuste del listado.

**Referencia:** Tarea 6933. Datos corregidos en producción el 24/11/2026. La corrección de la causa llega con la próxima actualización del sistema.

### 4.5 Integración del saldo de Clientes Contado

**Situación anterior:** el saldo de la cuenta 1.1.06.004.001 CLIENTES CONTADO no se podía explicar contrato por contrato, y el cruce con el Excel modelo se hacía a mano.

**Qué cambió:** hay un listado nuevo en el exportador de Excel, "Integración Saldo Clientes Contado". Muestra:

- las líneas del control contable de esa cuenta;
- el saldo anterior y el final de cada crédito;
- los datos de cartera.

Un cobro que paga varios créditos se abre en una fila por crédito.

**Cómo verificarlo:** con junio de 2026, el listado devolvió 11,018 filas en unos 10 segundos. El debe ($17,479,363.66) y el haber ($14,989,974.13) son iguales a los del informe de referencia.

**A tener en cuenta:** el criterio para el saldo de las notas de crédito lo definimos nosotros. Si al usarlo el área ve otro criterio, lo ajustamos.

**Pendiente del área:** usar el listado durante el mes y avisarnos qué ajustes necesita.

**Referencia:** Tarea 7006, Ticket 72183. En producción desde el 27/11/2026.

### 5.1 Contratos sin estado al cargar inhumaciones

**Situación anterior:** al cargar una inhumación, el contrato quedaba sin estado y desaparecía de los reportes. Así salieron del ISR los contratos 114561, 117095 y 133725, inhumados el 24 y el 25/11.

**Qué cambió:** completamos la configuración que faltaba. El contrato queda "Parcialmente Otorgado" al cargar la inhumación.

**Impacto en datos:**

- Corregimos 191 contratos: 189 pasaron a "Parcialmente Otorgado" y 2 a "Otorgado". Hay respaldo para volver atrás.
- En el ISR de 2026 reaparecen 5 contratos con crédito.

**Referencia:** Tarea 6951. En producción desde el 25/11/2026.

## Decisiones tomadas en conjunto

| Fecha | Tema | Decisión | Quién la tomó |
| --- | --- | --- | --- |
| 23/11/2026 | Recupero de IVA (2.1) | En los punitorios, el plazo en meses es 0 | Contabilidad |
| 24/11/2026 | Recupero de IVA (2.1) | La condición de venta de los créditos migrados se toma de la tabla de Intelisis | IT (aportó la tabla) |
| 25/11/2026 | Recupero de IVA (2.2) | Una nota de crédito por cancelación o promoción no baja el IVA: el reporte está bien y el asiento no | Contabilidad |
| 25/11/2026 | Control contra el mayor (2.2) | Excel de septiembre validado | Contabilidad |
| 26/11/2026 | Control contra el mayor (2.2) | La diferencia restante responde a las causas identificadas | Contabilidad |
| 26/11/2026 | ISR, otorgamiento (1.2) | CEN6084, CEN6364 y CEN7134 quedan "No Otorgado", como en Intelisis; en el resto de las diferencias vale JakeMate | IT |

## Pendientes y consultas abiertas

| Pendiente | Ítem | Por qué importa | Abierto desde |
| --- | --- | --- | --- |
| Alta del proveedor "PROVEEDOR NO IDENTIFICADO" y validación del circuito | 3.6 | Sin el alta, la pantalla no se puede usar | 16 al 21/11 |
| Indicar otros proveedores de tasa 0% | 3.1 | Para corregirlos en la DIOT con el mismo criterio | 16 al 21/11 |
| Saldo del ISR: ¿los pagos de enero de 2026 bajan el saldo de 2025 y las cancelaciones de enero no? (consultado el 21/11 y reformulado el 24/11) | ISR | Define el saldo al corte y el descuento de ajustes de 2025 en abonos de 2026 | 16 al 21/11 |
| Caso 6 del ISR: 10 locales que JakeMate da como "Parcialmente Otorgado" e Intelisis como "Otorgado". IT dio por buena la versión de JakeMate; falta la opinión del área | 1.2 | Cierra las diferencias de otorgamiento | 22 al 28/11 |
| Aceptar 3 pares de PVA con el saldo cruzado (PVA2486, PVA2511 y PVA2560) | 1.2 | Cierra las diferencias de saldo | 22 al 28/11 |
| Confirmar los criterios que aplicamos: cancelado = "Otorgado" (1.2), fecha 31/07/2016 (1.3), facturas de criptas de 2026 sin tocar (2.1) y saldo de notas de crédito en Clientes Contado (4.5) | Varios | Los definimos nosotros; el área puede preferir otros | 22 al 28/11 |
| Verificar el plazo de 12 meses de los contratos 124848 y 129132 | 2.1 | Confirma la corrección del plazo | 22 al 28/11 |
| Revisar los 21 comprobantes de la planilla sin corregir | 3.1 | Completa la corrección de no deducibles | 22 al 28/11 |
| Revisar los asientos de ajuste de notas de crédito (cuenta 3974, cuentas que entran y salen, exceso de $2,775.26) | 4.1 | El mayor de 2026 queda conciliado | 22 al 28/11 |
| Registrar los asientos de ajuste de traslados de anticipos | 4.4 | Hasta entonces, la cuenta de enganches sigue inflada en el mayor | 22 al 28/11 |
| Validar el listado de Clientes Contado durante el mes | 4.5 | Los ajustes que pida el área se hacen en un pedido nuevo | 22 al 28/11 |
| Reintentar el timbrado de las 1,743 notas de crédito | 4.3 | Hasta timbrarse, las notas no son válidas fiscalmente | 22 al 28/11 |
