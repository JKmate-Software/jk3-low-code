# Informe de actividades — Desarrollo Urbano de Tepic

06/12/2026 · Lic. Andrés Peláez

**Para:** Contador Miguel Mota, Gerencia. **Período:** 22 al 28 de noviembre de 2026.

## Resumen ejecutivo

El reporte de ISR quedó alineado con el nuevo archivo depurado de Intelisis: los renglones con el mismo folio fiscal pasaron de 14,072 a 21,363, y las diferencias en el estatus de otorgamiento bajaron de 291 a 40, todas revisadas y aceptadas por IT. En el recupero de IVA cerramos la diferencia de septiembre con el mayor contable, que bajó de $636.12 a $0.12 de redondeo, y dejamos un control para repetir el cruce cada mes. En contabilidad registramos los 19 asientos de ajuste de las notas de crédito reemitidas en 2026 y agregamos un listado que explica, crédito por crédito, el saldo de Clientes Contado.

| Indicador de la semana | Cantidad |
| --- | ---: |
| Pedidos atendidos | 22 |
| Mejoras y correcciones aplicadas en producción | 17 |
| Registros históricos corregidos | 4,677 |
| Trabajos en curso | 4 |

Los registros corregidos incluyen:

- 1,782 notas de crédito por descuento refacturadas.
- 1,743 notas de crédito con el IVA ajustado para poder timbrarlas.
- 457 contratos con una fecha de baja inválida.
- 427 créditos sin condición de venta.
- 191 contratos que habían quedado sin estado.

## Resultados por área

### 1. Reporte de ISR

**1.1 Folio fiscal por producto.** Con el archivo depurado de Intelisis, el folio fiscal coincidía solo en 14,072 renglones: el reporte repetía en todos los productos el folio de la primera venta. Ahora cada producto toma su propio folio. Los renglones que coinciden pasaron a 21,363 y desaparecieron los 6,407 folios repetidos entre contratos. El reporte se puede cruzar renglón por renglón contra las facturas.

**1.2 Estatus de otorgamiento al corte.** El reporte mostraba el estatus del día de la consulta, no el del 31/12/2025, y daba como otorgados contratos sin ningún servicio. Corregimos el cálculo al corte y, según el criterio de IT, el estatus de 3 contratos. Las diferencias con Intelisis bajaron de 291 a 40 y todas quedaron aceptadas. También revisamos las diferencias de saldo, devoluciones y cancelaciones que informó Contabilidad: se concentran en 7 contratos, ya explicados con el criterio que había definido el área.

**1.3 Fecha de baja por contrato.** En las propuestas migradas con varios productos, la baja de uno se aplicaba a todos: alrededor de 252 contratos vigentes figuraban dados de baja. Ahora cada contrato toma su propia baja. Además corregimos 457 contratos cancelados que tenían una fecha inválida de la migración. El ISR de 2025 no cambia y los reportes de 2026 muestran correctamente los contratos vigentes.

**1.4 Columnas iguales a Intelisis.** Las columnas "Tipo de contrato" y "Categoría" ahora muestran el producto y su agrupación, como el archivo de Intelisis. Coinciden 20,565 de 21,382 renglones; los 817 restantes corresponden a un mismo producto con dos códigos equivalentes. El reporte incorpora además las cesiones de derechos registradas en JakeMate: al 30/11/2026, 20 contratos muestran a su nuevo titular.

**1.5 Ventas de contado de 2026.** El reporte de 2026 incluía ventas de contado que no corresponden (20 solo en enero). La regla que ya excluía las ventas de contado migradas ahora vale para todas. El reporte de 2025 no cambia.

**1.6 Pantalla de ISR.** La pantalla de ISR del sistema seguía usando el cálculo anterior, que se va a eliminar. La conectamos a la consulta definitiva, con los mismos parámetros: lo que se ve en pantalla es el resultado conciliado.

### 2. Recupero de IVA

**2.1 Correcciones del reporte.** El reporte tenía tres errores:

- El plazo en meses salía en 0 para los créditos migrados.
- Facturas de criptas migradas sumaban un IVA que no existe, porque el artículo es exento.
- Un tipo de traslado de anticipo se contaba dos veces.

Asignamos la condición de venta a 427 créditos con los datos de Intelisis que aportó IT, corregimos las 11 facturas de criptas que tienen saldo pendiente y el cálculo del traslado. El reporte refleja el IVA que realmente se recupera.

**2.2 Control contra el mayor contable.** Creamos un listado que compara el recupero de IVA con las cuentas Clientes Contado e IVA Trasladado, y muestra solo lo que no coincide. Con él encontramos la causa de la diferencia de septiembre, que bajó de $636.12 a $0.12 de redondeo. Contabilidad confirmó que la diferencia que queda en IVA Trasladado responde a causas ya identificadas. La conciliación mensual deja de hacerse a mano.

### 3. DIOT y comprobantes de proveedores

