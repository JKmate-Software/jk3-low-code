# Validación de ticket #75203 — Factura proveedor: guardar el último Nro. Timbrado ingresado en la ficha del proveedor

**Veredicto:** Confirmar necesidad → **necesidad confirmada por el cliente (2026-11-03): alternativa C**

> Fuente: texto del ticket pegado por el desarrollador. El MCP de tickets no estaba disponible (502),
> así que no se leyó el historial, ni las notas internas, ni los adjuntos. La respuesta del cliente
> también la pegó el desarrollador (ver "Respuesta del cliente").

## Pedido literal
> "Se pide que, al grabar una factura de proveedor, el número de timbrado y su fecha de vencimiento
> ingresados se guarden como timbrado por defecto en la ficha de ese proveedor, para que la siguiente
> factura lo traiga precargado."

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | Al grabar la factura, guardar en la ficha del proveedor el Nro. Timbrado y el vencimiento ingresados. |
| **Solución implícita** | Sí: escribir en el dato maestro (la ficha) como efecto secundario de grabar un comprobante. |
| **Objetivo / necesidad** | "Evitar que el personal de compras tenga que corregir manualmente el timbrado en cada factura del mismo proveedor, y reducir el riesgo de registrar facturas con un timbrado vencido o desactualizado." Son dos necesidades: (1) que la precarga traiga el timbrado vigente y (2) no registrar facturas con un timbrado vencido. |
| **Contexto y motivo** | La precarga trae el timbrado de la ficha, que nadie actualiza (ej.: vencimiento 19/01/2018). Es recurrente: el cliente es de **Honduras**, donde el "timbrado" es el **CAI**, que la SAR autoriza por punto de emisión, con rango y fecha límite. Se renueva al agotarse el rango o al vencer, así que la ficha se desactualiza para todos los proveedores con el tiempo. |
| **Reglas o restricciones citadas** | Ninguna regla del sistema. Los criterios de aceptación definen el comportamiento: si el timbrado queda vacío o no cambia, la ficha no se toca; las facturas ya grabadas no cambian; solo se modifica el proveedor de la factura. |
| **Apertura** | No la hay explícita. El pedido está redactado con objetivo y criterios de aceptación, probablemente por el analista. |

## Señales de alerta

- **Supone una relación 1 a 1 que puede ser 1 a N**: el pedido da por hecho que cada proveedor tiene
  un solo timbrado vigente. Un proveedor puede tener varios a la vez, por ejemplo uno por
  establecimiento o punto de expedición, o uno para factura electrónica y otro para preimpresa. En el
  sistema, el timbrado de un proveedor vive en `TALONARIOS` (`COD_PROVEEDOR`, `TIMBRADO`/`CAI`,
  `FECHA_VENCIMIENTO`, `PUNTO_VENTA`, `NRO_ESTABLECIMIENTO`), que es 1 a N por diseño. Si "gana la
  última factura", la precarga se alterna entre timbrados y el problema se repite con otra cara.
  **Confirmado por el cliente**: el CAI varía según el punto de facturación y un proveedor tiene varios.
- **La solución beneficia a un caso pero cambia el comportamiento para todos**: `NRO_CAI` y
  `FECHA_VENCIMIENTO_CAI` de `COMPROBANTES_PROVEEDORES` son los mismos campos que usan el timbrado
  de Paraguay y el CAI de Argentina y de Honduras (`TALONARIOS` tiene `CAI` y `TIMBRADO`). Si el
  cambio no se acota por país o por parámetro, cambia el comportamiento en todos los clientes que
  comparten el formulario.
- **Escribe un dato maestro desde una pantalla operativa**: un error de tipeo al cargar una factura
  pisa la ficha para todos los usuarios, sin rastro de quién la cambió ni desde dónde. Hoy la ficha
  solo cambia desde su propio ABM.
- **Lo pedido no cubre la segunda necesidad**: el objetivo habla de "reducir el riesgo de registrar
  facturas con un timbrado vencido", pero lo pedido no lo controla. La primera factura de cada
  proveedor con la ficha vencida sigue entrando con el timbrado de 2018 si el usuario no lo corrige.
  Lo que ataca ese riesgo directamente es una validación del vencimiento contra la fecha de la factura.

## Verificación en el sistema

Se constató en DESARROLLO:

- El formulario es **Factura proveedor**, `abm/facturaproveedor` (`COD_PROCESO_SISTEMA` 111161068),
  sin webservices linkeados en DESARROLLO. Tampoco está tomado en esta instancia, así que no se pudo
  leer su `AGENTS.md` ni sus eventos.
