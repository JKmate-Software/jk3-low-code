**Tarea JKmate:** #6018 -- Automatizar ejecucion de DDL via fork propio de mcpFirebird (reemplazo de flujo manual db-scripts/pendientes)

## Why

La regla "Seguridad de datos" (`CLAUDE.md`) y `db-scripts/README.md` obligan a redactar todo DDL/INSERT
en `db-scripts/<Formulario>/pendientes/`, esperar confirmación del programador y recién ahí aplicarlo.
La validación humana del SQL se mantiene, pero el "camino automático" que describen para después del
ok nunca se pudo usar: `query_database` del MCP `jk3-*` (ADA) bloquea DDL por diseño, así que todo
objeto de BD se terminó aplicando siempre a mano. ADA está retirando su sistema de Pedidos SQL. Es el
momento de usar un motor de escritura dedicado (el fork propio de mcpFirebird) para que, una vez que
el programador dio el ok, el agente aplique los scripts en los entornos que lo habiliten
explícitamente.

## What Changes

- Dos servers MCP de mcpFirebird con nombre fijo en el `.mcp.json` local (gitignorado) de cada
  checkout, que es de una sola instancia: `firebird-lectura` (sin `ALLOW_RAW_SQL`) y
  `firebird-escritura` (`ALLOW_RAW_SQL=true`, filtro `validateSql` activo y **nunca**
  `MCP_FIREBIRD_SKIP_SAFETY_CHECK`). La password va en texto plano en el `.mcp.json` local; ningún
  archivo versionado la contiene. Por ahora `firebird-escritura` solo se declara en DESARROLLO.
- Fail-closed sin mapeo versionado: el agente escribe solo si `firebird-escritura` está conectado en
  la sesión. Si no, el desarrollador sigue corriendo los scripts a mano.
- Nueva regla común `.claude/skills/_shared/firebird-mcp.md`: todo `SELECT` va por `firebird-lectura`
  (fallback: `query_database` de `jk3-*`), toda modificación solo por `firebird-escritura` y dentro
  del flujo de `jkmate-apply`, y las tools de metadatos del VFS (`get_dependencies`,
  `search_objects`, `extract_ddl`...) siguen en `jk3-*`. La usan `_shared/donde-se-usa.md`,
  `jkmate-document-form-ayuda` y `crear-tarea-dev`.
- `jkmate-propose` paso 4: sin cambio de fondo. El SQL se sigue escribiendo en
  `db-scripts/<Formulario>/pendientes/<nombre>.sql` para que el programador lo valide, y la task lo
  referencia. Se suma la recomendación de tasks de BD cortas e idempotentes (`CREATE OR ALTER`).
- `jkmate-apply` paso 3: la confirmación explícita del programador sigue siendo obligatoria. El ok se
  da **una vez por grupo**: el agente muestra todos los `.sql` del change que están en `pendientes/`
  (lista y contenido actual) y un solo ok autoriza a correrlos todos. Lo nuevo es qué pasa después:
  en un entorno con escritura habilitada, el agente ejecuta los scripts contra la instancia de
  escritura, en el orden de las tasks, sentencia por sentencia y deteniéndose en el primer error, y
  mueve cada script aplicado a `aplicados/<AAAAMMDD>-<nombre>.sql` con un encabezado de trazabilidad.
  Sin escritura habilitada, el desarrollador los corre a mano (flujo actual).
- Se actualizan `db-scripts/README.md` y `CLAUDE.md` (sección "Seguridad de datos"), y se crea
  `docs/automatizacion-modificaciones-bd.md`, que la tarea cita como documento de diseño y que hoy no
  existe.
- Desvío respecto de la tarea: la tarea pide ejecutar "en una transacción (execute-batch-queries)",
  pero en el fork `execute-batch-queries` corre las sentencias en paralelo, cada una con su propio
  commit y sin rollback. Por decisión del desarrollador, la aplicación es **secuencial con parada al
  primer error** (ver design.md).

## Capabilities

### New Capabilities
- `flujo-agente/aplicacion-cambios-bd`: cómo un change de OpenSpec lleva un cambio de objeto de BD
  desde la propuesta hasta la base. Cubre dónde vive el SQL, cómo se confirma, cuándo admite el
  checkout escritura automática, cómo se ejecuta, cómo se registra, cuándo lo corre el desarrollador
  a mano y por qué server van las consultas.

### Modified Capabilities
_(ninguna: no hay spec previo de este flujo en `openspec/specs/`)_

## Impact

- **Código/formulario afectado**: ningún formulario. Archivos del repo:
  - `D:\Desarrollo\_Repos\Jk3OpenSpec\.mcp.json` (local, gitignorado) y `.mcp.json.example`
  - `.claude/skills/_shared/firebird-mcp.md` (nuevo)
  - `.claude/skills/_shared/donde-se-usa.md`, `.claude/skills/jkmate-document-form-ayuda/SKILL.md` y
    `.claude/skills/crear-tarea-dev/SKILL.md` (consultas por `firebird-lectura`)
  - `.claude/skills/jkmate-propose/SKILL.md` (paso 4: recomendación de idempotencia)
  - `.claude/skills/jkmate-apply/SKILL.md` (paso 3, resumen final y guardrails)
  - `db-scripts/README.md`
  - `CLAUDE.md` (secciones "Seguridad de datos" y "MCP servers")
  - `docs/automatizacion-modificaciones-bd.md` (nuevo)
- **Tools MCP para cambio estructural**: ninguna de `jk3-*`. Se suman al entorno las tools del fork
  mcpFirebird (`D:\Desarrollo\_Repos\mcpFirebird\dist\cli.js`): `execute-query` de `firebird-escritura`
  para aplicar scripts y de `firebird-lectura` para consultas (reemplaza a `query_database` salvo como
  fallback).
- **Cambios de BD**: sin cambios de esquema. La verificación usa un procedure descartable en
  DESARROLLO que se crea y se elimina.
- **Dependencias en `dependencias.json`**: ninguna.
- **Otros checkouts por instancia** (`Jk3OpenSpecLocal`, HONDURAS, etc.): reciben los skills por git,
  pero como su `.mcp.json` local no declara `firebird-escritura`, siguen con ejecución manual
  (fail-closed). Pueden declarar `firebird-lectura` contra su propia base para las consultas.
- **Riesgo conocido**: `validateSql` del fork da falsos positivos sobre DDL legítimo (`DELETE`,
  `UNION`, `;` seguido de `INSERT`/`UPDATE`; ver
  `D:\Desarrollo\_Repos\mcpFirebird\ISSUE_FILTRO_SEGURIDAD_SQL.md`). Ante un `SECURITY_ERROR` el
  script queda intacto en `pendientes/` y lo corre el desarrollador a mano; nunca se reescribe el SQL
  para esquivar el filtro.
