## Context

`PROC_GET_DET_PEND_COB_SERV_SEP` hoy arma el detalle con un `UNION ALL` de dos fuentes y agrupa
todo por `COD_SERVICIO_SEPELIO`:
- Rama A: comprobantes directos pendientes sin crédito (`COD_CREDITO IS NULL`).
- Rama B: cuotas impagas de créditos asociados a un comprobante del servicio.

Verificado contra datos reales de esta instancia: hoy existen servicios con cuotas impagas de más
de un `COD_CREDITO` (ej. servicio con créditos `16603`/`17377`, cada uno de una factura distinta;
servicio con créditos `18860`/`18862`, ídem). El desarrollador confirmó que en ese caso quiere **una
fila por crédito**, no una fila agregada por servicio — ver proposal.md.

`gridDetallePendCobro` (`COD_PROCESO_SISTEMA_CONTROL 11258263`) tiene hoy `COD_SERVICIO_SEPELIO`
como columna oculta con `CLAVE_PRIMARIA: 1` (clave de fila para el motor de grillas). Con el nuevo
grain esa columna deja de ser única por fila.

## Goals / Non-Goals

**Goals:**
- Que cada fila de la grilla identifique un único crédito (o la porción sin crédito) con su propio
  estado de deuda.
- Mantener sin cambios el significado de los campos ya existentes (`CODIGO`, `FECHA_INICIO`,
  `FALLECIDO`, `MONTO`) para no romper al único consumidor existente del procedure (el propio
  evento `pendienteCobroBtn_CLICK`, vía `FORM_SCRIPTS`).

**Non-Goals:**
- No se dividen en varias filas los comprobantes directos sin crédito (rama A) aunque un servicio
  tenga más de uno — siguen agregados en una sola fila, igual que hoy, porque no tienen estado de
  deuda que diferenciarlos.
- No se cambia el criterio de qué servicios entran o salen del detalle (`PENDIENTE = 1`,
  `ANULADO = 0`, cuotas sin `FECHA_PAGO`/`FECHA_RENDICION`) — eso ya está resuelto y no es parte de
  este change.

## Decisions

### Nuevo campo de salida `ESTADO_DEUDA`, texto ya resuelto (no el código)
Se agrega `ESTADO_DEUDA VARCHAR(50)` (mismo ancho que `ESTADOS_DEUDAS.ESTADO`), resuelto vía
`CREDITOS.COD_ESTADO_DEUDA -> ESTADOS_DEUDAS.ESTADO`. Se sigue el mismo patrón que ya usa este
procedure para `FALLECIDO` y `MONTO`: expone directamente el valor para pintar en pantalla, no un
código crudo que el cliente tendría que resolver con otra consulta. No se agrega `COD_ESTADO_DEUDA`
como campo separado porque no hay ningún uso previsto de filtrar/ordenar por código en el cliente.

### Grain de filas: por crédito en la rama de cuotas, agregado en la rama sin crédito
El `GROUP BY` de la rama B pasa de `COD_SERVICIO_SEPELIO` a `(COD_SERVICIO_SEPELIO, COD_CREDITO)`.
La rama A sigue agrupada solo por `COD_SERVICIO_SEPELIO` (no tiene `COD_CREDITO`, no hay estado que
diferenciar). El `UNION ALL` final ya no agrupa todo junto por servicio — cada rama mantiene su
propio grain y se concatenan los resultados.

**Alternativas consideradas:**
- *Agregar un único estado "representativo" por servicio* (el crédito con mayor pendiente, o el
  estado "más crítico"): descartada por decisión explícita del desarrollador — con facturas/
  créditos independientes del mismo servicio, perder la distinción entre ellos esconde información
  real (ej. un crédito al día y otro en mora del mismo servicio).
- *Concatenar los estados distintos en un solo campo de texto*: descartada por el desarrollador a
  favor de filas separadas, más legible y consistente con que cada crédito ya es una entidad
  independiente (factura propia, cuotas propias).

### Nueva clave de fila: campo calculado `ID_FILA`, con fallback negativo para la fila sin crédito
Se agrega un campo de salida `COD_CREDITO INTEGER` (nulo en la fila de rama A, informativo) y un
campo de salida adicional `ID_FILA INTEGER` con `COALESCE(COD_CREDITO, -COD_SERVICIO_SEPELIO)`. Ese
`ID_FILA` es el que se usa como clave oculta de la grilla (`CLAVE_PRIMARIA: 1`), en vez de
`COD_SERVICIO_SEPELIO` solo, que ya no es único cuando un servicio tiene más de un crédito.
`COD_CREDITO` es siempre positivo (generador de `CREDITOS`), así que `-COD_SERVICIO_SEPELIO` no
puede colisionar con ningún `COD_CREDITO` real, y tampoco colisiona entre sí porque cada servicio
aporta como máximo una fila de rama A. Se mantiene `COD_CREDITO` separado de `ID_FILA` (en vez de
reusar `COD_CREDITO` con el valor negativo) para no falsear su significado de negocio: `COD_CREDITO`
sigue siendo "el crédito real, o ninguno", mientras `ID_FILA` es puramente técnico. `COD_SERVICIO_SEPELIO`
se mantiene como columna oculta informativa (ya no como clave), sin impacto para el evento
`pendienteCobroBtn_CLICK`, que solo pinta la grilla y no lee esa clave.

**Alternativa considerada:** generar una clave sintética por `ROW_NUMBER()`/contador en el propio
procedure. Descartada porque Firebird 3 no tiene `ROW_NUMBER()` nativo sencillo en PSQL y el
`COALESCE` propuesto ya garantiza unicidad sin lógica extra.

## Risks / Trade-offs

- **[Riesgo] Alguna lógica futura fuera de este form podría asumir que `COD_SERVICIO_SEPELIO` es
  único por fila del detalle** → Mitigación: `JKMT_DONDE_SE_USA` solo encontró este mismo formulario
  como consumidor del procedure (ver proposal.md - Impact); si en el futuro se linkea desde otro
  lado, revisar este design.md.
- **[Riesgo] Un servicio con varias filas en la grilla puede leerse como "varios servicios
  distintos"** si el usuario no repara en que CODIGO/FECHA_INICIO/FALLECIDO se repiten →
  Mitigación: es el comportamiento pedido explícitamente por el desarrollador (ver proposal.md);
  no se agrega agrupamiento visual adicional en este change por no estar en el alcance pedido.