- `PROVEEDORES` **no tiene columnas de timbrado ni de CAI**. Esas columnas existen solo en:
  - los comprobantes: `COMPROBANTES_PROVEEDORES.NRO_CAI` / `FECHA_VENCIMIENTO_CAI`, más
    `SEMI_COMPROBANTES_PROVEEDORES` y `PRE_FACTURA_PROV`;
  - `TALONARIOS`, que tiene `COD_PROVEEDOR`, `TIMBRADO`, `CAI`, `FECHA_VENCIMIENTO`, `PUNTO_VENTA` y
    `NRO_ESTABLECIMIENTO`.

  La "ficha del proveedor" del ticket es entonces otra cosa: una columna propia de la base del
  cliente, o, más probable, el talonario del proveedor.
- `PROC_GET_COMP_PROV_TAL_NRO` lee `NRO_CAI`, `FECHA_VENCIMIENTO_CAI` y `TIPO_FACTURA_PARAGUAY` del
  comprobante: el timbrado queda grabado en cada factura, así que el último timbrado de cada proveedor
  ya se puede leer sin escribir en ningún lado.
- En DESARROLLO hay solo 2 talonarios de proveedor (1 con timbrado) y ningún proveedor con más de un
  timbrado desde 2025: estos datos no sirven para medir el 1 a N.

Quedó sin verificar:

- De dónde sale hoy la precarga (qué evento y qué SP, y si lee de `TALONARIOS` o de una columna del
  cliente).
- Si existe alguna validación del vencimiento del timbrado al grabar.
- Cuántos proveedores del cliente facturan con más de un timbrado (o talonario) a la vez. Hay que
  consultarlo en la base del cliente con `firebird-clientes`, que no conectó en esta sesión.
- El historial del ticket. El cliente es de **Honduras** (lo dijo en su respuesta); el análisis
  original suponía Paraguay por el término "timbrado".

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo | A quién afecta |
|---|---|---|---|---|
| A | **Lo pedido tal cual**: al grabar, se pisa el timbrado de la ficha o del talonario del proveedor | La precarga trae el último timbrado usado | Con varios timbrados por proveedor, la precarga se alterna. Un tipeo erróneo pisa el dato maestro sin auditoría. Si no se acota, cambia el comportamiento para los clientes con CAI (Argentina/Honduras). No controla los vencidos. | Todos los usuarios del formulario y, sin parámetro, todos los clientes |
| B | **Sin desarrollo**: actualizar por soporte o por el ABM los timbrados vencidos de las fichas | Sana el dato hoy | Se vuelve a vencer en la próxima renovación: es una corrección recurrente, no una solución | Solo los datos del cliente |
| C ⭐ | **Precargar desde la última factura grabada del proveedor** (si hay varios timbrados, la del mismo establecimiento y punto de expedición, tomados del prefijo del número de comprobante), con la ficha o el talonario como respaldo si no hay facturas previas. Más un **aviso al grabar si el timbrado está vencido** a la fecha de la factura | Las dos necesidades: precarga vigente y control de vencidos. No escribe en el dato maestro | Un tipeo erróneo se arrastra a la siguiente factura, aunque no pisa la ficha y la corrige la próxima carga. Implica decidir si el aviso es bloqueante | Solo la precarga y la grabación de Factura proveedor; se puede acotar por país o por parámetro |
| D | **Lo pedido con resguardos**: escribir en la ficha solo si el vencimiento nuevo es posterior al guardado y el timbrado no está vencido, más el mismo aviso de vencido | Cumple el criterio literal de "la ficha queda actualizada" | Sigue siendo 1 a 1 y sigue escribiendo el maestro desde una pantalla operativa | Igual que A, acotado |

Recomendada: **C**, salvo que el cliente use el timbrado de la ficha para algo más que la precarga.
En ese caso, **D**.

**Confirmada: C**, con el aviso de vencido **no bloqueante** ("que nos avise"). La precarga va por
proveedor + punto de facturación, no por proveedor solo.

## Respuesta del cliente (2026-11-03)

> "Con las consultas aqui en honduras los timbrados varian segun el punto de facturacion y nosotros
> lo conocemos como CAI, y un prveedor puede tener diferentes puntos de facturacion, por eso lo
> editamos. 2. el timbrado lo usamos por que ese amarra ala facturacuion unica del proveedor. 3 si
> nos gustaria que nos avise cuando ests vencido. 4 Si"

