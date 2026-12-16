# Emisión de Chequeras

## 1. ¿Para qué sirve este formulario?

Genera los cupones de pago de las cuotas que los clientes tienen pendientes: elige las cuotas impagas que vencen dentro de un rango de fechas, les arma el comprobante con sus fechas de vencimiento (y el recargo o descuento de cada una) y los deja listos para imprimir o enviar.

Se puede usar para un solo cliente o para muchos a la vez (por zona de cobranza, categoría de cuota o estado de deuda).

## 2. ¿Cuándo usarlo?

- En la emisión periódica (por ejemplo, la emisión mensual de cupones para toda la cartera o para una zona).
- Cuando un cliente pide su cupón para pagar cuotas atrasadas.
- Cuando hay que volver a emitir el cupón de un cliente al que se le anuló el anterior.

## 3. Configuraciones necesarias previas

- **Período de emisión** cargado: sin período no se puede emitir.
- **Tipo de comprobante y talonario** habilitados para tu usuario en el módulo desde el que abrís el formulario (por ejemplo Ventas o Servicios Sociales). Si los combos aparecen vacíos, falta esa habilitación: consultalo con el administrador.
- Los clientes tienen que tener su **configuración de cuotas** (el plan de cuotas) con un estado de deuda activo.

## 4. Flujo general del proceso

1. Elegí el **Período Emisión**.
2. Elegí **Tipo Comprobante** y **Talonario**.
3. Si es para un solo cliente, buscalo en **Cliente** (por nombre o documento). Si lo dejás vacío, se emite para **todos** los clientes que pasen los filtros.
4. En la solapa **Rangos de Fechas**, definí qué cuotas entran: desde qué vencimiento y hasta qué vencimiento.
5. En la solapa **Vencimientos**, cargá las fechas de vencimiento del cupón (al menos una) con su recargo o descuento.
6. Si querés limitar la emisión, seleccioná filas en **Categorías**, **Estados de Deuda** o en la grilla de zonas (botón **Actualizar**).
7. Presioná **Generar**. Al terminar aparece "El proceso se realizó con éxito".
8. Presioná **Imprimir** para abrir la impresión de los comprobantes generados.

### Situaciones frecuentes

**Un cliente debe octubre, noviembre y diciembre (estamos en diciembre) y quiere pagar todo.**
Buscá el cliente. En Rangos de Fechas poné en "Meses de deuda atrasada a incluir" la cantidad de meses hacia atrás que cubra octubre (o escribí directamente la fecha en "Cuotas con vencimiento desde", por ejemplo 01/10) y en "Cuotas con vencimiento hasta" escribí 31/12. Entran las tres cuotas y no se genera nada del año siguiente.

**Emisión del mes para toda la cartera.**
Dejá el cliente vacío y las grillas de filtros sin seleccionar (sin selección se toman todas). Con los valores que trae la pantalla al abrir ("desde" hoy y "hasta" dentro de un mes) entran las cuotas que vencen en ese mes. Las cuotas atrasadas **no** entran salvo que corras la fecha "desde" hacia atrás.

**Cupón con tres vencimientos con recargo.**
En la solapa Vencimientos agregá tres filas, por ejemplo 10/01 sin recargo, 20/01 con recargo 1000 y 30/01 con recargo 2000. El recargo puede ser un importe fijo o un porcentaje (columna de tipo).

**No emitir a quien tiene deuda vieja.**
En "Excluir clientes con impagas vencidas hasta" poné una fecha, por ejemplo 30/09. Al cliente que tenga alguna cuota impaga que venció ese día o antes no se le emite nada. Con el valor por defecto (18/04/2000) solo se excluye a quien tenga cuotas impagas vencidas antes de esa fecha.

## 5. Campos y secciones del formulario

**Período Emisión**: período al que pertenece la emisión. Obligatorio.

**Por Modalidad / Modalidad** y **Por Cobrador / Cobrador**: sirven para acotar la lista de zonas de cobranza que trae el botón **Actualizar**. "Por Cobrador" necesita un período elegido. Por sí solos no filtran la emisión: filtra la selección que hagas en la grilla de zonas.

**Fecha de los comprobantes**: fecha con la que se generan los comprobantes. Arranca en el día de hoy; elegir el período no la cambia.

