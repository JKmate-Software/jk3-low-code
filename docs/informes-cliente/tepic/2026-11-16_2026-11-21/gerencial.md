# Informe de actividades — Desarrollo Urbano de Tepic

22/11/2026 · Lic. Andrés Peláez

**Para:** Contador Miguel Mota, Gerencia. **Período:** 16 al 21 de noviembre de 2026.

## Resumen ejecutivo

El reporte de ISR de JakeMate quedó conciliado con el archivo de Intelisis para el ejercicio 2025: los 14,585 contratos coinciden y solo quedan 24 diferencias, revisadas y aceptadas con Contabilidad. En paralelo dejamos la DIOT preparada para informar por separado la tasa 0%, lo exento, lo no objeto de IVA y las facturas de construcción. También sumamos herramientas para corregir comprobantes de proveedores ya cargados sin tener que anularlos.

| Indicador de la semana | Cantidad |
| --- | ---: |
| Pedidos atendidos | 17 |
| Mejoras puestas en producción | 15 |
| Registros históricos corregidos | 5,662 |
| Trabajos en curso | 3 |

Los registros corregidos incluyen 5,459 cuotas migradas de Intelisis, 118 facturas de construcción y 85 recibos que no se podían facturar.

## Resultados por área

### 1. Declaración DIOT

**1.1 Tasa 0%, exento y no objeto de IVA.** La DIOT informaba todo lo que no lleva IVA en una sola columna. Ahora separa la tasa 0%, lo exento y lo no objeto según el criterio que definió Contabilidad, y contamos con una herramienta para corregir proveedor por proveedor. La declaración refleja la realidad fiscal de cada compra.

**1.2 Conceptos que no se informan.** Conceptos como el IEPS de combustibles se informaban como exentos (132 renglones solo en octubre). Ahora se excluyen de la DIOT y siguen visibles en el borrador para control. Se evita informar importes que no corresponden.

**1.3 Facturas de construcción.** Creamos un tipo de factura específico para construcción, que la DIOT informa en las columnas que corresponden, y corregimos las 118 facturas del año de 6 proveedores según la planilla de Contabilidad. Las facturas de construcción quedan bien declaradas desde enero.

**1.4 IVA no computable.** Las facturas con IVA que no se acredita ya no aparecen como pendientes de traslado de IVA, y su asiento contable separa las retenciones del gasto. Se evitan movimientos de IVA que nunca se contabilizaron.

### 2. Reporte de ISR

**2.1 Contratos.** Comparamos el reporte de ISR de JakeMate contra el archivo de Intelisis al 31/12/2025, que es la fuente de referencia. Partimos de 783 contratos que no coincidían y llegamos a 0: los 14,585 contratos están en ambos lados.

**2.2 Importes.** Con los contratos alineados, comparamos los importes de cada uno. Partimos de 13,037 contratos con diferencias y terminamos con 24, todas explicadas y aceptadas. En el camino corregimos 5,459 cuotas migradas de Intelisis que tenían importes inflados.

**2.3 Reporte definitivo.** Dejamos en producción una consulta de ISR permanente que reproduce exactamente el resultado conciliado, con los ajustes del ejercicio 2025 registrados. Queda lista para los reportes gerenciales y los cruces que siguen.

### 3. Comprobantes de proveedores

**3.1 Dividir un renglón.** Un renglón cargado con un solo artículo que en realidad eran varios obligaba a anular el comprobante y cargarlo de nuevo. Ahora se divide desde la pantalla de modificación, con el IVA recalculado y todas las validaciones.

**3.2 Cambiar el artículo de un renglón.** Un artículo mal elegido se corrige en el mismo comprobante, sin alterar los totales ni las cuotas del proveedor.

**3.3 Comprobantes ya contabilizados.** Las dos funciones anteriores se pueden usar en comprobantes ya contabilizados para reclasificar artículos con fines de la DIOT, sin tocar la contabilidad. También permiten cambiar el centro de costo cuando el asiento todavía no pasó a contabilidad.

**3.4 Proveedores del extranjero.** Se pueden dar de alta varios proveedores con el RFC genérico de residentes en el extranjero, que antes el sistema rechazaba como duplicado.

### 4. Cobranzas y tesorería

**4.1 Pago parcial con descuento.** Corregimos el cálculo que dejaba mal partida la cuota cuando se pagaba una parte con descuento. También corregimos los 85 recibos afectados, que no se podían facturar y hacían figurar al cliente con más deuda de la real.

**4.2 Cobros exactos.** El sistema ya no permite grabar un cobro por un importe distinto al de las cuotas que se cancelan. Se evitan excedentes en caja sin imputar y recibos que no cuadran.

### 5. Recupero de IVA