**3.1 Comprobantes no deducibles.** Facturas de tipos no deducibles se habían cargado sin el IVA del artículo. Corregimos 48 comprobantes de enero a noviembre según la planilla de Contabilidad, sin alterar totales ni asientos, y pasamos a tasa 0% dos renglones de café. La DIOT informa correctamente el IVA de esas compras.

**3.2 Herramienta de corrección de IVA.** Una pantalla para que IT corrija el IVA de comprobantes de proveedores ya cargados según la configuración del artículo, con vista previa, historial y opción de deshacer. Reemplaza las herramientas temporales que usamos hasta ahora. Llega con la próxima actualización del sistema.

**3.3 Cambio de artículo en comprobantes contabilizados.** Se podrá cambiar un artículo exento por uno de tasa 0%, y al revés. En los comprobantes con IVA no computable, se podrá elegir cualquier artículo de la misma cuenta. En ambos casos no hace falta descontabilizar ni se altera el asiento. Llega con la próxima actualización del sistema.

**3.4 Cambio de tipo de comprobante.** Al cambiar el tipo de un comprobante de proveedor, el sistema informaba que el proceso había salido bien, pero no lo grababa. Ahora el cambio se graba y, si no se puede hacer, el sistema explica el motivo. Lo verificamos en producción el 23/11.

**3.5 Adjuntos en el listado de compras.** Desde el Listado de comprobantes de compra no se podían agregar ni quitar adjuntos. Ahora se pueden agregar, ver, descargar y quitar. Llega con la próxima actualización del sistema.

**3.6 Proveedor no identificado.** Terminamos la pantalla para pasar al proveedor real los anticipos cargados al "Proveedor no identificado". El comprobante sale en la misma serie que el anticipo original, y revertir una devolución de saldos a favor ya no deja el saldo descuadrado. Llega con la próxima actualización del sistema y, para usarla, hace falta el alta del proveedor (ver Pendientes).

### 4. Contabilidad

**4.1 Asientos de ajuste de notas de crédito.** Las notas de crédito reemitidas en 2026 seguían con sus asientos originales en el mayor. Registramos 19 asientos de ajuste, uno por mes:

- $737,041.26 por las notas emitidas con el importe doble (enero a agosto).
- $237,134.36 por las notas de descuento sin prorrateo (enero a noviembre).

Contabilidad puede revisarlos y editarlos.

**4.2 Refacturación de notas de crédito por descuento.** Hasta el 12/11, las notas de crédito por descuento cargaban todo el descuento en el primer producto de la factura. Refacturamos las 1,782 notas con el descuento bien repartido, sin cambiar sus totales. Al 27/11 había 253 timbradas (ver En curso).

**4.3 Notas de crédito rechazadas al timbrar.** El servicio de timbrado rechazó un lote de 1,743 notas de crédito porque tenían importes de IVA con tres decimales. Corregimos el dato; falta reintentar el timbrado.

**4.4 Traslados de anticipos duplicados.** Algunos anticipos se habían trasladado más de una vez, o por más del importe del recibo, y eso inflaba la cuenta de enganches. Corregimos 11 casos, por $207,930.01, en los movimientos de fondos, y preparamos para Contabilidad el listado de asientos de ajuste. La corrección de la causa llega con la próxima actualización del sistema.

**4.5 Integración del saldo de Clientes Contado.** Contabilidad cruzaba a mano el saldo de esta cuenta. Un listado nuevo en Excel lo explica crédito por crédito, junto con el control contable de la cuenta. En la prueba con junio, el debe y el haber coincidieron exactamente con los del informe de referencia.

### 5. Contratos e inventario

**5.1 Inhumaciones.** Al cargar una inhumación, el contrato quedaba sin estado y desaparecía de los reportes. Corregimos la configuración y los 191 contratos afectados.

**5.2 Inventario de criptas.** En el inventario por jardín, la capacidad no cerraba con vendidas más libres (por ejemplo, en Nazaret: 864, contra 859 y 4). Ahora toda cripta que no está libre cuenta como vendida o no disponible, y el cuadre cierra en cualquier fecha. Llega con la próxima actualización del sistema.

**5.3 Parcela mal asignada.** Dos contratos apuntaban a una parcela genérica en lugar de la real. Los reasignamos a la parcela correcta.

## Trabajo de análisis y verificación

- **ISR contra el archivo depurado:** cruzamos los 21,367 renglones del reporte. Llevamos los folios coincidentes de 14,072 a 21,363 y las diferencias de otorgamiento de 291 a 40.
- **Recupero de IVA contra el mayor:** identificamos 7 causas distintas de diferencia en septiembre. Corregimos las 2 que eran errores del reporte, y Contabilidad validó que el resto responde a las causas identificadas.
- **Notas de crédito:** antes de tocar producción, revisamos las 1,782 notas de descuento y los asientos de las 1,787 notas reemitidas por importe doble, con un ensayo completo en la base de pruebas.
- **Validación con las áreas:** quedaron registradas 6 decisiones de Contabilidad e IT sobre criterios que solo ellas pueden definir.
- **Resguardo:** antes de cada corrección en producción guardamos el estado anterior, para poder volver atrás si hiciera falta.

