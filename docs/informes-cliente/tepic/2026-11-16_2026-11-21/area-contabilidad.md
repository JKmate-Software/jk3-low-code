# Informe de actividades — Contabilidad — Desarrollo Urbano de Tepic

22/11/2026 · Lic. Andrés Peláez

**Para:** Contadora Ana Patricia, encargada del área contable. **Período:** 16 al 21 de noviembre de 2026. Complementa el informe gerencial del mismo período: la numeración de los ítems es la misma.

## Resumen

El reporte de ISR 2025 coincide con el archivo de Intelisis en los 14,585 contratos. En importes quedan 24 diferencias, todas explicadas y aceptadas con los criterios que definió el área. La DIOT separa la tasa 0%, lo exento y lo no objeto de IVA, excluye los conceptos que no se informan y trata aparte las facturas de construcción. Los comprobantes de proveedores ya cargados se pueden reclasificar (dividir un renglón o cambiar el artículo) sin anularlos y sin tocar la contabilidad.

## Detalle por ítem

### 1.1 DIOT: tasa 0%, exento y no objeto de IVA

**Situación anterior:** todo lo que no llevaba IVA salía en la columna 50 (exento). El sistema no distinguía la tasa 0% del exento: por ejemplo, las facturas de agua y café se cargaban como exentas.

**Qué cambió:** el reparto sigue la regla que definió el área el 16/11/2026:

- Los proveedores con categoría de IVA "No responsable" son no objeto de IVA y van a la columna 52.
- En el resto, cada artículo se informa según su configuración: 16%, tasa 0% (alícuota "IVA 0%", columna 51) o exento (columna 50).

Una primera versión mandaba a la columna 52 el importe no gravado de cada renglón. Incluía consumos de proveedores que sí liquidan IVA (OXXO, gasolineras, Facebook), se descartó por indicación del área y quedó corregida.

**Impacto en datos:** se corrigieron los renglones de los artículos CAFE-0899 y CAFE-0909, que ya tenían la alícuota de 0%. Para el resto preparamos una herramienta que deja un proveedor completo a tasa 0%: sus artículos y sus comprobantes desde la fecha que se indique. Ya se corrió para Embotelladora del Nayar: 11 artículos y 202 renglones de 103 comprobantes, desde el 30/09/2026.

**Cómo verificarlo:** en el borrador de la DIOT, la columna de tipo de IVA muestra "IVA TASA 0%" o "EXENTO" en cada renglón sin IVA.

**A tener en cuenta:** las compras nuevas de un artículo se cargan según la configuración de ese artículo. Un artículo de tasa 0% configurado como exento seguirá saliendo en la columna 50 hasta que se corrija.

### 1.2 DIOT: conceptos que no se informan

**Situación anterior:** los renglones de IEPS (COMB-0003 Combustibles IEPS e IMP-0009 IEPS varios) se informaban como exentos. En octubre de 2026 fueron 132 renglones de 7 proveedores, con una base de $4,713.88.

**Qué cambió:** los artículos tienen una marca nueva, "Omitir en DIOT". Los marcados no se informan en la DIOT. El borrador los sigue mostrando para control, con el tipo de IVA vacío para que no parezca que van a alguna columna.

**Impacto en datos:** COMB-0003 e IMP-0009 quedaron marcados.

**A tener en cuenta:** la casilla para marcar artículos desde la pantalla de Artículos llega con la próxima actualización (alrededor del 01/12/2026). Hasta entonces, si hace falta marcar otro artículo, lo hacemos nosotros a pedido.

### 1.3 DIOT: facturas de construcción

**Situación anterior:** las facturas de construcción se cargaban como "Factura Compras" o "Factura Gastos", con todo el total como exento o no gravado. La DIOT no las informaba como construcción.

**Qué cambió:**

- **Tipo nuevo:** "Factura Construccion", con el asiento de compras no deducibles (neteado, sin cuenta de IVA).
- **Marca en el tipo de comprobante:** "Construcción (DIOT)".
- **En la DIOT:** el neto suma en la columna 12, junto con el resto de las compras al 16% del proveedor, y el IVA va a la columna 38. La columna 12 reemplaza a la 16, que se usó al principio, a pedido de ustedes del 18/11/2026.

**Impacto en datos:**

- **Facturas:** de las 118 de la planilla del área (enero a noviembre de 2026, 6 proveedores), 110 pasaron al tipo nuevo con el IVA discriminado (11 eran Factura Compras y 99 Factura Gastos). Las otras 8 ya estaban bien.
- **Configuración de IVA de conceptos, según la planilla:** CPRO-0002 (pasto) pasa del 16% al 0%, CPRO-0003 (tierra negra) del 0% al 16%, y CPRO-0004 (construcción de criptas) vuelve al 16%.

