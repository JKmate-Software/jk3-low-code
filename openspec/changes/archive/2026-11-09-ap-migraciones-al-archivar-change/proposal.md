**Tarea JKmate:** #6601 -- Migraciones automáticas al archivar un change de OpenSpec (FirebirdMigraciones, mcpFirebird, ClienteFlutterMigraciones, Jk3OpenSpec)

# Proposal

## Why

Los cambios DDL que el agente aplica en DESARROLLO al implementar un change (`jkmate-apply`) quedan en
`DB_AUDITORIA_CAMBIOS` como cambios anónimos (`COD_USUARIO_DB = 0`), sin ninguna relación con el
change que los originó. Para llevarlos al repositorio central de migraciones, alguien tiene que entrar
a ClienteFlutterMigraciones y elegir a mano qué filas subir, y cualquier desarrollador que marque
"Incluir cambios de ANONIMO" se puede llevar sin querer los cambios de otro change. Este change cierra
el circuito: cada DDL aplicado por el agente queda etiquetado con su change, y al archivar el change se
genera y sube su migración, siempre con el ok explícito del desarrollador.

## What Changes

- `jkmate-apply` pasa el nombre del change como parámetro `change` en cada `execute-query` de
  `firebird-desarrollo` que aplica un script de `db-scripts/` (incluidos los rollback que se ejecuten).
  Si el server no expone el parámetro, aplica igual y avisa que esas filas habrá que adoptarlas al
  archivar.
- `jkmate-archive` agrega un paso de **migración** después del archive:
  1. Adopción: las filas de auditoría pendientes y sin change cuyo objeto figura en los scripts de
     `db-scripts/*/aplicados/` de este change (aplicados a mano, por ejemplo) se le muestran al
     desarrollador. Las que confirme se etiquetan con el change.
  2. Dry-run con ClienteFlutterMigraciones en modo consola (`--subir --change=<nombre> --dry-run`).
  3. Se muestra el resultado: filas incluidas, filas arrastradas por RN-01 y conflictos de hash.
  4. Con ok explícito, la subida real. Sin ok, no se sube nada.
  - Los códigos de proceso de los formularios del change viajan con la migración (`--cod-proceso`).
    Se resuelven desde los formularios del change, se muestran en la previsualización para
    confirmarlos o corregirlos, y los que no se resuelven se avisan y quedan afuera.
- Variables nuevas en `.env.example`: ruta del ejecutable de ClienteFlutterMigraciones, nombre de la
  conexión cliente que apunta a DESARROLLO y login de sesión de `firebird-desarrollo`
  (`FIREBIRD_LOGIN_COD_USUARIO_DB`, `FIREBIRD_LOGIN_CLAVE`), que el fork lee del `.env` del repo.
- Documentación: `db-scripts/README.md` (cómo queda trazado el change en la auditoría y qué pasa al
  archivar) y `CLAUDE.md` (regla de "Seguridad de datos": la subida al repositorio central es una
  operación con efecto externo que requiere su propio ok).

## Capabilities

### New Capabilities

- `flujo-agente/migracion-change-archivado`: cómo los DDL que aplicó un change llegan al repositorio
  central de migraciones cuando se archiva: adopción de filas sin etiqueta, dry-run, confirmación,
  subida y qué pasa cuando algo falla.

### Modified Capabilities

- `flujo-agente/aplicacion-cambios-bd`: la ejecución secuencial por `firebird-desarrollo` pasa a
  etiquetar cada sentencia con el change (parámetro `change`). El resto de los requisitos no cambia.

## Impact

- **Código/archivos afectados**: `.claude/skills/jkmate-apply/SKILL.md`,
  `.claude/skills/jkmate-archive/SKILL.md`, `.claude/skills/_shared/firebird-mcp.md`, `.env.example`,
  `README.md`, `db-scripts/README.md`, `CLAUDE.md`. Ningún formulario JK3.
- **Tools MCP para el cambio estructural**: ninguna (no hay cambios de formularios). En tiempo de uso:
  `mcp__firebird-desarrollo__execute-query` con el parámetro nuevo `change`, y consultas a
  `DB_AUDITORIA_CAMBIOS` por la misma vía.
- **Cambios de BD**: sin cambios de esquema en este repo (no hay scripts en `db-scripts/`). La columna
  nueva de auditoría, el trigger, el filtro y el SP de adopción los aporta FirebirdMigraciones.
- **Dependencias nuevas en dependencias.json**: ninguna.
- **Dependencias entre repos**. Este change no puede implementarse antes que estos tres:
  - FirebirdMigraciones `auditoria-cambios-por-change`: columna `NOMBRE_CHANGE`, trigger
    `DDL_AUDITAR_DB`, filtro en `SPDB_CARGAR_SEMI_CAMBIOS_LOC` y SP de adopción. Desplegado en
    DESARROLLO.
  - mcpFirebird `contexto-sesion-change-y-login`: parámetro `change` en `execute-query` y login de
    sesión por base.
  - ClienteFlutterMigraciones `subida-cambios-modo-consola`: modo `--subir`.
- **Fuera de alcance**:
  - DML: es un pendiente del propio sistema de migraciones.
  - Metadata de formularios JK3: tiene su propio sistema de migraciones.
  - Objetos `ADA_*`: los excluyen las reglas de exclusión existentes.
  - DDL corrido fuera de `firebird-desarrollo` y no relacionado con scripts de `db-scripts/` del
    change: queda sin etiquetar y lo sube el desarrollador como hasta hoy.