| Pregunta | Respuesta | Implicancia |
|---|---|---|
| 1. ¿Más de un timbrado por proveedor? | Sí: el CAI varía por punto de facturación y un proveedor tiene varios. Por eso hoy lo editan a mano. | Se descartan A y D (1 a 1). La precarga se resuelve por proveedor + punto de facturación. |
| 2. ¿Usan el timbrado de la ficha para otra cosa? | "Lo usamos porque amarra a la facturación única del proveedor". | Explica por qué el CAI se registra en cada factura (requisito fiscal), no un uso de la ficha. Junto con la respuesta 4, no hace falta actualizar la ficha. |
| 3. Si está vencido, ¿avisar o bloquear? | Avisar. | Aviso no bloqueante al grabar si `FECHA_VENCIMIENTO_CAI` < fecha de la factura. |
| 4. ¿Sirve precargar desde la última factura sin tocar la ficha? | Sí. | Alternativa C confirmada. |

Criterios de aceptación del ticket que cambian con C:

- "La ficha del proveedor queda con el número y vencimiento nuevos" → **se reemplaza** por: la
  siguiente factura del mismo proveedor **y punto de facturación** precarga el CAI y el vencimiento
  de la última factura grabada para ese punto.
- Se mantienen: las facturas ya grabadas no cambian y no se tocan los demás proveedores. Los
  criterios de "timbrado sin cambiar" y "timbrado vacío" ya no aplican, porque no se escribe la
  ficha.
- Nuevo: aviso (no bloqueante) al grabar si el CAI está vencido a la fecha de la factura.

## Mensaje al cliente

> Hola, gracias por el detalle. Entendemos que lo que necesitan es que, al cargar una factura de
> proveedor, el timbrado y su vencimiento vengan ya con el dato vigente, sin corregirlo a mano cada
> vez, y que no se registren facturas con un timbrado vencido.
>
> Antes de avanzar queremos confirmar un par de cosas. Guardar automáticamente en la ficha del
> proveedor el último timbrado cargado funciona bien si cada proveedor tiene un único timbrado. Si
> alguno les factura con más de uno (por ejemplo, desde distintas sucursales o con factura
> electrónica y preimpresa), la ficha cambiaría de una factura a otra y el problema volvería a
> aparecer. Además, un error de tipeo en una factura quedaría guardado en la ficha.
>
> Lo que proponemos es que la factura traiga directamente el timbrado de la última factura grabada de
> ese proveedor (de la misma sucursal, si factura desde varias), y que el sistema avise al grabar si
> el timbrado está vencido a la fecha de la factura. Para eso nos ayudaría que nos confirmen:
>
> 1. ¿Tienen proveedores que les facturen con más de un timbrado a la vez? (Sí / No / No sabemos)
> 2. ¿Usan el timbrado de la ficha del proveedor para algo más que precargar la factura, por ejemplo
>    un informe o un control? (Sí, para… / No)
> 3. Si el timbrado está vencido a la fecha de la factura, ¿prefieren que el sistema solo avise o que
>    no permita grabar? (Solo avisar / No permitir)
> 4. ¿Les sirve que se precargue el timbrado de la última factura, aunque la ficha del proveedor no
>    se modifique? (Sí / No, necesitamos que la ficha quede actualizada)

## Pendiente

- ~~Respuesta del cliente a las preguntas 1 a 4~~ → respondido el 2026-11-03: alternativa C, aviso
  no bloqueante.
- Traer el historial y los adjuntos del ticket cuando vuelva el MCP de tickets (lo hace el
  desarrollador o se reintenta este skill).
- Para la exploración (`jkmate-explore`), en la base de Honduras (`firebird-clientes`):
  - Cómo se identifica el punto de facturación en la factura del proveedor: ¿sale del prefijo del
    número de comprobante (formato SAR `000-001-01-00000001`: establecimiento, punto de emisión, tipo
    de documento) o de un talonario del proveedor (`TALONARIOS.PUNTO_VENTA`/`NRO_ESTABLECIMIENTO`)?
  - El orden de carga en el formulario: para precargar por punto de facturación, el número de
    comprobante (o el talonario) se carga antes que el CAI. Si hoy el CAI se precarga al elegir el
    proveedor, habría que mover la precarga al cambio del número.
  - Dónde está hoy el "timbrado por defecto de la ficha", de qué evento o SP sale la precarga, y qué
    se precarga cuando el punto de facturación es nuevo (respaldo: el dato actual o vacío).
  - Cómo acotar el cambio para que no afecte a los clientes de Argentina ni de Paraguay (parámetro o
    país).