**Botón Actualizar y grilla de zonas**: trae las zonas de cobranza del período (y de la modalidad o cobrador, si los elegiste). Si seleccionás zonas, solo se emite para clientes de esas zonas; si no seleccionás ninguna, entran todas.

**Tipo Comprobante** y **Talonario**: con qué comprobante y talonario se emiten los cupones. Obligatorios.

**Cliente**: buscá por nombre o documento y presioná Enter o la lupa. Vacío = todos los clientes de los filtros.

**Solapa Rangos de Fechas**

- **Meses de deuda atrasada a incluir** y **Cuotas con vencimiento desde**: la cantidad de meses calcula la fecha "desde" contando hacia atrás desde hoy (0 = hoy). Podés escribir la fecha directamente; se emite con la fecha que se ve.
- **Meses a emitir hacia adelante** y **Cuotas con vencimiento hasta**: la cantidad calcula la fecha "hasta" contando hacia adelante desde hoy (1 = dentro de un mes). También se puede escribir a mano.
- Cambiar una cantidad solo recalcula su propia fecha: si escribiste la otra fecha a mano, no se pisa.
- **Excluir clientes con impagas vencidas hasta**: ver la situación "No emitir a quien tiene deuda vieja".
- El recuadro de aviso resume qué cuotas entran.

**Solapa Categorías**: categorías de cuota. Seleccioná las que quieras emitir; sin selección entran todas.

**Solapa Vencimientos**: fechas de vencimiento que va a llevar el cupón. Con el botón de agregar sumás una fila y con el ícono de menos de cada fila la quitás. Por fila: fecha, recargo (punitorio) y su tipo (Importe o Porcentaje), descuento y su tipo.

**Solapa Estados de Deuda**: estados de deuda a incluir. Sin selección entran todos los estados activos.

**Emitir como Próx. Emisión**: si el cobrador de la zona del cliente tiene un cargo abierto para el período, los comprobantes emitidos se le agregan a ese cargo. Tildada, se agregan marcados como de la próxima emisión: no cuentan en la cobranza ni en la comisión del cobrador de este período. Destildada (valor por defecto), cuentan en el período elegido.

**Generar**: hace la emisión. **Imprimir**: abre la impresión de comprobantes.

## 6. Resultado esperado

- Mensaje "El proceso se realizó con éxito".
- Quedan generados los comprobantes de las cuotas impagas que vencen entre "desde" y "hasta", con los vencimientos de la solapa Vencimientos, listos para imprimir con el botón **Imprimir**.
- Además, la emisión **genera las cuotas que todavía no existían** hasta la fecha "hasta" para los clientes de los filtros. Por eso una fecha "hasta" muy lejana crea muchas cuotas nuevas.

## 7. Errores comunes y validaciones

- "Debe seleccionar un período de emisión." / "Debe seleccionar un talonario." / "Debe seleccionar un tipo de comprobante.": falta ese dato.
- "Debe cargar al menos un vencimiento en la solapa Vencimientos.": agregá al menos una fila.
- "El vencimiento N° X no tiene fecha.": completá la fecha de esa fila.
- "Las fechas de los vencimientos deben ser crecientes...": cada vencimiento tiene que ser posterior al anterior.
- Recargo o descuento negativo, o descuento mayor al 100 %: no se permiten.
- "Debe seleccionar un Período de Emision." al tildar Por Cobrador: elegí primero el período.
- **Se generaron muchas cuotas**: la fecha "hasta" estaba muy adelante. Revisala antes de Generar.
- **No salieron las cuotas atrasadas**: la fecha "desde" estaba en hoy. Corré la fecha "desde" hacia atrás.
- **Un cliente no recibió cupón**: puede tener una cuota impaga vencida en la fecha de "Excluir clientes..." o antes, estar en una zona, categoría o estado no seleccionados, o no tener cuotas sin emitir en el rango.

## 8. Recomendaciones / buenas prácticas

- Antes de Generar, mirá las dos fechas de Rangos de Fechas: son las que mandan.
- Para un cliente puntual, cargá siempre el cliente: si lo dejás vacío, la emisión alcanza a todos los clientes de los filtros.
- Usá una fecha "hasta" que no vaya más allá de lo que querés cobrar en este cupón.
- Cargá los vencimientos en orden y revisá el tipo (Importe o Porcentaje) de cada recargo.
- Después de emitir, usá **Imprimir** para controlar los comprobantes generados.