## En curso y próximos pasos

- **Timbrado de las notas de crédito refacturadas (4.2):** al 27/11 había 253 timbradas de 1,782. El timbrado terminó el 01/12/2026; lo detallaremos en el próximo informe.
- **Timbrado del lote de 1,743 notas de crédito (4.3):** el dato está corregido; falta reintentar el timbrado.
- **Traslados de anticipos (4.4):** Contabilidad tiene que registrar los asientos de ajuste, y la corrección de la causa llega con la próxima actualización.
- **Próxima actualización del sistema:** incluye los ítems 3.2, 3.3, 3.5, 3.6 y 5.2, y la marca "Omitir en DIOT" en Artículos, que quedó pendiente del informe anterior.
- **Limpieza de herramientas temporales:** no se hizo el 28/11, como estaba previsto. Se hará al cerrar la etapa de cambios aplicados directamente en producción, cuando terminen los timbrados y los ajustes en curso.

## Pendientes de Desarrollo Urbano de Tepic

Abiertos desde el informe del 16 al 21/11:

- **Alta del "Proveedor no identificado"** (Contabilidad): hace falta para usar la pantalla del ítem 3.6. Una vez dada el alta, hay que validar el circuito completo.
- **Otros proveedores de tasa 0%** (Contabilidad): para corregirlos con el mismo criterio que los anteriores.
- **Criterio de saldo del ISR** (Contabilidad): definir si los pagos de enero de 2026 deben bajar el saldo de 2025. Se consultó el 21/11 y no tenemos respuesta.

Nuevos:

- **Contabilidad:**
  - Revisar los asientos de ajuste de notas de crédito (4.1) y registrar los de traslados de anticipos (4.4).
  - Confirmar algunos casos del ISR.
  - Revisar 21 comprobantes de la planilla de no deducibles que quedaron sin corregir.
- **IT:** configurar la condición de venta de 1,154 créditos y confirmar el estado de 5 contratos.
- **Área que emite las notas de crédito:** reintentar el timbrado de las 1,743 notas de crédito (4.3).

## Anexo: detalle de pedidos atendidos

| Nº | Pedido | Referencia | Estado |
| --- | --- | --- | --- |
| 1.1 | ISR: folio fiscal por producto | Tarea 6904 · Ticket 72215 | En producción |
| 1.2 | ISR: estatus de otorgamiento al corte | Tareas 6937 y 6982 · Ticket 72215 | En producción |
| 1.3 | ISR: fecha de baja por contrato | Tarea 7008 · Ticket 72215 | En producción |
| 1.4 | ISR: tipo de contrato, categoría y cesiones | Tareas 7014 y 7016 · Ticket 72215 | En producción |
| 1.5 | ISR: ventas de contado de 2026 | Tarea 6951 · Ticket 72215 | En producción |
| 1.6 | ISR: pantalla conectada a la consulta definitiva | Ticket 72215 | En producción |
| 2.1 | Recupero de IVA: correcciones del reporte | Tareas 5963 y 6958 | En producción |
| 2.2 | Recupero de IVA: control contra el mayor | Tareas 5963 y 6958 | En producción |
| 3.1 | DIOT: comprobantes no deducibles | Ticket 73822 · Tarea 6938 | En producción |
| 3.2 | Herramienta de corrección de IVA de comprobantes | Tarea 6953 · Ticket 73822 | Terminado (próxima actualización) |
| 3.3 | Cambio de artículo en comprobantes contabilizados | Tarea 6935 | Terminado (próxima actualización) |
| 3.4 | Cambio de tipo de comprobante de proveedor | Tarea 6898 | En producción |
| 3.5 | Adjuntos en el Listado de comprobantes de compra | Tarea 6900 | Terminado (próxima actualización) |
| 3.6 | Proveedor no identificado | Ticket 75494 · Tarea 6895 | Terminado (próxima actualización) |
| 4.1 | Asientos de ajuste de notas de crédito | Tareas 7013 y 6957 · Ticket 72215 | En producción |
| 4.2 | Refacturación de notas de crédito por descuento | Tarea 6979 · Ticket 72215 | En curso |
| 4.3 | Notas de crédito rechazadas al timbrar | Tarea 6957 | En curso |
| 4.4 | Traslados de anticipos duplicados | Tarea 6933 | En curso |
| 4.5 | Integración del saldo de Clientes Contado | Tarea 7006 · Ticket 72183 | En producción |
| 5.1 | Contratos sin estado al cargar inhumaciones | Tarea 6951 | En producción |
| 5.2 | Inventario de criptas por jardín | Ticket 75347 · Tarea 6927 | Terminado (próxima actualización) |
| 5.3 | Parcela mal asignada en dos contratos | — | En producción |
