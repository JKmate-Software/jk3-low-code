# Validación de alcance — Alta masiva de inicio de mantenimiento de criptas

## Pedido recibido

> Se necesita una herramienta de forma masiva donde se puedan seleccionar las líneas de las cuales
> se desea el cambio; ya que como no se construyen todas juntas sí es necesario tener el registro de
> cada una, y así mismo, cuando se ponga el inicio de mantenimiento, que en automático genere el
> cargo de mantenimiento de esa cripta tomando en cuenta la fecha de inicio que se le pone, para que
> saque la parte proporcional del pago, tomando en cuenta que no se paga el año completo si no se
> construye el 01 de enero.

## Cómo funciona hoy

Hoy el mantenimiento de una cripta se da de alta desde la pantalla **"Alta de cuotas periódicas de
mantenimiento"**, y se trabaja **de a un contrato por vez**:

1. El operador busca el contrato del cliente.
2. Elige el plan de mantenimiento, indica la fecha de la primera cuota y **escribe a mano el importe
   de esa primera cuota**.
3. Selecciona (o crea) un medio de cobro para ese cliente.
4. Presiona "Generar mantenimiento".

Con eso queda creado el mantenimiento anual de esa cripta y su primer cargo. De ahí en adelante, el
proceso anual de generación de cuotas emite los cargos siguientes automáticamente.

Puntos del funcionamiento actual que conviene tener presentes:

- **El importe anual del mantenimiento ya está configurado en el sistema** (con su valor vigente y
  su historial de actualizaciones). Lo que el sistema **no** calcula es la parte proporcional: el
  importe del primer cargo se tipea a mano, con el cálculo hecho por fuera.
- **No existe ninguna forma de trabajar sobre varias criptas a la vez.** Si un contrato tiene dos
  criptas, o si en el mes se terminaron cien, hay que repetir la operación una por una.
- **El sistema no guarda hoy la fecha en que se terminó de construir cada cripta.** Existe un campo
  previsto para "inicio de mantenimiento" en la línea del contrato, pero está vacío en la totalidad
  de los registros: nunca se llegó a usar. La única fecha que hoy queda registrada es la de inicio
  del mantenimiento que se carga en la pantalla descripta arriba.
- **Nada impide generar dos veces el mantenimiento de la misma cripta.** Si la operación se repite
  por error, el mantenimiento queda duplicado y el cliente recibe dos cargos.
- **El año de mantenimiento no está atado hoy al año calendario.** Tal como está configurado, el
  ciclo anual arranca en la fecha que se carga como inicio y vuelve a vencer en esa misma fecha del
  año siguiente, no el 31 de diciembre. El pedido asume lo contrario (año calendario, de enero a
  diciembre), así que es el primer punto que necesitamos confirmar.

## Qué haríamos

1. Una **pantalla nueva** con filtros de búsqueda (por ejemplo: cliente, contrato, módulo o zona del
   parque, tipo de cripta) que liste **las criptas que todavía no tienen el mantenimiento iniciado**.
2. Cada cripta aparece como **una línea con casilla de selección**; se pueden marcar varias, o todas
   las del resultado del filtro.
3. Un campo de **fecha de inicio de mantenimiento** que se aplica a las líneas seleccionadas.
4. Al confirmar, el sistema genera **para cada línea seleccionada** su propio registro de
   mantenimiento, guardando la fecha de inicio de esa cripta en particular, y **calcula
   automáticamente el primer cargo en forma proporcional** a partir de esa fecha — en lugar de que
   el operador tipee el importe.
5. Las criptas que ya tengan el mantenimiento iniciado quedan **excluidas y avisadas**, para que no
   se dupliquen cargos.
6. Al terminar, un **resumen del proceso**: cuántas criptas se procesaron, cuáles quedaron afuera y
   por qué motivo.

## Puntos a confirmar antes de implementar

1. **Año de mantenimiento:** el proporcional, ¿se calcula desde la fecha de inicio **hasta el 31 de
   diciembre de ese año** (año calendario), o por **12 meses corridos** desde la fecha de inicio?
   (Entendemos que es lo primero, pero hoy el sistema está configurado de la segunda forma.)
2. **Unidad del cálculo:** ¿el proporcional se calcula **por meses completos** o **por días
   exactos**?
3. **Mes de inicio:** si la cripta se termina, por ejemplo, el 20 de un mes, ¿ese mes **se cobra
   completo**, o **se empieza a cobrar desde el mes siguiente**?
4. **Fecha por tanda o por línea:** ¿alcanza con una **única fecha de inicio para todas las líneas
   seleccionadas** en cada tanda, o se necesita poder cargar **una fecha distinta en cada línea**?
5. **Origen de la fecha:** ¿la fecha de inicio la **ingresa el operador** en esta pantalla, o debería
   tomarse automáticamente de algún registro de obra/entrega que ustedes ya lleven?
6. **Primer cargo:** ¿se **emite/factura de inmediato** al confirmar, o queda como **cargo pendiente**
   para que lo tome la emisión siguiente?
7. **Medio de cobro:** hoy la pantalla actual obliga a elegir o crear un medio de cobro por contrato.
   ¿Podemos usar automáticamente **el medio de cobro que ya tenga cargado el cliente**?
8. **Qué criptas deben aparecer en la lista:** ¿solamente las de **contratos vigentes**, o también
   las de contratos con deuda, en gestión de cobranza o dados de baja?
9. **Regularización de lo ya construido:** ¿esta herramienta se va a usar también para **cargar
   criptas terminadas en años anteriores** que todavía no tienen mantenimiento? Si la respuesta es
   sí, ¿se les cobra desde la fecha real de construcción (con la deuda de los años anteriores) o
   desde el año en curso?

## Fuera de alcance (salvo que confirmen lo contrario)

- **No se modifica la pantalla actual** de alta de mantenimiento de a un contrato: sigue existiendo
  y funcionando igual para los casos sueltos.
- **No se cambia el proceso anual de generación y emisión de las cuotas de mantenimiento** ni el
  cálculo de los años siguientes: el proporcional aplica únicamente al **primer** cargo.
- **No se modifican los importes del mantenimiento** ni la política con la que se actualizan.
- **No se incluye un registro de avance de obra** de las criptas (etapas, fechas de inicio y fin de
  construcción, responsables): lo único que se guarda es la fecha de inicio de mantenimiento.
- **No se incluye la anulación o corrección masiva** de altas ya hechas: si algo se carga mal, se
  corrige por los medios actuales.
- **No se cambia el tipo de comprobante** con el que se cobra el mantenimiento.

---

Quedamos a la espera de la confirmación de estos puntos para dimensionar el desarrollo y arrancar
el change correspondiente.
