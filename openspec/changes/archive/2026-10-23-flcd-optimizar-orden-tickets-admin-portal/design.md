## Context

`PROC_GET_TICKETS_ADMIN_PORTAL` tiene un único `FOR SELECT ... ORDER BY <4 expresiones CASE> INTO
... DO SUSPEND`. El `ORDER BY` combina dos switches booleanos (`P_ORDEN_DESC`, `P_ORDEN_POR_AGENDA`)
en 4 expresiones `CASE WHEN ... THEN D.FECHA_ORDEN END` / `CASE WHEN ... THEN (SELECT FIRST 1
E.FECHA_EVENTO ...) END`, cada una `DESC`/`ASC` según corresponda. Ver proposal.md - Why para la
medición del costo de esto (sort completo de ~34.805 candidatos en cada llamada).

El `PLAN JOIN` actual fija el acceso a `D` vía `IDX_DET_RECLAMOS_CLIENTES_FECHA` (orden físico por
`FECHA_ORDEN`), pero esa elección de acceso no habilita el optimizador a saltarse el sort cuando el
`ORDER BY` real es una expresión calculada — el PLAN decide cómo se *leen* las filas, no resuelve el
`ORDER BY` dinámico.

## Goals / Non-Goals

**Goals:**
- Que el optimizador pueda usar un índice para resolver el `ORDER BY` en al menos el caso de orden
  por fecha (el más usado: grilla por defecto, sin agenda), evitando el sort completo.
- Mantener el contrato del procedure sin cambios: mismos parámetros, mismas columnas de retorno,
  mismo resultado para cualquier combinación de parámetros.

**Non-Goals:**
- No se toca el PLAN JOIN de las tablas que no son D (R, RR, ER, CL, UD) ni el PLAN del `NOT EXISTS`
  (`IDX_DET_RECLAMOS_CLIENTES_ULT`), ya optimizados en el fix previo (fuera de este change).
- No se optimiza el orden por agenda (`P_ORDEN_POR_AGENDA = 1`) más allá de lo que ya resulta de
  separar los bloques: ese orden depende de una subconsulta correlacionada sobre `EVENTOS`
  (`FIRST 1 ... ORDER BY FECHA_EVENTO DESC`) que no tiene un índice directo por reclamo+fecha a nivel
  del resultado final, así que seguirá con sort explícito aunque ya no compita con el caso por fecha.
- No se migra la paginación real (P_CANTIDAD alto para "traer todo") ni se cambia el resto de la
  lógica de columnas (EVENTOS, comprobantes, agenda activa).

## Decisions

**Partir el único `FOR SELECT` en 2 bloques `IF/ELSE` según `COALESCE(:P_ORDEN_POR_AGENDA, 0)`, cada
uno con `ORDER BY` literal de 2 ramas (`DESC`/`ASC` según `COALESCE(:P_ORDEN_DESC, 1)`), en vez de 4
bloques separados o de reescritura dinámica.**

Alternativas consideradas:
- **4 bloques completos (uno por combinación `P_ORDEN_DESC` × `P_ORDEN_POR_AGENDA`)**: el `ORDER BY`
  por agenda ya depende de una subconsulta (no de una columna indexable), así que separar asc/desc
  ahí no gana nada sobre dejarlo como una única expresión `CASE ... END ASC/DESC` dentro de ese
  bloque — solo duplicaría código sin beneficio de performance. Descartado: se usan 2 bloques (por
  fecha / por agenda), y dentro del bloque por fecha sí se separan las 2 ramas de orden porque ahí
  el índice sí aplica.
- **`EXECUTE STATEMENT` armando el SQL dinámicamente con el `ORDER BY` correcto**: evita la
  duplicación de código, pero pierde el chequeo de sintaxis en tiempo de compilación del SP, hace
  más difícil mantener el `PLAN` explícito (hay que repetirlo igual dentro del string), y en Firebird
  3 el SQL dinámico no participa del plan de ejecución visible por las tools de este repo
  (`get-execution-plan` ya no expone plan vía el driver Node; con `EXECUTE STATEMENT` tampoco lo
  expondría `isql`). Descartado por la complejidad de mantenimiento y debugging que agrega frente a
  la ganancia.
- **Dejar el `CASE` único actual**: es el estado hoy, con el costo medido en proposal.md - Why.
  Descartado porque es exactamente lo que este change busca resolver.

Dentro de cada bloque se repite el mismo `SELECT` list, mismos `JOIN`s y mismo `PLAN JOIN` que el
procedure actual (sin cambios) — solo cambia la cláusula `ORDER BY` y, en el bloque por fecha, el
`PLAN JOIN` puede declarar explícitamente el orden de acceso por `D` vía
`IDX_DET_RECLAMOS_CLIENTES_FECHA` aprovechando que ahora el `ORDER BY` coincide literalmente con esa
columna.

## Risks / Trade-offs

- **[Riesgo] Duplicación de ~80 líneas de SQL (el mismo `SELECT` list, 2 veces)** → cualquier cambio
  futuro a una columna de salida o a un filtro del `WHERE` debe replicarse en los 2 bloques.
  Mitigación: dejar un comentario en el header del SP marcando que los 2 bloques deben mantenerse
  sincronizados, y validar con `compilar_y_previsualizar` + una lectura cruzada de ambos bloques como
  parte de las tasks.
- **[Riesgo] Que el optimizador igual no elimine el sort en el bloque por fecha** (por ejemplo, si
  Firebird 3 decide igual materializar por el `LEFT JOIN`/subconsultas correlacionadas en el SELECT
  list) → el `get-execution-plan` del driver Node no expone el plan real (limitación ya encontrada en
  esta sesión); la validación es por tiempo medido (`analyze-query-performance`), no por plan
  inspeccionado. Mitigación: la task de validación compara tiempos antes/después con la misma
  herramienta y mismos parámetros usados en este proposal: si no hay mejora medible, se documenta en
  la task y se evalúa revertir (el `CREATE OR ALTER` previo queda en rollback/).
- **[Trade-off] Se resuelve el caso más común (orden por fecha) pero no el de agenda** → aceptado
  explícitamente en Non-Goals: el de agenda depende de una subconsulta sin índice directo aplicable
  al resultado final, igual que hoy.

## Migration Plan

- `CREATE OR ALTER PROCEDURE` (no destructivo a nivel de datos, mismo contrato) — rollback es
  recompilar con el cuerpo actual, ya resguardado en
  `db-scripts/misTicketsInterno/rollback/20261023-optimizar-get-tickets-admin-portal-indice-ultimo-detalle-rollback.sql`
  como base (ese rollback ya tiene el `ORDER BY` con `CASE` + el `PLAN` con el índice nuevo; este
  change necesita su propio rollback con el cuerpo que resulte de aplicar el fix de índice, antes de
  este cambio).
- Sin migración de datos ni cambio de esquema.
