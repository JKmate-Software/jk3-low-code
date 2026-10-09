# Acceso a la base Firebird (referencia compartida de los skills jkmate-*)

No es un skill: lo leen todos los `jkmate-*` que consultan o modifican la base.

Cada checkout declara en su `.mcp.json` local (gitignorado) los servers mcpFirebird que apuntan a su
propia base, siempre con estos dos nombres:

| Server | Uso | Config |
|---|---|---|
| `firebird-lectura` | Consultas: `SELECT`, procedures seleccionables | sin `ALLOW_RAW_SQL` |
| `firebird-escritura` | Modificaciones: DDL e `INSERT`/`UPDATE`/`DELETE` | `ALLOW_RAW_SQL=true`; solo en checkouts con escritura habilitada (hoy, DESARROLLO) |

Las tools son diferidas: cargalas con ToolSearch (`select:mcp__firebird-lectura__execute-query`, etc.).

## Consultar datos

- Usá `mcp__firebird-lectura__execute-query`, una consulta por llamada.
- Si `firebird-lectura` no está conectado, usá `query_database` del MCP `jk3-*` y avisá en una línea
  que usaste el fallback.
- Nunca uses `firebird-escritura` para consultar.

## Modificar datos o estructura

- Solo con `firebird-escritura` y solo dentro del flujo de scripts de BD de `jkmate-apply` (§3):
  script en `db-scripts/<Formulario>/pendientes/`, ok explícito del programador sobre el grupo y una
  sentencia por `execute-query`.
- Si `firebird-escritura` no está conectado, no hay fallback: lo corre el desarrollador a mano.
  `query_database` de `jk3-*` bloquea DDL, y `firebird-lectura` no se usa para escribir.

## Metadatos del VFS

Las tools de metadatos del MCP `jk3-*` (`get_dependencies`, `search_objects`, `extract_ddl`,
`get_constraints`, `get_indices`, `listar_*`, `consultar_*`) se siguen usando ahí: no son consultas
SQL y el VFS ya resuelve los objetos Low-Code. Cualquier `SELECT` que escribas vos, incluso sobre
tablas o procedures del sistema como `JKMT_DONDE_SE_USA`, va por `firebird-lectura`.
