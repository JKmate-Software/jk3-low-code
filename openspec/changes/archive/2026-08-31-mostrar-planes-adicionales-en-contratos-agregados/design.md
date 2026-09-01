## Context

`PROC_GET_CONTRATOS_AGREGADOS` es un procedure con dos ramas UNION (ver proposal.md - Why) que
hoy cubren únicamente el alta de un integrante nuevo, leyendo de `CONFIG_CUOTA_PER_CLIENTES` /
`CONFIG_CUOTA_PER_CLI_TEMP`. Cada rama hace `JOIN` contra `PRE_CONFIG_PENDIENTES` por
`FECHA_INGRESO = CAST(P.FECHA_HORA_LLENADO AS DATE)` y aplica los mismos 5 filtros de entrada
(`PCOD_EMPRESA`, `PFECHA_DESDE`, `PFECHA_HASTA`, `PESTADO`, `PCOD_CONFIGURACION`).

Confirmé la relación estructural entre las tablas de "plan adicional individual":
- `CONFIG_CLIENTE_SERV_ADIC[_TEMP]` tiene FK `(COD_CLIENTE, COD_CONFIGURACION, ORDEN)` hacia
  `CONFIG_CUOTA_PER_CLIENTES` — es decir, `ORDEN` identifica al integrante (mismo valor que su fila
  de agregado), y `ORDEN_DET_CFG` (autoincremental por cliente, generado en `PROC_INSERT_ADIC`)
  identifica cuál de sus planes adicionales es.
- Ambas tablas tienen `FECHA_ALTA` (poblada por `PROC_INSERT_ADIC` con `CURRENT_DATE` si no se
  manda), simétrica a `FECHA_INGRESO` en las tablas de agregado nuevo.
- La migración de `_TEMP` a la definitiva la hace `ACT_CONFIG_DESDE_TEMP` (fuera del alcance de
  este change, no se toca).

## Goals / Non-Goals

**Goals:**
- Agregar 2 ramas UNION a `PROC_GET_CONTRATOS_AGREGADOS`, simétricas a las 2 existentes, para
  planes adicionales individuales autorizados y pendientes.
- Agregar una columna de salida (`TIPO_AGREGADO`) que distinga ambos tipos de fila.
- Reflejar esa columna en `GRILLA_AGREGADOS` (y, si aplica, en el reporte `reporteContratosAgregados`).

**Non-Goals:**
- No se corrige ningún bug preexistente de las 2 ramas actuales de "agregado nuevo" (ver Riesgos —
  hay un patrón cuestionable en la rama pendiente actual que decidimos NO replicar, pero tampoco
  corregir en la rama existente).
- No se cubre el caso grupal (`PROC_INSERT_ADIC_GRUPAL`) — confirmado fuera de alcance.
- No se modifica `clickPlanAdicInd()`, `PROC_INSERT_ADIC` ni `ACT_CONFIG_DESDE_TEMP` — este change
  solo lee lo que esos flujos ya escriben.

## Decisions

### Nombre y valores de `TIPO_AGREGADO`
Se agrega como último campo de salida (para no romper por posición ningún consumidor existente que
dependa de los primeros N campos por índice). Valores literales fijos por rama:
- Ramas 1/2 (agregado nuevo): `'Agregado nuevo'`.
- Ramas 3/4 (plan adicional individual): `'Plan adicional'`.

Alternativa descartada: un campo booleano/`SMALLINT` (`ES_PLAN_ADICIONAL`). Se prefiere el texto
porque `GRILLA_AGREGADOS` lo puede mostrar directo sin traducir un código, y es consistente con
cómo `ESTADO`/`ESTADO_COTIZACION` ya viajan como texto en este mismo procedure.

### Anti-join de la rama "pendiente sin autorizar" (rama 4)
La rama 2 existente (agregado nuevo pendiente) excluye lo ya autorizado con:
```sql
LEFT JOIN CONFIG_CUOTA_PER_CLIENTES CCC ON CCC.COD_CONFIGURACION = P.COD_CONFIGURACION
...
WHERE CCC.COD_CLIENTE IS NULL
```
Este anti-join solo compara por `COD_CONFIGURACION` — no por cliente/orden — así que en rigor
excluye TODO el contrato si ya hay algún agregado autorizado, no solo la fila ya migrada. Es un
comportamiento preexistente que no vamos a heredar: para la rama 4 (plan adicional pendiente) el
anti-join se escribe contra la clave completa:
```sql
LEFT JOIN CONFIG_CLIENTE_SERV_ADIC CCA
  ON CCA.COD_CLIENTE = T.COD_CLIENTE
  AND CCA.COD_CONFIGURACION = T.COD_CONFIGURACION
  AND CCA.ORDEN = T.ORDEN
  AND CCA.ORDEN_DET_CFG = T.ORDEN_DET_CFG
WHERE CCA.COD_CLIENTE IS NULL
```
para que solo excluya la fila puntual ya migrada, no todo el contrato.

### Join con el titular del contrato
Igual que las ramas existentes: `CONFIG_CUOTAS_PERIODICAS C` (por `COD_CONFIGURACION`) y
`CLIENTES TT` (por `C.COD_CLIENTE`) para `NRO_DOCUMENTO_TITULAR`/`NOMBRE_TITULAR`. El "agregado"
mostrado (`NOMBRE_AGREGADO`/`NRO_DOCUMENTO_AGREGADO`) sale de `CLIENTES CL` vía
`CSA.COD_CLIENTE`/`T.COD_CLIENTE` (el integrante existente al que se le agregó el plan) — no del
titular.

### Columna nueva en `GRILLA_AGREGADOS`
Se agrega con `agregar_columna_grilla` (tool MCP), no editando `form.json` a mano. El nombre de
columna/campo replica el del procedure (`TIPO_AGREGADO`) para no introducir un mapeo adicional.

## Risks / Trade-offs

- **[Riesgo] Duplicar el patrón de columnas por posición** en un `UNION` de 4 ramas es frágil ante
  futuros cambios → Mitigación: las 4 ramas deben mantenerse con exactamente el mismo orden de
  columnas en su `SELECT`/`INTO`; se verifica releyendo el DDL final antes de aplicar el script.
- **[Riesgo] `FECHA_ALTA` en `CONFIG_CLIENTE_SERV_ADIC_TEMP` puede ser `NULL`** si en algún flujo
  antiguo se insertó sin ese dato → Mitigación: filtrar explícitamente `WHERE T.FECHA_ALTA IS NOT
  NULL` en la rama 4 (una fila sin fecha no puede matchear contra `PRE_CONFIG_PENDIENTES` de todos
  modos, pero se deja explícito para claridad).
- **[Trade-off] No se corrige el anti-join impreciso de la rama 2 existente** (ver Decisions) para
  mantener el alcance acotado a lo pedido — queda documentado acá como hallazgo para un change
  futuro si se decide corregirlo.

## Open Questions

- Nombre final de carpeta en `db-scripts/` para el script de `PROC_GET_CONTRATOS_AGREGADOS`: el
  procedure es compartido entre `abm/contratos_agregados` y (indirectamente, como lector de datos
  que ese formulario también afecta) `100841137-modificarcontratos`. Se decide en tasks.md al
  momento de redactar el script, no cambia el enfoque de este design.
