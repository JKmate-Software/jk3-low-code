## Context

Motivación: ver proposal.md, sección Why. Requisitos: `specs/flujo-agente/aplicacion-cambios-bd/spec.md`.

Estado actual relevante:

- Cada instancia JK3 tiene su propio checkout del repo (`Jk3OpenSpec` → DESARROLLO,
  `Jk3OpenSpecLocal` → LOCAL, etc., según `SpecsPath` de `C:\jakemate\ADA_VFS\appsettings.json`), con
  un `.mcp.json` **gitignorado** que declara un único server `jk3-<Instancia>`. Cualquier archivo
  versionado (skills, `CLAUDE.md`) llega igual a todos los checkouts, incluidos los de producción; lo
  único propio de cada checkout es su `.mcp.json`.
- El fork mcpFirebird (`D:\Desarrollo\_Repos\mcpFirebird\dist\cli.js`) ya se usa en
  `FirebirdMigraciones` vía `node dist/cli.js --host ... --database ...`. Tiene dos candados:
  `ALLOW_RAW_SQL !== 'true'` bloquea toda escritura (`dist/tools/database.js:72`), y `validateSql`
  (`dist/utils/security.js`) filtra sentencias "inseguras" salvo que se active
  `MCP_FIREBIRD_SKIP_SAFETY_CHECK`.
- `execute-batch-queries` (`dist/db/queries.js:605`) ejecuta hasta 20 sentencias en tandas
  concurrentes de `maxConcurrent` (5 por defecto), cada una por separado, sin transacción compartida y
  sin cortar ante un error.
- `validateSql` tiene falsos positivos documentados sobre DDL legítimo (`ISSUE_FILTRO_SEGURIDAD_SQL.md`
  del fork).
- Hoy el SQL de un change ya se escribe en `db-scripts/<Formulario>/pendientes/` y se ejecuta solo con
  confirmación explícita del programador, pero en la práctica siempre lo corre él a mano porque
  `query_database` de `jk3-*` bloquea DDL.

## Goals / Non-Goals

**Goals:**
- Que un checkout de producción nunca pueda aplicar DDL automáticamente, aunque reciba por git los
  mismos skills.
- Que toda consulta SQL use un server de solo lectura, separado del de escritura.
- Que lo que se ejecuta sea exactamente lo que validó el programador.
- Que, una vez dado el ok, el agente pueda aplicar los scripts sin que el programador tenga que
  correrlos a mano (en los entornos habilitados).

**Non-Goals:**
- Sacar la validación humana del SQL: la confirmación explícita se mantiene.
- Atomicidad multi-sentencia: el fork no la ofrece y no se modifica en este change.
- Corregir los falsos positivos de `validateSql`: se gestiona en el repo del fork.
- Cambiar las tools de metadatos del VFS: `extract_ddl`, `get_dependencies`, `search_objects`, etc.
  de `jk3-*` siguen igual (D9).

## Decisions

### D1. Servers con nombre fijo por checkout, sin mapeo de entornos

Cada checkout es de una sola instancia y su `.mcp.json` (gitignorado) ya apunta a la base de esa
instancia. Por eso los dos servers mcpFirebird se llaman siempre igual, `firebird-lectura` y
`firebird-escritura`, y los skills los nombran directamente, sin resolver el entorno ni leer un mapeo.
*Alternativa descartada*: un `mcp-firebird.json` versionado que mapeaba el alias del server `jk3-*` a
nombres de server por entorno (`firebird-desarrollo-*`). Duplicaba lo que ya expresa el `.mcp.json`
local y sumaba un archivo más para mantener, sin agregar seguridad (la barrera real es D2).
*Alternativa descartada*: una variable `ENTORNO` en `.env`. Se desincroniza fácilmente del `.mcp.json`
real y agrega un punto más donde equivocarse con producción.

### D2. Condición fail-closed: `firebird-escritura` conectado