**A tener en cuenta:** desde ahora, al cargar una factura de construcción hay que elegir el tipo "Factura Construccion".

### 1.4 IVA no computable en traslados y asientos

**Situación anterior:** cualquier factura a crédito con IVA aparecía, al pagarse, como pendiente en "Traslados IVA compras", aunque su asiento no tuviera cuenta de IVA. Además, en la factura 0-0000-00009999 (Factura Gastos No Deducible), la retención de ISR RESICO quedó sumada al gasto.

**Qué cambió:**

- **Marca nueva:** los tipos de comprobante tienen la marca "IVA no computable", que se ve en la pantalla de tipos de comprobantes.
- **Traslado de IVA:** los comprobantes con esta marca no aparecen en el traslado.
- **Asiento:** el IVA de cada renglón se suma al gasto y las retenciones van a su propia cuenta.

**A tener en cuenta:** los tipos sin la marca no cambian en nada.

### 2.1 ISR: conciliación de contratos con Intelisis

**Situación anterior:** el reporte de ISR de JakeMate al 31/12/2025 no coincidía con el archivo "ISR INTELSIS AL 31 DIC 2025", que es la referencia. En la primera corrida había 27 contratos que estaban solo en el Excel y 783 solo en JakeMate.

**Qué cambió:** en 4 corridas los dos lados quedaron con los mismos 14,585 contratos. Se aplicaron los criterios de exclusión que definió Contabilidad:

- Necesidad Inmediata queda excluida, salvo las propuestas 121641, 122710, 122913, 124303 y 126413.
- Quedan fuera las 8 propuestas que Intelisis omitió: 94493, 95277, 95504, 99451, 104314, 107243, 115412 y 116913.

**Impacto en datos:** correcciones puntuales de estado de contratos y de condición de venta de ventas migradas, con respaldo del estado anterior.

### 2.2 ISR: conciliación de importes con Intelisis

**Situación anterior:** con los contratos alineados, 13,037 contratos tenían al menos un importe distinto (abonos, bonificaciones, cancelaciones, devoluciones, saldo o IVA).

**Qué cambió:** en 11 corridas más quedaron 24 contratos con diferencias, todas explicadas y aceptadas. La tabla del anexo muestra cómo bajaron. Las causas que encontramos y resolvimos:

| Causa | Qué pasaba | Cómo se resolvió |
| --- | --- | --- |
| Cancelaciones y devoluciones migradas | Los importes migrados de Intelisis estaban en otra escala y se tomaba un solo artículo por contrato | Se leen en la escala correcta y por artículo |
| Abonos netos de bonificación | Intelisis informa los abonos netos de bonificación, y 5,459 cuotas migradas tenían el importe inflado | Corrección de esas cuotas (-$5,133,121.16) y abonos netos |
| Abonos asignados a otro año | JakeMate asignaba el abono por fecha de rendición e Intelisis por la fecha del movimiento | Los abonos migrados se toman de los cobros de Intelisis |
| Bonificaciones | El año de la bonificación no coincidía | Se toma la fecha de la nota de crédito de Intelisis |
| Saldo | El Excel calculó el saldo a mediados de enero de 2026, no al 31/12/2025 | Saldo al corte, más ajustes del ejercicio 2025 para igualar el Excel |
| Filas sin pareja | 15 filas repetidas en el Excel (dos CFDI de la misma venta) y 4 filas de $1 | Emparejamiento corregido; las repetidas se aceptan como error del Excel |

**Diferencias aceptadas (24 contratos):** 15 filas repetidas del Excel, 7 contratos cancelados en JakeMate en enero de 2026 (van en el reporte 2026, según Contabilidad) y 2 filas de $1.

**Impacto en datos:** 5,459 cuotas migradas corregidas por -$5,133,121.16, con respaldo del estado anterior.

### 2.3 ISR: consulta definitiva

**Qué cambió:** una consulta de ISR permanente, que reemplaza al reporte anterior y da exactamente el resultado conciliado de 2025. Se apoya en:

- **Ajustes del ejercicio 2025:** 3,444 registros por contrato, de los cuales 3,248 son de saldo (por $4,632,187.58) y el resto de cancelaciones y devoluciones.
- **Movimientos de Intelisis:** una copia de 1,252,761 movimientos (cobros, aplicaciones, notas de crédito, endosos y reasignaciones), que ya no cambian.

**Cómo verificarlo:** el contrato MA7167 muestra un saldo de $11,938.04, igual que el Excel. CEN6870 y CEN4501 muestran cancelación y devolución en $0, según la opción A que eligió el área.

**A tener en cuenta:** la consulta reproduce el ejercicio 2025. Para el reporte de 2026 falta incorporar que los ajustes de saldo de 2025, que ya se informaron, se descuenten de los abonos de 2026. Es la base para los reportes gerenciales y los cruces que siguen.

