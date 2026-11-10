# Proposal

## Why

`jkmate-archive` ya sube al repositorio central de migraciones los DDL que un change aplicó en
DESARROLLO, pero el ciclo no mira el camino inverso: los scripts que otros desarrolladores subieron
al repositorio y que todavía no se aplicaron en la base local. Si un change arranca sobre una base
atrasada, la exploración y la propuesta leen procedures o tablas viejas, y `jkmate-apply` puede
aplicar un `CREATE OR ALTER` sobre un objeto que tiene una versión más nueva esperando en el
repositorio: esa versión se pisa al aplicarla después, o el cambio del change aparece como conflicto
de hash al archivar. Hoy esto solo se ve si el desarrollador abre ClienteFlutterMigraciones por su
cuenta.

## What Changes

- Lógica común nueva, `.claude/skills/_shared/migraciones-pendientes.md`: cómo consultar los scripts
  del repositorio central pendientes de aplicar en la base local con ClienteFlutterMigraciones en modo
  consola (`--pendientes`, solo lectura), cómo interpretar el resultado y cómo mostrarlo. Usa las
  variables del `.env` que ya existen (`CF_MIGRACIONES_EXE`, `CF_MIGRACIONES_CONEXION`).
- Filtros opcionales y repetibles de `--pendientes` para traer solo lo necesario: procesos
  (`COD_PROCESO_SISTEMA`), tablas y SPs. Se combinan por **unión**: entra un objeto pendiente si es una
  de las tablas o SPs indicados, o si su script está vinculado a alguno de los procesos. Sin filtros,
  trae todo. El aviso informa el total de pendientes y cuántos coinciden.
- Los skills derivan los filtros del change: procesos de los formularios del change (misma resolución
  que `jkmate-archive`) y tablas y SPs de sus scripts en `db-scripts/`. Se muestran y se pueden
  corregir.
- `jkmate-explore`: al arrancar, aviso informativo con los scripts pendientes (cantidad y detalle por
  script y objeto), sin filtros porque todavía no hay change, salvo que el desarrollador indique
  formulario u objetos. Si no hay pendientes, no dice nada.
- `jkmate-propose`: al arrancar, el mismo aviso; después de generar los artifacts, vuelve a consultar
  filtrando por los objetos y procesos del change y marca esos pendientes, para que el desarrollador
  decida si aplica la migración antes de implementar.
- `jkmate-apply`: antes de pedir el ok de los scripts de `db-scripts/<Formulario>/pendientes/`,
  vuelve a consultar filtrando por los objetos de esos scripts y los procesos del change y, si hay
  coincidencias, muestra una alerta fuerte dentro del mismo pedido de ok. No bloquea: el desarrollador
  decide.
- Las migraciones solo se **consultan**. Aplicarlas sigue siendo una acción del desarrollador en la GUI
  de ClienteFlutterMigraciones ("Aplicar a esta base"); ningún skill las aplica por otra vía.
- Si la herramienta no está disponible (variables del `.env` vacías, ejecutable sin el modo
  `--pendientes`, sin sesión), los skills lo informan en una línea y siguen: nunca bloquea el ciclo.
- Documentación: `README.md` (setup: el modo `--pendientes` usa la misma configuración que `--subir`).

## Capabilities

### New Capabilities

- `flujo-agente/migraciones-pendientes-base-local`: cómo el ciclo SDD consulta y muestra los scripts
  del repositorio central de migraciones pendientes de aplicar en la base local, cómo se filtran por
  procesos, tablas y SPs, en qué momentos (explore, propose, apply) y qué pasa cuando la herramienta no
  está disponible.

### Modified Capabilities

Ninguna. El pedido de ok de `flujo-agente/aplicacion-cambios-bd` no cambia: la alerta de pendientes se
suma al mensaje, no cambia qué se confirma ni cómo.

## Impact

- **Código/archivos afectados**: `.claude/skills/_shared/migraciones-pendientes.md` (nuevo),
  `.claude/skills/jkmate-explore/SKILL.md`, `.claude/skills/jkmate-propose/SKILL.md`,
  `.claude/skills/jkmate-apply/SKILL.md`, `.claude/skills/jkmate-archive/SKILL.md` (la resolución de
  procesos de su paso de migración pasa a `_shared/` para reutilizarla, sin cambiar su
  comportamiento), `README.md`. Ningún formulario JK3.
- **Tools MCP para el cambio estructural**: ninguna. En tiempo de uso solo se invoca el ejecutable de
  ClienteFlutterMigraciones; no hay consultas SQL nuevas.
- **Cambios de BD**: sin cambios de esquema en este repo (no hay scripts en `db-scripts/`). Los SP que
  se consultan (`SPDB_ARMAR_SCRIPTS_APLICADOS` en la base Cliente, `SPDB_LISTAR_SCRIPTS_PENDIENTES` en
  el Repositorio) ya existen en FirebirdMigraciones.
- **Dependencias nuevas en dependencias.json**: ninguna.
- **Dependencias entre repos**: este change no puede implementarse antes que:
  - FirebirdMigraciones: que la consulta de pendientes del Repositorio devuelva o filtre los procesos
    de cada script (`DB_SCRIPTS_MIG_PROCESOS`); hoy `SPDB_LISTAR_SCRIPTS_PENDIENTES` no los expone.
  - ClienteFlutterMigraciones: el modo consola `--pendientes` con los filtros `--cod-proceso`,
    `--tabla` y `--sp`.

  Los nombres de argumentos, campos del JSON, SP y códigos de salida que usan las tareas se toman de lo
  que quede implementado allá, no de este documento.
- **Fuera de alcance**:
  - Aplicar migraciones desde un skill o el modo consola.
  - Cambios DDL locales sin consolidar (`SPDB_LISTAR_CAMBIOS_PENDIENTES`): ya los trata
    `jkmate-archive` desde el lado de la subida.
  - Bases de clientes (`firebird-clientes`): solo se consulta la conexión de DESARROLLO configurada en
    `CF_MIGRACIONES_CONEXION`.
  - Migraciones de metadata de formularios JK3: tienen su propio sistema.
