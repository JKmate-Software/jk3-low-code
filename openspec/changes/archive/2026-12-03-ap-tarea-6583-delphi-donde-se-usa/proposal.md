**Tarea JKmate:** #6583 -- Mecanismo "dónde se usa" sobre código Delphi (JEDI VCS): sync local + índice de SPs y formularios

# Proposal

## Why

`JKMT_DONDE_SE_USA` (`.claude/skills/_shared/donde-se-usa.md`) solo ve consumidores JK3. Cuando un
change modifica un SP que también usa el sistema Delphi, ese impacto queda invisible y puede romper un
ejecutable que hay que recompilar y redistribuir. Además, al rehacer en JK3 un formulario que existe
en Delphi, su lógica original es la mejor fuente y hoy no está al alcance de los agentes.

## What Changes

- **Sync local de solo lectura** del código Delphi desde JEDI VCS: `tools/delphi-sync/sync-delphi.ps1`
  corre el cliente de línea de comando `jvcs` con `-input <comandos>`: `listproject` y después
  `openproject` + `getmodule <id> noprompt` solo para los módulos `.pas`/`.dfm` de la raíz de código
  `n:\` (se excluye `m:\configuraciones\`), de forma incremental (estado local ID → versión en
  `_indice\jvcs-estado.json`). El destino se resuelve con `subst N:` hacia `DELPHI_SRC_PATH` (carpeta
  física fuera de `Z:` que elige cada desarrollador; default sugerido `D:\Desarrollo\_DelphiSrc`).
  Password solo en variable de entorno (`JVCS_PASSWORD`). Programación diaria con `schtasks`; si no hay
  módulos nuevos ni con otra versión, termina con código 3 y saltea la reindexación.
- **Índice**: `tools/delphi-sync/indexar-delphi.ps1`, corrido después del sync, genera en
  `DELPHI_SRC_PATH\_indice\`:
  - `sp-usos.json`: por cada SP de DESARROLLO (`RDB$PROCEDURES`), sus apariciones como palabra
    completa en `.pas`/`.dfm` (unidad, formulario, componente, línea, proyecto).
  - `forms.json`: formularios Delphi (clase, `Caption`, `.pas`/`.dfm`, proyecto) para encontrarlos por
    el nombre que ve el usuario.
  - Los `.dfm` son texto: no hay paso de conversión.
- **`donde-se-usa.md`**: sección nueva "Consumidores Delphi" (índice + `rg` puntual de respaldo, misma
  tabla de riesgo, limitaciones: SQL concatenado, recompilar y redistribuir).
- **`.claude/skills/_shared/delphi-referencia.md`** (nuevo): método de lectura de un formulario Delphi
  (`.dfm` estructura/SQL/bindings, `.pas` handlers) y su traducción a JK3; `jkmate-explore` lo usa
  cuando el pedido refiere al sistema viejo o a migrar un formulario, y tanto `jkmate-explore` como
  `jkmate-propose` lo usan cuando el pedido nombra un archivo o formulario Delphi como referencia
  (ej. "mirá cómo está hecho abmclientes.pas"), sin que haya que pasarle los `.pas` a mano.
- **Acceso del agente**: `tools/setup-entorno.ps1` agrega `DELPHI_SRC_PATH` a
  `permissions.additionalDirectories` de `.claude/settings.local.json` (local, gitignorado), para que
  Claude lea y busque ahí sin pedir permiso por archivo.
- `.env.example` (`DELPHI_SRC_PATH`, `JVCS_EXE`, `JVCS_SERVER`, `JVCS_USER`, `JVCS_PROYECTOS`) y `README.md` (setup).

## Capabilities

### New Capabilities
- `flujo-agente/consumidores-delphi`: sincronización local de solo lectura del código Delphi, índice
  de uso de SPs y de formularios, y su consulta desde los skills (impacto y reuso de lógica).

### Modified Capabilities
<!-- Ninguna: donde-se-usa.md no tiene spec propia; el comportamiento nuevo queda en la capability nueva. -->

## Impact

- **Código afectado** (sin formularios JK3):
  - Nuevos: `tools/delphi-sync/sync-delphi.ps1`, `tools/delphi-sync/indexar-delphi.ps1`,
    `tools/delphi-sync/README.md`, `.claude/skills/_shared/delphi-referencia.md`.
  - Modificados: `.claude/skills/_shared/donde-se-usa.md`, `.claude/skills/jkmate-explore/SKILL.md` y
    `.claude/skills/jkmate-propose/SKILL.md` (referencia a `delphi-referencia.md`),
    `tools/setup-entorno.ps1` (`additionalDirectories`), `.env.example`, `README.md`.
- **Tools MCP**: ninguna estructural. Solo lectura de `RDB$PROCEDURES` por `firebird-desarrollo`
  (fallback `query_database` de `jk3-*`) para la lista de SPs.
- **BD**: sin cambios de esquema; sin scripts en `db-scripts/`.
- **Dependencias**: nada que declarar en `dependencias.json`. Dependencia externa nueva: cliente
  `jvcs.exe` de JEDI VCS instalado en cada equipo y un usuario JVCS de solo lectura.
- **Consumidores**: `jkmate-explore`, `jkmate-propose`, `jkmate-client-validate` y
  `jkmate-client-quote` pasan a reportar consumidores Delphi vía `donde-se-usa.md`. Cada desarrollador
  completa las variables nuevas en `.env`, instala `jvcs`, registra la tarea programada y vuelve a
  correr `tools/setup-entorno.ps1` (o agrega el directorio a mano).
- **Fuera de alcance**: cualquier escritura en JEDI VCS (checkin, checkout, undocheckout,
  labelproject); versionar el código Delphi en este repo; migrar formularios Delphi puntuales (changes
  propios); `/graphify` sobre el código (opcional, más adelante).