**5.1 Reporte de recupero de IVA.** Corregimos el reporte para que descuente las notas de crédito aplicadas en el cobro y reparta bien los descuentos de cada factura. Ya está en producción. Para ubicar la diferencia que queda con el mayor contable, preparamos un listado de cruce (ver En curso).

### 6. Catálogos y consultas

**6.1 Catálogo de artículos.** La exportación a Excel permite filtrar por agrupación y subgrupo, e incluye los impuestos de compra y de venta de cada artículo.

**6.2 Tipos de comprobantes.** Las cuentas se eligen y se ven con código y descripción en toda la pantalla.

**6.3 Consulta de parcelas.** La consulta muestra el estado de cada parcela, las fechas en formato día/mes/año y el costo de la parcela.

## Trabajo de análisis y verificación

Buena parte del trabajo de la semana no se ve en las pantallas: es el análisis que asegura que la información fiscal sea correcta.

- **Conciliación del ISR:** 15 corridas completas del reporte contra Intelisis (cerca de 21,400 renglones cada una). En cada una analizamos las diferencias, encontramos la causa y la corregimos. Identificamos y resolvimos 6 causas distintas.
- **Validación con Contabilidad:** armamos consultas con casos testigo sobre los criterios que solo el área puede definir: saldos, cancelaciones, devoluciones y registros duplicados. Sus respuestas quedaron incorporadas al reporte.
- **Revisión de compras para la DIOT:** revisamos factura por factura las 118 facturas de construcción contra la planilla del área, y la configuración de IVA de los conceptos involucrados.
- **Análisis de cobranzas:** detectamos 93 recibos con diferencias y corregimos los 85 cuya causa estaba confirmada. El resto se analiza por separado.
- **Resguardo:** antes de cada corrección en producción guardamos el estado anterior, para poder volver atrás si hiciera falta.

## En curso y próximos pasos

- **Proveedor no identificado:** una pantalla para cargar anticipos a un proveedor todavía no identificado y reasignarlos al proveedor real cuando se lo conoce, con su comprobante contable. Antes revisamos que la reversión de estos movimientos sea segura. La propuesta está lista y empieza la implementación.
- **Cruce del recupero de IVA con el mayor:** un listado que muestra solo los movimientos que no coinciden entre el reporte y la cuenta contable, para ubicar la diferencia de $636.12 de septiembre.
- **Marca "Omitir en DIOT" en Artículos:** para que el área marque desde la pantalla qué artículos no se informan. Queda disponible con la próxima actualización del sistema, prevista para alrededor del 01/12/2026.
- **Cierre del ISR:** limpieza de las herramientas temporales de la conciliación, prevista para alrededor del 28/11/2026.

## Pendientes de Desarrollo Urbano de Tepic

- **Alta del "Proveedor no identificado"** (Contabilidad): hace falta para habilitar la reasignación de anticipos una vez implementada.
- **Validación del cruce del recupero de IVA** (Contabilidad): cuando el listado esté disponible, confirmar el origen de la diferencia de septiembre.

## Anexo: detalle de pedidos atendidos

| Nº | Pedido | Referencia | Estado |
| --- | --- | --- | --- |
| 1.1 | DIOT: tasa 0%, exento y no objeto de IVA | Tarea 6818 · Ticket 73822 | En producción |
| 1.2 | DIOT: conceptos que no se informan | Ticket 73822 · Tarea 6885 | En producción |
| 1.3 | DIOT: facturas de construcción | Tareas 6831 y 6834 · Ticket 73822 | En producción |
| 1.4 | IVA no computable en traslados y asientos | Tarea 6831 | En producción |
| 2.1 | ISR: conciliación de contratos con Intelisis | Ticket 72215 | Terminado |
| 2.2 | ISR: conciliación de importes con Intelisis | Ticket 72215 | Terminado |
| 2.3 | ISR: consulta definitiva | Ticket 72215 | En producción |
| 3.1 | Dividir un renglón de comprobante de proveedor | Tarea 6854 | En producción |
| 3.2 | Cambiar el artículo de un renglón | Tarea 6886 | En producción |
| 3.3 | Reclasificar comprobantes contabilizados y centro de costo | Tarea 6892 | En producción |
| 3.4 | RFC genérico de proveedores del extranjero | Tarea 6883 | En producción |
| 4.1 | Pago parcial con descuento y recibos con diferencias | Tarea 6768 | En producción |
| 4.2 | Cobros por el importe exacto | Tarea 6849 | En producción |
| 5.1 | Reporte de recupero de IVA | Tarea 5963 | En curso |
| 6.1 | Catálogo de artículos | Tarea 6881 | En producción |
| 6.2 | Cuentas en tipos de comprobantes | — | En producción |
| 6.3 | Consulta de parcelas | Tarea 6855 | En producción |