La escritura automática exige que el server `firebird-escritura` esté conectado en la sesión. Solo se
declara en el `.mcp.json` local del checkout de DESARROLLO. Los checkouts de producción reciben los
mismos skills por git, pero sin ese server siguen con ejecución manual. No hay fallback de escritura:
ni `firebird-lectura` ni `query_database` se usan para aplicar scripts.

### D3. Ejecución secuencial con `execute-query`, parada al primer error (decisión del desarrollador)

Cada sentencia se ejecuta con una llamada propia a `execute-query`, en orden (scripts en el orden de
las tasks, sentencias en el orden del script), y el proceso se corta ante el primer error: los
scripts restantes del grupo no se ejecutan. Esto reemplaza lo que pedía la tarea ("en una transacción
vía `execute-batch-queries`").
*Alternativas descartadas*: `execute-batch-queries` corre en paralelo y sigue después de un error, así
que podría crear un trigger sobre un procedure que falló. Con `maxConcurrent=1` queda en orden, pero
igual sigue después de una falla. Pedir una tool transaccional al fork bloquearía este change por una
dependencia externa. Queda como mejora futura.
*Consecuencia*: una falla a mitad de camino deja la base aplicada en parte. Por eso el reporte debe
detallar qué quedó aplicado. Conviene que cada task de BD contenga pocas sentencias y que sean
idempotentes (`CREATE OR ALTER`).

### D4. El gate es la confirmación explícita del programador, una vez por grupo (decisión del desarrollador)

El SQL de cada task de BD se sigue escribiendo en `db-scripts/<Formulario>/pendientes/<nombre>.sql`.
Antes de ejecutar, el agente muestra todos los `.sql` del change que están en `pendientes/` (la lista y
el contenido tal como está en ese momento) y pide confirmación. Un solo ok del programador autoriza a
ejecutar todo el grupo mostrado; no hace falta un ok por archivo.

- Lo que se ejecuta es exactamente el contenido confirmado.
- No valen como confirmación: la aprobación del change, un "seguí" genérico dado antes de mostrar los
  scripts, ni un ok sobre un grupo que después cambió.
- Si se modifica, agrega o quita un archivo después del ok, hace falta una confirmación nueva (puede
  ser del grupo actualizado).
- Un script que aparece más adelante en la sesión (otra task de BD) necesita su propio ok: la
  confirmación cubre lo que se mostró, no lo que venga.

*Alternativa descartada*: que la aprobación del change fuera el gate y el SQL viviera solo en
`tasks.md`/`design.md`, sin staging en `pendientes/`. Se descartó porque el programador tiene que
validar el SQL concreto antes de que toque la base.
*Alternativa descartada*: un ok por archivo. Agrega fricción sin sumar control, porque el programador
ya revisa el grupo completo.

### D5. `SECURITY_ERROR`: el script no se toca y lo corre el desarrollador

Los workarounds conocidos (partir `DELETE`, envolver en `BEGIN`/`END`, cambiar `UNION`) modifican el
DDL solo para pasar el filtro y ejecutarían algo distinto de lo que se validó (D4). Ante un rechazo,
el agente se detiene (D3), el script queda intacto en `pendientes/`, y se le pide al desarrollador que
lo corra a mano; se mueve a `aplicados/` recién cuando confirma que lo aplicó.

### D6. Empaquetado: `node` contra el checkout local del fork

`"command": "node", "args": ["D:\\Desarrollo\\_Repos\\mcpFirebird\\dist\\cli.js", ...]`, igual que en
`FirebirdMigraciones`. `npx` bajaría el paquete upstream y no el fork con los cambios propios.

### D7. Credenciales en el `.mcp.json` local (decisión del desarrollador)

La password va literal en `env.FIREBIRD_PASSWORD` de cada server mcpFirebird del `.mcp.json` local,
que está gitignorado. Va por `env` y no por `--password` para que no quede en la línea de comandos del
proceso. Host, puerto y ruta de la base salen de la entrada `DESARROLLO` de `appsettings.json` de ADA
(`DbHost`, `DbPort`, ruta de la base). Motivos: DESARROLLO es una base descartable, es más cómodo para
todos los desarrolladores, y algunos tienen varios entornos (cada uno con su checkout y su
`.mcp.json`). Además, ADA no se usa en testing ni en producción.
*Alternativa descartada*: una variable de entorno de usuario de Windows referenciada con
`${FIREBIRD_DESARROLLO_PASSWORD}`. Suma un paso por desarrollador y por entorno sin ganar protección
real sobre una base descartable.

### D8. Registro en `aplicados/`

Se reusa el formato actual: el script se **mueve** de `pendientes/` a
`<Formulario>/aplicados/<AAAAMMDD>-<nombre>.sql` y se le agrega un encabezado de comentario:

```sql
-- Change: <nombre-change> | Task: <n.m> | Server: <firebird-escritura o "manual"> | Aplicado: AAAA-MM-DD
```

`<Formulario>` sigue la regla vigente: identificador del formulario sin prefijo de módulo, igual al
primer tramo del capability-path del change. Los scripts ya registrados con el nombre anterior
(`firebird-desarrollo-escritura`) no se reescriben: son el registro de lo que se ejecutó.

### D9. Consultas por `firebird-lectura`, metadatos del VFS en `jk3-*`

Todo `SELECT` que arme el agente (incluidos procedures del sistema como `JKMT_DONDE_SE_USA` o
`PROC_GET_AYUDA_ASISTIDA`) va por `execute-query` de `firebird-lectura`. Si ese server no está
conectado, se usa `query_database` de `jk3-*` avisando el fallback. Nunca se consulta con
`firebird-escritura`. Las tools de metadatos del VFS (`get_dependencies`, `search_objects`,
`extract_ddl`, `get_constraints`, `get_indices`, `listar_*`, `consultar_*`) siguen en `jk3-*`: no son
SQL y el VFS ya resuelve los objetos Low-Code. La regla vive en `.claude/skills/_shared/firebird-mcp.md`
para que todos los skills la compartan.
*Alternativa descartada*: mover también los metadatos a `describe-*`/`list-*` de `firebird-lectura`.
No resuelven formularios, webservices ni browsers, así que habría que mezclar dos fuentes.

## Risks / Trade-offs

- [Aplicación parcial al fallar una sentencia intermedia] → Parada inmediata, reporte detallado de qué
  quedó aplicado y tasks sin marcar. `CREATE OR ALTER` permite reintentar sin romper nada tras corregir
  el script (con una confirmación nueva).
- [Falsos positivos de `validateSql` harán que muchos procedures reales se sigan corriendo a mano] →
  Aceptado: el fallback es el flujo actual y no hay regresión. Se vuelve a evaluar cuando el fork
  resuelva el issue.
- [Metadata desactualizada en `jk3-DESARROLLO` después de un DDL en caliente (ADA cachea planes)] →
  Se valida en la verificación (task 7). Si pasa, se documenta el paso de reconexión en
  `docs/automatizacion-modificaciones-bd.md`.
- [Un ok en bloque sobre muchos scripts diluye la revisión] → El agente muestra el contenido completo
  de cada archivo del grupo antes de pedir el ok, y cualquier cambio posterior invalida la
  confirmación.

## Migration Plan

1. Configurar `firebird-lectura` y `firebird-escritura` en el `.mcp.json` local de DESARROLLO (y
   `.mcp.json.example`). Los checkouts que tenían los nombres anteriores (`firebird-desarrollo-*`) los
   renombran y reinician la sesión.
2. Actualizar skills y documentación en el mismo commit, para que nunca convivan un skill nuevo y una
   regla vieja en `CLAUDE.md`.
3. Los scripts que ya están en `pendientes/` de changes en curso (p. ej. `db-scripts/generar_nc_cambio_plan/`)
   no se migran: siguen ahí y, al confirmarlos, pueden aplicarse con el server de escritura.
4. Rollback: quitar `firebird-escritura` del `.mcp.json` local basta para volver a la ejecución
   manual (D2), sin tocar nada versionado.

## Open Questions

- ¿Hace falta reconectar `jk3-DESARROLLO` después de un DDL? Se resuelve en la verificación (task 7.3).
