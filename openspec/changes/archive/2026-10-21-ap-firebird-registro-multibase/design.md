# Design

## Context

- mcpFirebird 2.10.0 (`D:\Desarrollo\_Repos\mcpFirebird`, spec `openspec/specs/database-registry`)
  tiene dos modos: base única (`--host/--port/--database/--user`, password de `FIREBIRD_PASSWORD`) y
  registro (`--bases`, que agrega el parámetro opcional `base` a todas las tools y expone
  `list-databases` / `use-database`). `ALLOW_RAW_SQL` es por proceso, no por base. Sin
  `ALLOW_RAW_SQL`, `execute-query` rechaza INSERT/UPDATE/DELETE/DDL pero deja pasar lo que empieza
  con `EXECUTE` (`EXECUTE PROCEDURE`, `EXECUTE BLOCK`).
- En el fork está en curso la posibilidad de declarar por base del registro si admite escritura; hasta
  que exista, la única barrera por server es `ALLOW_RAW_SQL`.
- La base de desarrollo es una sola y es la misma que usa ADA (`jk3-DESARROLLO`). Se asume que cada
  programador la configura bien en su `.mcp.json`; no se verifica la identidad de la base.
- `.gitignore` ya excluye `.mcp.json` y `.firebird-activa`; ninguno está trackeado.
- La regla canónica de acceso a la base para los skills vive en
  `.claude/skills/_shared/firebird-mcp.md`; el resto de los skills la referencian. `CLAUDE.md`,
  `README.md` y `db-scripts/README.md` la resumen. `docs/automatizacion-modificaciones-bd.md` repite
  casi todo lo anterior y solo aporta como propio los límites conocidos, el porqué y algunos detalles
  de configuración.

## Goals / Non-Goals

**Goals:**
- Que skills y docs nombren los servers reales y separen DESARROLLO (escritura, scripts) de las bases
  de clientes (consulta, comparación, pruebas puntuales a pedido).
- Mantener intacto el flujo de scripts (pendientes → ok por grupo → ejecución secuencial →
  aplicados), con destino fijo en DESARROLLO.
- Que un desarrollador nuevo pueda configurar su checkout solo con `.mcp.json.example` + README.

**Non-Goals:**
- Cambiar el código de mcpFirebird (es otro repo; los permisos por base se hacen allá).
- Verificar que `firebird-desarrollo` apunte a la misma base que `jk3-DESARROLLO` (p. ej. comparando
  `MON$DATABASE_NAME`): se asume entorno bien configurado.
- Reescribir encabezados históricos de `aplicados/`/`rollback/` ni changes archivados.
- Versionar un registro de bases compartido.

## Decisions

**D1. Dos servers por rol: `firebird-desarrollo` y `firebird-clientes`.** `firebird-desarrollo` corre
en modo base única contra la base de desarrollo, con `ALLOW_RAW_SQL=true`; `firebird-clientes` corre
en modo registro, sin `--activa`. Los skills nombran cada uno fijo (`mcp__firebird-desarrollo__*`,
`mcp__firebird-clientes__*`). Alternativa descartada: un único server `firebird` en modo registro con
base activa y escritura libre (versión anterior de este change): permite aplicar un script en la base
de un cliente con solo elegir otro alias, y DESARROLLO no es una base más del registro sino la base
de trabajo fija.

**D2. Los scripts se aplican siempre en DESARROLLO.** `jkmate-apply` no resuelve ni elige base
destino: ejecuta con `firebird-desarrollo` y muestra en la confirmación que el destino es DESARROLLO
(server `firebird-desarrollo`). No existe "cambio de base destino" ni ok por base. Pedidos de aplicar
un script en un cliente quedan fuera de `jkmate-apply` (los corre el desarrollador o se tratan como
prueba puntual, D10).

**D3. Consultas: DESARROLLO por `firebird-desarrollo`; clientes por `firebird-clientes` con `base`
explícito.** Sin base activa en `firebird-clientes`, toda llamada lleva `base: "<alias>"` tomado de
`list-databases`; si el pedido nombra un cliente con más de un alias (`tepic` / `tepic-test`), se
pregunta. Los skills no llaman `use-database`. Para DESARROLLO no se usa un alias del registro aunque
exista: siempre `firebird-desarrollo`.

**D4. Fallback `query_database` de `jk3-*` solo para DESARROLLO.** `jk3-*` está atado a su instancia;
sustituye a `firebird-desarrollo` en consultas, no a `firebird-clientes`, y nunca para aplicar
scripts (bloquea DDL).

**D5. Encabezado de `aplicados/`.** `-- Change: <change> | Task: <n.m> | Base: desarrollo | Modo:
<firebird-desarrollo o manual> | Aplicado: AAAA-MM-DD`. Se conserva `Base:` para que el formato siga
siendo comparable con los aplicados bajo la versión anterior (`Base: <alias> | Modo: firebird`) y con
los más viejos (`Server: firebird-escritura`), que quedan como están.

**D6. Passwords en variables de entorno del usuario.** El registro rechaza passwords. En modo base
única el fork toma la password de `FIREBIRD_PASSWORD`; en el registro, de `FIREBIRD_PASSWORD` o del
`passwordEnv` de cada base. Se documenta setearlas con `setx` y reiniciar VS Code/Claude Code para que
el proceso las herede; nunca en `.mcp.json`.