### 3.1 Dividir un renglón de comprobante de proveedor

**Situación anterior:** si un renglón cargado con un artículo correspondía en realidad a varios, había que anular el comprobante y cargarlo de nuevo.

**Qué cambió:** en Modificar Comprobantes de Proveedores se elige el renglón y se cargan dos o más artículos, cada uno con su total con IVA incluido. El neto y el IVA de cada uno se calculan con la alícuota de compra del artículo para ese proveedor, y se muestran antes de confirmar.

**A tener en cuenta:**

- La suma de los totales nuevos tiene que dar el total del renglón original.
- Si el comprobante tiene asiento, cada artículo nuevo tiene que tener la misma cuenta de compra que el original.
- No se puede dividir un renglón que pasó por el circuito de compras, que tiene stock ingresado o que tiene descuentos o recargos.

### 3.2 Cambiar el artículo de un renglón

**Qué cambió:** desde la misma pantalla se reemplaza el artículo de un renglón por otro. El total del renglón no cambia, así que tampoco cambian los totales del comprobante, las cuotas ni la cuenta del proveedor. El neto y el IVA se recalculan con la alícuota del artículo nuevo.

**A tener en cuenta:** valen los mismos controles que en la división, y el período contable tiene que estar abierto.

### 3.3 Reclasificar comprobantes contabilizados y centro de costo

**Situación anterior:** casi todos los comprobantes contabilizados quedaban bloqueados para dividir o cambiar el artículo. Por ejemplo, el comprobante 0-0000-00T02165, con el artículo EDIF-1056. Además, las líneas nuevas copiaban siempre el centro de costo del renglón original.

**Qué cambió:**

- **Comprobante contabilizado:** se puede dividir un renglón o cambiar el artículo para reclasificar con fines de la DIOT, sin tocar la contabilidad. El centro de costo y el asiento quedan como estaban, y los importes del renglón se reparten en proporción entre los artículos nuevos.
- **Control en un contabilizado:** cada artículo nuevo tiene que tener la misma cuenta de compra y dar el mismo IVA que el renglón original, con una tolerancia de $0.01.
- **Comprobante sin contabilizar:** se puede elegir otro centro de costo para las líneas nuevas.

**A tener en cuenta:** para cambiar la contabilidad de un comprobante ya contabilizado, el camino sigue siendo borrar el asiento, modificar el comprobante y volver a generar el asiento.

### 3.4 RFC genérico de proveedores del extranjero

**Qué cambió:** se pueden dar de alta varios proveedores con el RFC XEXX010101000, igual que ya pasaba con el genérico nacional XAXX010101000. Antes el sistema lo rechazaba por duplicado.

### 4.1 Pago parcial con descuento y recibos con diferencias

**Situación anterior:** un pago parcial con descuento dejaba mal partida la cuota. Por ejemplo, el crédito 131442, cuota 32, de $534.56, con un pago de $300 y un descuento de $26.73: el pendiente quedó en $218.77 en lugar de $207.83. Los recibos afectados aparecían como "Con Dif" en Generar facturas hijas y no se podían facturar.

**Qué cambió:** se corrigió el cálculo para los pagos nuevos.

**Impacto en datos:** de 93 recibos "Con Dif" desde el 06/11/2026, se corrigieron los 85 casos simples. Ahora cuadran con lo imputado y se pueden facturar, y la deuda de cada cuota baja en la diferencia que figuraba de más. Los 8 restantes tienen otra causa y se analizan por separado.

### 4.2 Cobros por el importe exacto

**Situación anterior:** desde el 30/03/2026 se podía grabar un cobro por un importe mayor al de las cuotas imputadas. El excedente quedaba en caja sin imputar y sin saldo a favor.

**Qué cambió:** el movimiento de fondos tiene que coincidir exactamente con el importe de las cuotas. El sistema rechaza tanto un importe menor como uno mayor, en la pantalla y al grabar.

### 5.1 Reporte de recupero de IVA

**Situación anterior:** el reporte informaba de más en los cobros con nota de crédito aplicada y en las facturas con descuento sobre el total. Por ejemplo, el recibo R-0001-00014729 salía por $71,048.61 y su total es $31,551.13.

**Qué cambió:**

- **Notas de crédito:** el importe imputado descuenta las notas de crédito aplicadas en el mismo cobro.
- **Descuentos sobre el total:** el reparto por artículo se hace sobre la suma del detalle de la factura. En septiembre de 2026 había 538 de 4,869 facturas de crédito cobradas con descuentos que no quedaban en el detalle.

**Impacto en el reporte:** en septiembre de 2026, la sección Créditos pasa de $6,668,792.34 a $6,597,578.09. Las demás secciones no cambian.

