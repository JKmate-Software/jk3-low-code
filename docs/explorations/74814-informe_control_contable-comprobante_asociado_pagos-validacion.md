# Validación de ticket #74814 — Informe Control Contable Módulo (Compras): falta el comprobante asociado

**Veredicto:** Confirmar necesidad

## Pedido literal

> Al exportar a Excel el formulario Informe Control Contable Módulo, la columna
> NRO_COMPROBANTE_ASOCIADO sale vacía en los comprobantes de pago (egresos). Ahí debería aparecer la
> factura de compra que ese pago cancela. Lo necesitan para conciliar Compras contra Contabilidad.

Adjunto (`InformeControlContable.xlsx`, hoja "Datos (2)"): exportación del informe filtrada por un solo
tercero (SEGUROS DE VIDA SURAMERICANA S.A. / SURA, CUIT 890903790) y una sola cuenta (22050101
PROVEEDORES), entre feb-2025 y sep-2026. Son 94 movimientos: facturas, pagos, notas de crédito,
reversiones y saldo inicial.

El cliente **ya trabajó la planilla a mano**:

- Reordenó filas para dejar cada pago al lado de su factura (p. ej. filas 66-67, 72-73 y 75-76, que
  quedaron fuera del orden por fecha).
- Agregó subtotales y una diferencia: Haber 72.292.641 − Debe 66.552.872 = **saldo 5.739.769**, más
  otros cortes con `SUBTOTAL`.

Sin historial del ticket: el MCP de tickets no está conectado.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Que `NRO_COMPROBANTE_ASOCIADO` muestre, en los pagos, la factura de compra que cancelan. |
| **Solución implícita** | Sí: reutilizar una columna existente del informe contable. |
| **Objetivo / necesidad** | "Conciliar Compras contra Contabilidad". Por el adjunto, en concreto: explicar el saldo de la cuenta Proveedores de un tercero, es decir, qué facturas siguen abiertas y cuál pago canceló cuál. Hoy lo hacen emparejando a mano. |
| **Contexto y motivo** | Usuarios de Tesorería y Contabilidad (CRINCON entre los que cargan pagos). Conciliación de la cuenta de proveedores tercero por tercero. |
| **Reglas o restricciones citadas** | Supuesto implícito: cada pago cancela **una** factura identificable. |
| **Apertura** | No la dejan. Lo plantean como un dato faltante. |

## Señales de alerta

- **Reutiliza una columna que ya tiene otro significado.** En los movimientos de fondos (pagos,
  reversiones), `NRO_COMPROBANTE_ASOCIADO` hoy trae el **comprobante de reversión**, y el adjunto lo
  confirma:
  - El pago P-0101-00000038 muestra A-0101-00002255, y la reversión A-0101-00002255 muestra
    P-0101-00000038.
  - Lo mismo pasa con P-0101-00003837 y A-0101-00002288.

  En las notas de crédito, la columna trae la factura que ajustan. Si se la pisa con "factura
  cancelada", se pierde el vínculo entre un pago y su reversión, justo los casos más delicados de
  conciliar.
- **Supone una relación 1 a 1 que no siempre existe.** Un pago puede cancelar varias facturas, una
  factura puede cancelarse con varios pagos, y hay pagos netos de nota de crédito. En el adjunto:
  - P-0101-00006819 por 2.114.797 = factura 33267844 (2.117.367) − NC 2.570.
  - P-0101-00012459 por 1.246.134 = factura 91117210 (1.392.613) − NC 146.479.
  - P-0101-00008892 por 2.200.095 = factura 33362994 (2.201.954) − NC 1.859.

  Una sola celda por línea contable no alcanza. Duplicar líneas rompería los totales de debe y haber
  de un informe de control contable.
- **Es un informe para un fin y se usa para otro.** Es un control o mayor contable (por cuenta,
  asiento y período, con formatos "Libro Mayor"). La necesidad es una conciliación por documento de la
  cuenta corriente de un proveedor.
- **El adjunto muestra el trabajo manual que necesitan resolver.** Lo que hacen a mano (emparejar
  pago y factura y explicar el saldo) es la necesidad real. La columna es solo el atajo que imaginan.
- **No sabemos si el dato existe.** Muchos pagos llevan el número de factura escrito a mano en el
  concepto ("PÓLIZA … FEBRERO 33416523", "PLAN COMP … MAYO 11229493"). Puede ser costumbre o puede
  ser porque el pago no queda vinculado a la factura en el sistema. Si no queda vinculado, no hay de
  dónde sacar el dato.

## Verificación en el sistema

Constatado en `workspace/PROC_LIST_CONTROL_MOV_CONTABLE.sql` y `workspace/InformeControlContable.html`
(sin VFS ni base):

- **Estructura del SP**: tiene dos bloques.
  1. Asientos de módulos (`ASIENTOS_MODULOS`): facturas y notas de crédito.
     - Con `COD_COMPROBANTE_PROVEEDOR`, `NRO_COMPROBANTE_ASOCIADO` sale de
       `COMPROBANTES_PROVEEDORES.COD_COMPROBANTE_PROV_ASOC` (la factura que ajusta una NC).
     - Si no, sale de `COMPROBANTES.NRO_COMPROBANTE_ASOCIADO_1`.
  2. Movimientos de fondos (`MOVIMIENTOS_FONDOS`): pagos, reversiones y movimientos varios.
     `NRO_COMPROBANTE_ASOCIADO` sale de `MOVIMIENTOS_FONDOS` vía `COD_MOVIMIENTO_REVERTIDO`, en los dos
     sentidos. Es decir, es el comprobante de reversión.
