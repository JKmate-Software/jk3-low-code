## Context

Verificado contra la base real de La Naturaleza - Paviotti SA (no contra `DESARROLLO`, cuya versión del proc es mucho más simple y no representativa de este cliente):

- `UNIR_CLIENTE_REPETIDO` ya resuelve el mismo tipo de problema para `CONTRATOS_CLIENTES` (PK compuesta `(COD_CONTRATO, COD_CLIENTE, COD_CARACTER_TITULAR)`, FK `RESTRICT` hacia `CLIENTES`): reasigna con un `UPDATE ... WHERE NOT EXISTS (...)` y borra el remanente con un `DELETE` acotado a las filas que no pudieron reasignarse.
- `CONTRATOS_FIRMAS` tiene PK compuesta `(COD_CONTRATO, COD_CLIENTE)` y `FK_CONTRATOS_FIRMAS1 (COD_CLIENTE -> CLIENTES)` en `RESTRICT`/`RESTRICT` — mismo tipo de conflicto, y el proc actual no la toca en absoluto.
- `HIST_CAMBIOS_CLIENTE` tiene PK simple (`COD_HISTORIAL`, sin composición) y su FK hacia `CLIENTES` es `CASCADE`/`CASCADE` (no `RESTRICT` como se asumió inicialmente en la tarea) — no bloquea el `DELETE FROM CLIENTES`, pero sin reasignación explícita el historial se pierde por cascada.

Ver proposal.md - Why para el detalle del error real y de la corrección de la premisa inicial sobre `HIST_CAMBIOS_CLIENTE`.

## Goals / Non-Goals

**Goals:**
- Replicar en `CONTRATOS_FIRMAS` el mismo patrón UPDATE-con-NOT-EXISTS + DELETE ya usado para `CONTRATOS_CLIENTES`, para no introducir un segundo estilo de resolución en el mismo proc.
- Resolver `HIST_CAMBIOS_CLIENTE` con un `UPDATE` simple, sin el patrón guardado (no lo necesita).

**Non-Goals:**
- Auditar o cubrir las demás tablas con FK a `CLIENTES` no contempladas por el proc (deuda técnica más amplia, ver proposal.md - Fuera de alcance).
- Cambiar la firma o el contrato de retorno de `UNIR_CLIENTE_REPETIDO`.

## Decisions

- **Reusar el patrón UPDATE-con-NOT-EXISTS + DELETE (no `MERGE`) para `CONTRATOS_FIRMAS`.** El proc ya usa ese patrón para `CONTRATOS_CLIENTES`, mismo tipo de conflicto (PK compuesta `(COD_CONTRATO, COD_CLIENTE)`). Mantener el mismo estilo dentro del mismo SP es más legible que mezclar con un `MERGE` para un solo bloque nuevo, aunque `MERGE` sería sintácticamente más corto.
  - Paso 1: `UPDATE CONTRATOS_FIRMAS SET COD_CLIENTE = :COD_CLIENTE_QUEDA WHERE COD_CLIENTE = :COD_CLIENTE_ELIMINA AND NOT EXISTS (SELECT 1 FROM CONTRATOS_FIRMAS CF2 WHERE CF2.COD_CONTRATO = CONTRATOS_FIRMAS.COD_CONTRATO AND CF2.COD_CLIENTE = :COD_CLIENTE_QUEDA)`
  - Paso 2: `DELETE FROM CONTRATOS_FIRMAS WHERE COD_CLIENTE = :COD_CLIENTE_ELIMINA` (elimina el remanente: filas cuyo `COD_CONTRATO` ya existía para `COD_CLIENTE_QUEDA` y por eso el UPDATE las saltó).
- **`HIST_CAMBIOS_CLIENTE`: UPDATE simple, sin patrón guardado.** No tiene PK/UNIQUE propia (solo `FK_HIST_CAMBIOS_CLIENTE`, `CASCADE`), así que no hay riesgo de colisión — un `UPDATE HIST_CAMBIOS_CLIENTE SET COD_CLIENTE = :COD_CLIENTE_QUEDA WHERE COD_CLIENTE = :COD_CLIENTE_ELIMINA` alcanza. Aplicar el patrón NOT-EXISTS acá sería complejidad sin beneficio. Como la FK es `CASCADE` (no `RESTRICT`), este bloque no evita un error de FK — evita que el `DELETE FROM CLIENTES` cascadee y borre el historial en silencio.
- **Ubicación de los bloques nuevos dentro del proc**: inmediatamente antes del `DELETE FROM CLIENTES` final, junto al bloque ya existente de `CONTRATOS_CLIENTES` (mismo punto lógico: "resolver todas las tablas con conflicto potencial antes del delete del cliente").

## Risks / Trade-offs

- [El proc sigue sin cubrir el resto de las ~70 tablas con FK a `CLIENTES` no auditadas] → Mitigación: fuera de alcance explícito (ver proposal.md); si aparece otro caso real bloqueado por una tabla distinta, se aborda en una tarea aparte con el mismo patrón.
- [Firebird 3 no soporta `MERGE ... WHEN NOT MATCHED THEN DELETE` en una sola sentencia] → Mitigación: no aplica, se usa el patrón de dos sentencias (UPDATE + DELETE) ya validado en el proc para `CONTRATOS_CLIENTES`.
