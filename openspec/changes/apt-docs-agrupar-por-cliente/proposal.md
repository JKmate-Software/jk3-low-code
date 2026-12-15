# Proposal

> Change interno de herramientas del repo: sin tarea ni ticket JKmate asociados.

## Why

`docs/explorations/` ya tiene 114 archivos planos de varios clientes (Tepic, Plenitud, Campos de Paz,
Valles Unidos, Medellín, Organización Martínez...) y las demás carpetas de `docs/` mezclan clientes de
la misma forma: para encontrar lo de un cliente hay que conocer los números de ticket o abrir cada
archivo. `docs/informes-cliente/<cliente>/` ya resolvió esto agrupando por cliente; el resto de `docs/`
debe seguir el mismo patrón.

## What Changes

- Las carpetas de `docs/` con documentos de un cliente puntual pasan a `docs/<tipo>/<cliente>/`:
  `explorations/`, `validaciones-cliente/`, `cotizaciones/`, `despliegues/`, `auditorias/`, `changes/`
  y, en `testing/`, solo las guías de prueba de un ticket (`amo-ticket-75136-…`, `rg-ticket-74937-…`).
  `plantilla.md` y `README.md` quedan en la raíz de su carpeta.
- Quedan sin dividir los documentos transversales: `convenciones/`, `modelo-datos/`, los `.md`
  internos de la raíz (`estados-y-acciones-tickets-interno.md`,
  `helpdesk-articulos-conceptuales-formato.md`, `pasaje-produccion-tickets-interno-2026-10-27.md`) y
  las guías de herramientas de `testing/` (playwright, openspec-integracion).
- Se absorben carpetas de un solo archivo: `tickets/75424-instructivo-prueba-flores.md` e
  `informes/mig-ticket-presupuestos-sin-facturar.md` → `explorations/<cliente>/`;
  `instructivo-imputar-nc-proveedor-a-facturas.md` (raíz) → `informes-cliente/<cliente>/`.
  El destino de `manuales/instalacion-alladio-2026-10-28.md`,
  `formularios-temas-item-config/formularios-variables-servicio-sepelio.md` y
  `migraciones/fl-encuesta-conformidad-servicio-sepelio-migracion-cliente.sql` lo define el
  desarrollador al revisar la tabla de migración.
- `despliegues/futuro64-test/` (nombre de base, no de cliente) pasa a la carpeta de su cliente.
- Un slug canónico por cliente (el de `informes-cliente/`, ej. `tepic`), con su tabla nombre en el
  ticket → slug en `.claude/repo/contexto.md`; lo transversal o sin cliente va a `_interno/`.
- Los skills que leen documentos previos (`jkmate-explore`, `jkmate-propose`, `jkmate-client-validate`,
  `jkmate-client-quote`, `crear-tarea-dev`, `jkmate-archive`) los buscan en cualquier subcarpeta
  (`docs/<tipo>/**/`); los que escriben (`jkmate-ticket-validate`, `jkmate-client-validate`,
  `jkmate-client-quote`) resuelven el cliente y guardan en `docs/<tipo>/<cliente>/`.
- Los links a las rutas viejas (168 archivos en `openspec/`, `docs/`, `db-scripts/` y `.claude/`) se
  reescriben en el mismo commit que mueve los archivos.

## Capabilities

### New Capabilities
- `flujo-agente/documentos-por-cliente`: dónde guarda y dónde busca el agente los documentos de
  `docs/` según el cliente del ticket o tarea.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Archivos del repo**: `docs/**` (movimientos con `git mv`), `.claude/repo/contexto.md`,
  `.claude/skills/{crear-tarea-dev (SKILL.md, references/plantilla-especificacion.md), jkmate-archive,
  jkmate-client-quote, jkmate-client-validate, jkmate-explore, jkmate-propose,
  jkmate-ticket-validate}/SKILL.md`, `README.md` de `validaciones-cliente/` y `cotizaciones/`, y los
  links de los 168 archivos que citan las rutas viejas (incluidos changes archivados).
- **Formularios / tools MCP**: ninguno.
- **BD**: sin cambios de esquema; ningún script en `db-scripts/`.
- **Dependencias (`dependencias.json`)**: ninguna.
- **Git**: el movimiento se hace con la carpeta real (`REPO_REAL_PATH`) como directorio de trabajo,
  nunca a través de `Z:`. Otros desarrolladores con documentos nuevos sin commitear en las rutas
  viejas los verán desubicados al hacer pull: avisar al equipo antes del push.