- **Retenciones**: el bloque de fondos ya relaciona algunos pagos con la factura de compra
  (`PROVEEDORES_RET_IVA_FUENTE` → `NRO_COMPROBANTE_BASE` / `CONCEPTO_BASE`), pero solo en las líneas de
  retención. Es un indicio de que el vínculo pago → factura existe al menos para retenciones.
- **El formulario**: usa este SP junto con `PROC_LIST_CONTROL_ASI_CONTABLE` y `PROC_MAYOR_MODULOS_DET`
  (libro mayor, agrupaciones por cuenta o asiento, saldo anterior, "Dividir el Excel en meses"). Es
  una herramienta contable general, compartida por todos los módulos, no exclusiva de Compras.

**Sin verificar** (base no disponible):

- Si los pagos a proveedores quedan vinculados a las facturas que cancelan (tabla de aplicación o
  imputación del pago), y con qué cardinalidad. Es la condición para que cualquier solución sea
  posible.
- Si ya existe una cuenta corriente o un estado de cuenta de proveedores por comprobante, o un
  informe de facturas pendientes con sus pagos aplicados (alternativa B).
- Con `JKMT_DONDE_SE_USA`: quién más consume `PROC_LIST_CONTROL_MOV_CONTABLE`, antes de tocarlo.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo / a quién afecta |
|---|---|---|---|
| A | **Lo pedido tal cual**: llenar `NRO_COMPROBANTE_ASOCIADO` de los pagos con la factura cancelada | Ver una factura al lado de cada pago | **Alto.** Pisa el vínculo de reversión. No resuelve pagos de varias facturas ni pagos netos de NC. Toca un SP contable usado por todos los módulos. |
| B | **Sin desarrollo**: usar la cuenta corriente o el informe de pendientes de proveedores, si existe y muestra facturas con sus pagos aplicados | La conciliación por documento | Bajo. Depende de que exista y de que los pagos estén aplicados a las facturas. |
| C | **Intermedia**: una **columna nueva** en este informe ("Comprobantes cancelados"), solo en los pagos, con la o las facturas concatenadas. `NRO_COMPROBANTE_ASOCIADO` no se toca. | Emparejar a simple vista en el Excel | Medio. Requiere que el vínculo exista. Agrega una columna a un informe general y lo hace más lento, porque busca las aplicaciones por cada línea. |
| D | **Orientada a la necesidad (recomendada)**: una consulta de **conciliación de cuenta de proveedor por comprobante**. Por proveedor y período: cada factura con sus NC y pagos aplicados y el saldo pendiente, más los pagos sin aplicar. El total coincide con el saldo contable de la cuenta. | Explica el saldo de la cuenta (los 5.739.769 del ejemplo) sin emparejar a mano | Bajo sobre lo existente: es una consulta nueva. Requiere que el vínculo exista. Si no existe, primero hay que asegurar que los pagos se apliquen a las facturas. |

## Mensaje al cliente

> Hola Carolina, Diego:
>
> Revisamos el Excel del informe de control contable que nos mandaron para SURA. Vimos que están
> emparejando a mano cada pago con su factura para explicar el saldo de la cuenta de proveedores
> ($5.739.769 en el ejemplo).
>
> Entendemos que lo que necesitan es **saber, por proveedor, qué facturas siguen pendientes y con qué
> pagos y notas de crédito se cancelaron las demás**, para que el saldo de Compras cierre contra el de
> Contabilidad.
>
> Les comentamos por qué no conviene usar la columna "comprobante asociado" para esto. En los pagos,
> esa columna ya se usa para indicar la **reversión** de un pago anulado (por ejemplo, P-0101-00000038
> con A-0101-00002255). Además, un pago puede cancelar varias facturas o venir neto de una nota de
> crédito, como el P-0101-00006819 por la factura 33267844 menos la NC de $2.570. Una sola columna no
> alcanza para mostrarlo bien.
>
> Les proponemos una consulta de conciliación por proveedor que liste cada factura con lo que la
> canceló y su saldo pendiente, y que totalice igual que la cuenta contable. Para confirmar:
>
> 1. ¿La conciliación la hacen proveedor por proveedor, o necesitan ver todos los proveedores juntos?
> 2. Cuando registran un pago, ¿lo aplican a las facturas que cancela, o se carga como un pago general
>    al proveedor?
> 3. ¿Les sirve una consulta aparte, o necesitan que el dato esté sí o sí en el Excel del informe
>    contable (en una columna nueva)?
> 4. ¿Necesitan ver también los pagos anticipados o los que todavía no tienen factura?
>
> Quedamos atentos.

## Pendiente

- **Cliente (Carolina Rincón / Diego Quintana)**: responder las 4 preguntas. La 2 es la más
  importante.
- **Desarrollador**:
  - Con la base disponible, confirmar si existe y cómo se registra la aplicación pago → factura de
    proveedor, con qué cardinalidad y qué cobertura en los datos de SURA.
  - Buscar una cuenta corriente o un estado de cuenta de proveedores existente (alternativa B).
  - Correr `JKMT_DONDE_SE_USA` sobre `PROC_LIST_CONTROL_MOV_CONTABLE` si se evalúa la alternativa C.