**D7. Ubicación del registro.** Uno por usuario, fuera del repo (sugerido
`%USERPROFILE%\.jkmate\bases-firebird.json`); el formato se referencia desde
`mcpFirebird/examples/bases-firebird.example.json`. Se recomienda no incluir la base de desarrollo en
el registro (D3: no se usa por ahí). `.mcp.json.example` usa rutas y datos placeholder.

**D8. `CLAUDE.md`.** "Seguridad de datos": después del ok, lo aplica el agente si
`firebird-desarrollo` está conectado, siempre en DESARROLLO; si no, a mano. "MCP servers": dos ítems,
`firebird-desarrollo` y `firebird-clientes`, con su rol. Sección de `databases/<base>/`: el estado
actual de un cliente se consulta con `firebird-clientes` y `base: "<alias>"`.

**D9. Eliminar `docs/automatizacion-modificaciones-bd.md` y repartir lo particular.** Mantener un
documento que duplica skills y READMEs obliga a actualizar el mismo dato en varios lugares. Reparto:
- `db-scripts/README.md`: una línea con el porqué (`query_database` de `jk3-*` bloquea DDL) y una
  sección "Límites conocidos": sin atomicidad multi-sentencia; qué sigue dando falso positivo en
  `validateSql`, con referencia a `mcpFirebird/ISSUE_FILTRO_SEGURIDAD_SQL.md`; metadata visible al
  instante en `jk3-*` tras un DDL.
- `README.md` (sección de los servers Firebird): datos de la base de desarrollo desde la entrada de
  la instancia en `C:\jakemate\ADA_VFS\appsettings.json`; `node` contra el fork local, no `npx`;
  nunca `MCP_FIREBIRD_SKIP_SAFETY_CHECK`; verificación con `/mcp` y
  `SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE`.
- Se descarta: arquitectura/fail-closed/flujo (ya cubiertos) y la línea de origen (tarea #6018, queda
  en el change archivado `2026-09-29-ap-automatizar-ddl-mcpfirebird`).

**D10. Escritura en bases de clientes: solo a pedido explícito y fuera de `db-scripts/`.** Si el
desarrollador pide probar una inserción o un SP que mueve datos en una base de cliente, el agente
muestra la sentencia y la base (alias, host y archivo de `list-databases`) y ejecuta solo con su ok,
con `base` explícito. Si el server la rechaza (base sin escritura en el registro, o sin
`ALLOW_RAW_SQL` mientras el fork no tenga permisos por base), se informa y no se busca otra vía. Nunca
se mueve un archivo de `pendientes/` a `aplicados/` por una ejecución en un cliente.

**D11. Comparación de objetos entre desarrollo y un cliente.** Guía en `_shared/firebird-mcp.md`:
1. Objetos a comparar: los que pida el desarrollador o, si dice "los SP del formulario X",
   `dependencias/dependencias.json` del formulario + `get_dependencies` de `jk3-*` (webservices →
   procedures, procedures → procedures/tablas).
2. Fuente/estructura en cada base, con la misma consulta en los dos servers: `describe-procedure` /
   `describe-table` / `describe-trigger`, o `RDB$PROCEDURE_SOURCE` / `RDB$PROCEDURE_PARAMETERS` /
   `RDB$RELATION_FIELDS` cuando haga falta el texto exacto.
3. Resultado: tabla por objeto (igual / distinto / solo en desarrollo / solo en el cliente) y, para
   los distintos, el diff relevante (parámetros, columnas, bloques de código), no el fuente completo.
   Normalizar espacios finales y saltos de línea antes de comparar para no informar falsas diferencias.

## Risks / Trade-offs

- [El alias `desarrollo` sigue en el registro de `firebird-clientes` y se usa por error] → Regla D3
  (DESARROLLO siempre por `firebird-desarrollo`) y recomendación D7 de sacarlo del registro.
- [`firebird-clientes` sin permisos por base en el fork deja pasar `EXECUTE PROCEDURE` / `EXECUTE
  BLOCK`] → Regla D10 (solo a pedido explícito con ok); se cierra cuando el fork incorpore la
  escritura por base.
- [`firebird-desarrollo` mal configurado apuntando a otra base] → Se asume entorno bien configurado
  (Non-Goal); la confirmación de `jkmate-apply` nombra el server y la base.
- [Otros desarrolladores con `.mcp.json` viejo (`firebird-lectura` o `firebird`)] → Sus skills caen al
  fallback `jk3-*` o a manual: no rompe. El README incluye una sección de migración.
- [Variables de entorno no heredadas por el proceso de Claude Code] → El fork nombra la variable
  faltante en el error; el instructivo indica reiniciar el editor tras `setx`.

## Migration Plan

1. Actualizar `_shared/firebird-mcp.md` (fuente canónica) y después los consumidores.
2. Actualizar ejemplos e instructivos.
3. Ajustar el `.mcp.json` local (dos servers) y borrar `.firebird-activa`, con ok del desarrollador.
4. Verificación: `grep` de nombres de server viejos y de `.firebird-activa` fuera de `aplicados/`,
   `rollback/`, `changes/archive/` y del propio change sin resultados; prueba de lectura
   `SELECT CURRENT_TIMESTAMP FROM RDB$DATABASE` en `firebird-desarrollo` y en `firebird-clientes` con
   `base` de un cliente.
5. Rollback: `git revert` de los archivos versionados y volver el `.mcp.json` local al server único.
