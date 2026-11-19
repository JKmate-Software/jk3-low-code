# Acceso a la base Firebird (referencia compartida de los skills jkmate-*)

No es un skill: lo leen todos los `jkmate-*` que consultan o modifican la base.

Cada checkout declara en su `.mcp.json` local (gitignorado) dos servers del fork mcpFirebird, con
roles separados:

- **`firebird-desarrollo`**: modo base única, fijo en la base de desarrollo (la misma que usa
  `jk3-*`). Corre con `ALLOW_RAW_SQL=true`. Es el server de todo lo de DESARROLLO: consultas y
  aplicación de scripts de `db-scripts/`. Sus tools no llevan `base`.
- **`firebird-clientes`**: modo registro (`--bases <registro.json>`), sin base activa. Atiende las
  bases de testing con datos de clientes (`plenitud`, `honduras`, `tepic-test`...), para validar
  casos puntuales o comparar estructuras contra DESARROLLO.

Las tools son diferidas: cargalas con ToolSearch
(`select:mcp__firebird-desarrollo__execute-query,mcp__firebird-clientes__execute-query,mcp__firebird-clientes__list-databases`, etc.).

## Elegir el server y la base

- DESARROLLO va **siempre** por `firebird-desarrollo`, sin `base`, aunque el registro de
  `firebird-clientes` tenga un alias para esa base.
- Una base de cliente va por `firebird-clientes` con `base: "<alias>"` explícito en **cada** llamada,
  tomado de `mcp__firebird-clientes__list-databases`. Sin activa, una llamada sin `base` no tiene
  destino válido.
- Si el pedido nombra un cliente con más de un alias posible (`tepic` / `tepic-test`), preguntá cuál
  usar; no elijas vos.
- Nunca llames `use-database`.

## Consultar datos

- Una consulta por llamada a `execute-query` del server que corresponda a la base.
- Si `firebird-desarrollo` no está conectado, usá `query_database` del MCP `jk3-*` para consultas
  sobre DESARROLLO y avisá en una línea que usaste el fallback.
- Si `firebird-clientes` no está conectado, no hay sustituto (`jk3-*` solo ve DESARROLLO): informá
  que esa consulta no se puede hacer en la sesión.

## Modificar datos o estructura

- **DESARROLLO**: solo dentro del flujo de scripts de BD de `jkmate-apply` (§3): script en
  `db-scripts/<Formulario>/pendientes/`, ok explícito del programador sobre el grupo y una sentencia
  por `mcp__firebird-desarrollo__execute-query`. Si `firebird-desarrollo` no está conectado, lo corre
  el desarrollador a mano: `query_database` de `jk3-*` bloquea DDL.
- **Bases de clientes**: los scripts de `db-scripts/` nunca se ejecutan con `firebird-clientes`, y
  una ejecución en un cliente nunca mueve un archivo de `pendientes/` a `aplicados/`. El agente no
  modifica una base de cliente por iniciativa propia. Solo si el desarrollador pide explícitamente
  probar una inserción o un SP que mueve datos: mostrá la sentencia y la base (alias, host y archivo
  según `list-databases`), ejecutá solo con su ok, con `firebird-clientes` y `base` explícito. Si el
  server la rechaza (la base no admite escritura según el registro, o el server corre sin
  `ALLOW_RAW_SQL`), informalo y no busques otra vía.
- Nunca reescribas SQL para esquivar un `SECURITY_ERROR` ni actives `MCP_FIREBIRD_SKIP_SAFETY_CHECK`.

## Parámetro `change` de `execute-query` (trazabilidad de DDL)

`mcp__firebird-desarrollo__execute-query` acepta un parámetro opcional `change` (kebab-case en
minúscula, máx. 100). El fork lo fija como `USER_SESSION.OPENSPEC_CHANGE` en la conexión que corre la
sentencia, y el trigger `DDL_AUDITAR_DB` de FirebirdMigraciones lo graba en
`DB_AUDITORIA_CAMBIOS.NOMBRE_CHANGE`. Sin el parámetro, el contexto queda en `NULL`.

- **Cuándo se usa**: solo al aplicar una sentencia de un script de `db-scripts/` de un change
  (incluidos los rollback), con el nombre de ese change (`jkmate-apply` §3.3). Nunca en un `SELECT`, ni
  en consultas sueltas, ni en `firebird-clientes`.
- **Cómo saber si el server lo soporta**: mirá el schema de la tool que devuelve ToolSearch. Si
  `properties` incluye `change`, se manda; si no, no se manda (la tool tiene
  `additionalProperties: false` y la llamada fallaría). Sin soporte se aplica igual sin el parámetro y
  las filas quedan sin change, adoptables al archivar (`jkmate-archive`, paso Migración).
- El autor de la fila sale del login de sesión del fork (`FIREBIRD_LOGIN_*` en `.env`, ver
  `README.md`); sin login, queda como ANONIMO aunque lleve change.

## Comparar objetos entre DESARROLLO y un cliente

Ante "qué diferencias hay en los SP del formulario X entre desarrollo y Plenitud" o similar:

1. **Objetos a comparar**: los que nombre el desarrollador o, si nombra un formulario,
   `dependencias/dependencias.json` del formulario más `get_dependencies` de `jk3-*` (webservices →
   procedures, procedures → procedures/tablas).
2. **Definición en cada base**, con la misma consulta en `firebird-desarrollo` y en
   `firebird-clientes` con `base` del cliente: `describe-procedure` / `describe-table` /
   `describe-trigger`, o `RDB$PROCEDURE_SOURCE` / `RDB$PROCEDURE_PARAMETERS` / `RDB$RELATION_FIELDS`
   cuando haga falta el texto exacto.
3. **Resultado**: tabla por objeto (igual / distinto / solo en desarrollo / solo en el cliente) y,
   para los distintos, solo el diff relevante (parámetros, columnas, bloques de código), no el fuente
   completo. Normalizá espacios finales y saltos de línea antes de comparar para no informar falsas
   diferencias.

## Metadatos del VFS

Las tools de metadatos del MCP `jk3-*` (`get_dependencies`, `search_objects`, `extract_ddl`,
`get_constraints`, `get_indices`, `listar_*`, `consultar_*`) se siguen usando ahí: no son consultas
SQL y el VFS ya resuelve los objetos Low-Code. Cualquier `SELECT` que escribas vos sobre DESARROLLO,
incluso sobre tablas o procedures del sistema como `JKMT_DONDE_SE_USA`, va por `firebird-desarrollo`.