**A tener en cuenta:** contra el mayor de la cuenta CLIENTES CONTADO queda una diferencia de $636.12 en septiembre: el mayor da $11,694,266.84 y el reporte $11,694,902.96. Para ubicarla preparamos un listado de cruce que muestra solo los movimientos que no coinciden; está en curso.

### 6.1 Catálogo de artículos

**Qué cambió:**

- **Filtros:** la exportación a Excel filtra por agrupación y subgrupo, y puede omitir los artículos de parcelas.
- **Columnas nuevas:** condición de impuesto, impuestos de compra e impuestos de venta de cada artículo.
- **Cuentas:** se muestran con su ubicación en el plan de cuentas (jerarquía), no solo con código y descripción.

**Para qué sirve:** revisar la configuración impositiva de los artículos de un grupo, por ejemplo antes de la DIOT.

## Decisiones tomadas en conjunto

Estos criterios los definió el área contable y están aplicados en el sistema. Respaldan las cifras de la DIOT y del ISR.

| Fecha | Tema | Decisión | Ítem |
| --- | --- | --- | --- |
| 21/11/2026 | ISR: cancelaciones de enero de 2026 | Van en el reporte de 2026; las 7 diferencias con el Excel se aceptan | 2.2 |
| 21/11/2026 | ISR: filas repetidas del Excel | Vale la del CFDI de la venta del año; la otra se descarta | 2.2 |
| 21/11/2026 | ISR: devoluciones y cancelaciones de 2025 o antes | Opción A: el importe va solo en Abonos y Cancelación/Devolución en $0, aplicado como ajuste de los contratos afectados | 2.2, 2.3 |
| 20/11/2026 | ISR: contratos excluidos | Necesidad Inmediata excluida salvo 5 propuestas; fuera las 8 propuestas que omitió Intelisis | 2.1 |
| 19/11/2026 | Facturas de construcción | Las 118 facturas de la planilla y la tasa de IVA de cada concepto | 1.3 |
| 18/11/2026 | Facturas de construcción en la DIOT | Neto en la columna 12, junto con las compras al 16%; IVA en la 38 | 1.3 |
| 16/11/2026 | DIOT: reparto de lo que no lleva IVA | No responsables en la 52; el resto según cada artículo (0% en la 51, exento en la 50) | 1.1 |
| 16/11/2026 | DIOT: no objeto por renglón | Se descarta la primera versión | 1.1 |

## Pendientes y consultas abiertas

- **Proveedores de tasa 0% (ítem 1.1):** indicarnos qué otros proveedores venden a tasa 0%, para correr la corrección proveedor por proveedor. Embotelladora del Nayar ya está corregida.
- **Artículos a omitir en la DIOT (ítem 1.2):** hasta que llegue la casilla en la pantalla de Artículos (alrededor del 01/12/2026), avisarnos si hay otros artículos para marcar.
- **Cruce del recupero de IVA (ítem 5.1):** cuando esté el listado, validar con él el origen de la diferencia de $636.12 de septiembre.
- **ISR 2026 (ítem 2.3):** confirmar que los ajustes de saldo de 2025 se descuentan de los abonos de 2026 antes de emitir ese reporte.
- **Proveedor no identificado:** dar de alta el proveedor "PROVEEDOR NO IDENTIFICADO", necesario para la reasignación de anticipos que estamos desarrollando.

## Anexo: conciliación del ISR por corrida

Contratos con al menos una diferencia de importe contra el Excel de Intelisis, por corrida. Las corridas 1 a 4 conciliaron la cantidad de contratos, sin importes.

| Corrida | Fecha | Tolerancia | Contratos con diferencias | Qué se corrigió antes de la corrida |
| ---: | --- | ---: | ---: | --- |
| 5 | 20/11 | $0.01 | 13,037 | Foto inicial |
| 6 | 20/11 | $0.01 | 10,755 | Cancelaciones y devoluciones migradas |
| 7 | 20/11 | $1 | 10,299 | Cambio de tolerancia y cuotas migradas infladas |
| 8 | 20/11 | $1 | 7,002 | Abonos netos de bonificación |
| 9 | 21/11 | $1 | 6,213 | Abonos tomados de los cobros de Intelisis |
| 10 | 21/11 | $1 | 4,639 | Bonificaciones por fecha de la nota de crédito |
| 11 | 21/11 | $1 | 2,521 | Saldo al corte |
| 12 | 21/11 | $1 | 2,521 | Repetición de control |
| 13 | 21/11 | $1 | 2,521 | Emparejamiento corregido |
| 14 | 21/11 | $1 | 36 | Ajustes del ejercicio 2025 |
| 15 | 21/11 | $1 | 24 | Ajustes residuales; cierre |

Fuente: historial de corridas del cruce de ISR en producción, 20 y 21/11/2026.
