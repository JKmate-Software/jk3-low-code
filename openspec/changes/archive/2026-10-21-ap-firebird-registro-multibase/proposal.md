# Proposal

## Why

El fork de mcpFirebird (2.10.0, commit `ff8bc62`) ahora atiende varias bases desde un solo server
(modo registro: `--bases <registro.json>`, parámetro `base` por alias en cada tool, tools
`list-databases`/`use-database`). Skills, ejemplos, instructivos y specs del repo siguen nombrando los
servers `firebird-lectura`, `firebird-escritura` y `firebird-<base>`, que ya no existen: los skills
`jkmate-*` caen al fallback o pasan a ejecución manual sin motivo.

La base de desarrollo es siempre una sola (la misma que usa ADA / `jk3-DESARROLLO`) y es el único
destino de los scripts de `db-scripts/`. Las demás bases son de testing con datos de clientes y se
usan para validar casos puntuales o comparar estructuras contra desarrollo (p. ej. "qué diferencias
hay en los SP del formulario X entre desarrollo y Plenitud"). Un único server con escritura libre
sobre todas las bases mezcla esos dos roles.

## What Changes

- **BREAKING** Los servers `firebird-lectura`, `firebird-escritura` y `firebird-<base>` se
  reemplazan por dos servers con roles separados:
  - `firebird-desarrollo`: modo base única, fija en la base de desarrollo, con `ALLOW_RAW_SQL=true`.
    Es el único destino de los scripts de `db-scripts/` y el server de consultas sobre DESARROLLO.
  - `firebird-clientes`: modo registro, sin `--activa`, con `base: "<alias>"` explícito en cada
    llamada. Sirve para consultar bases de clientes (validar casos, comparar estructuras).
- **BREAKING** Desaparecen la base activa (`.firebird-activa`) y la elección de base destino en
  `jkmate-apply`: los scripts se aplican siempre en DESARROLLO. Se mantienen sin cambios la
  confirmación explícita por grupo, la ejecución una sentencia por `execute-query`, la parada al primer
  error y el no esquivar `validateSql`.
- La posibilidad de escribir en cada base de cliente la define el desarrollador en el registro del
  fork (funcionalidad en curso en mcpFirebird). En las que lo permitan, el agente solo escribe a pedido
  explícito del desarrollador (probar inserciones o SPs que mueven datos), nunca como parte del flujo
  de `db-scripts/`.
- Nueva guía en `_shared/firebird-mcp.md` para comparar objetos (SPs, tablas, triggers) de un
  formulario entre desarrollo y un cliente.
- Credenciales: las passwords salen de variables de entorno del usuario (`FIREBIRD_PASSWORD` o el
  `passwordEnv` de cada base), nunca del registro ni de archivos versionados. El registro vive fuera
  del repo (uno por usuario).
- Se actualizan `.mcp.json.example`, `README.md`, `CLAUDE.md`, `db-scripts/README.md`,
  `.claude/skills/_shared/firebird-mcp.md`, `_shared/donde-se-usa.md`, los skills `jkmate-apply`,
  `jkmate-document-form-ayuda`, `crear-tarea-dev` (y su plantilla de análisis de datos), y las
  referencias en tasks de changes en curso.
- Se elimina `docs/automatizacion-modificaciones-bd.md`: su contenido ya está absorbido por los
  skills, `CLAUDE.md` y `db-scripts/README.md`; lo particular (límites conocidos y por qué) pasa a
  `db-scripts/README.md` y lo de configuración, a `README.md`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `flujo-agente/aplicacion-cambios-bd`: cambian los requisitos de qué server ejecuta consultas y
  escrituras (`firebird-desarrollo` fijo para DESARROLLO y los scripts; `firebird-clientes` con `base`
  por alias para clientes), se elimina el gate por `firebird-escritura` conectado, la escritura en
  bases de clientes queda solo a pedido explícito y fuera de `db-scripts/`, y se agrega la comparación
  de objetos entre desarrollo y un cliente; credenciales por variables de entorno.

## Impact

- **Código/formularios afectados**: ninguno (`JK3-ADA/Forms/` no se toca). Archivos del repo:
  - `.mcp.json.example`, `.env.example` (sin cambios de variables propias del repo; ver design),
    `.gitignore` (entrada de `.firebird-activa`).
  - `README.md`, `CLAUDE.md`, `db-scripts/README.md`.
  - `docs/automatizacion-modificaciones-bd.md` (se elimina).
  - `.claude/skills/_shared/firebird-mcp.md`, `.claude/skills/_shared/donde-se-usa.md`.
  - `.claude/skills/jkmate-apply/SKILL.md`, `.claude/skills/jkmate-document-form-ayuda/SKILL.md`,
    `.claude/skills/crear-tarea-dev/SKILL.md`,
    `.claude/skills/crear-tarea-dev/references/plantilla-analisis-datos.md`.
  - Changes en curso que nombran el server en tasks:
    `openspec/changes/ap-ticket-74936-bloqueo-nit-cliente-fe/tasks.md`,
    `openspec/changes/ap-ticket-74428-asignar-proveedor-multiseleccion/tasks.md`.
  - Spec principal `openspec/specs/flujo-agente/aplicacion-cambios-bd/spec.md` (vía sync al archivar).
  - Local, no versionado: `.mcp.json` del checkout y `.firebird-activa` (se borra).
- **No se tocan**: scripts ya en `aplicados/`/`rollback/` (sus encabezados `Server: firebird-escritura`
  o `Base: <alias> | Modo: firebird` son históricos), changes archivados, `databases/` (copia de
  archivos, no conexión).
- **Tools MCP para el cambio estructural**: ninguna.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias**: requiere mcpFirebird ≥ 2.10.0 compilado (`dist/cli.js`); la escritura por base en
  el registro depende de una versión posterior del fork (en curso). Nada que declarar en
  `dependencias.json`.
- **Riesgo**: bajo. Un script de `db-scripts/` ya no puede aplicarse en una base de cliente porque el
  único server que los ejecuta apunta fijo a DESARROLLO. Mientras el fork no soporte permisos por base,
  `firebird-clientes` corre sin `ALLOW_RAW_SQL`, lo que todavía deja pasar `EXECUTE PROCEDURE` /
  `EXECUTE BLOCK` (la barrera ahí es la regla de "solo a pedido explícito").
