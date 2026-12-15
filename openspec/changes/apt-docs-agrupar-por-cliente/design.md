# Design

## Context

- `docs/` tiene 15 carpetas; `explorations/` concentra 114 archivos planos (`.md`, `.sql`, `.csv`,
  `.xlsx`, `.json` y dos subcarpetas: `75132-pase-medellin/`, `preconciliaciones-foto-eventos-2026-11-20/`).
- Ya agrupan por cliente `informes-cliente/<cliente>/` (único slug hoy: `tepic`) y, a medias,
  `despliegues/` (`plenitud/`, `organizacion-martinez/`, y `futuro64-test/`, que es una base).
- Nombres de archivo: la mayoría empieza con el ticket (`75424-…`), otros con `tarea-<n>-…` o
  `<n>-…` de tarea (69xx–71xx), con `ticket-<n>-…`, `<iniciales>-ticket-<n>-…`, o sin número
  (`isr-intelsis-…`, `apt-alocal-…`, `caps-…`).
- 168 archivos (`openspec/` incluidos los changes archivados, `docs/`, `db-scripts/`, `.claude/`)
  citan rutas de las carpetas a dividir.
- Git solo desde `REPO_REAL_PATH` (`CLAUDE.md`, "Git — nunca a través de la unidad virtual"); el VFS
  de `Z:` es lento para recorridos masivos.

## Goals / Non-Goals

**Goals:**
- Encontrar todo lo de un cliente en `docs/<tipo>/<cliente>/`, igual que en `informes-cliente/`.
- Que los skills escriban ya en la carpeta del cliente y lean en cualquier subcarpeta.
- Mover el histórico sin romper links ni perder historia de git.

**Non-Goals:**
- Reorganizar `openspec/`, `db-scripts/` ni `databases/`.
- Renombrar archivos (salvo los que entran a una subcarpeta por ticket) ni unificar sus prefijos.
- Dividir carpetas transversales (`convenciones/`, `modelo-datos/`, `.md` internos de la raíz).

## Decisions

1. **Tipo primero, cliente después (`docs/<tipo>/<cliente>/`)**, no `docs/clientes/<cliente>/<tipo>/`.
   Es el patrón de `informes-cliente/`, mantiene juntas las plantillas y `README.md` de cada tipo y
   solo agrega un nivel a las rutas que ya usan los skills. Alternativa descartada: carpeta por
   cliente con subcarpetas por tipo (rompe todas las rutas de skills y separa las plantillas).
2. **Slug canónico en `.claude/repo/contexto.md`**: tabla "nombre del cliente en el ticket → slug"
   (y, si aplica, bases conocidas), arrancando con `tepic`. `contexto.md` ya prohíbe datos de un
   cliente en sí mismo, pero un nombre y su slug no son configuración del cliente; el detalle sigue
   en `informes-cliente/<cliente>/preferencias.md`. `_interno` para lo transversal.
3. **Lectura con `**`**: los skills buscan `docs/<tipo>/**/<ticket>-*`. Hace la migración tolerante
   (sirve con archivos movidos o no) y evita que el skill tenga que resolver el cliente solo para
   leer.
4. **Escritura resuelve el cliente** por `detalle_ticket`; sin ticket o con cliente fuera de la
   tabla, pregunta (nunca inventa un slug).
5. **Subcarpeta por ticket con ≥ 3 archivos** del mismo ticket; con menos, sueltos con prefijo. Las
   subcarpetas existentes (`75132-pase-medellin/`, `preconciliaciones-foto-eventos-2026-11-20/`) se
   mueven enteras a su cliente.
6. **Migración en dos fases con un gate humano**:
   - Script `scripts/docs-por-cliente/armar-tabla.ps1` (solo lectura) que recorre las carpetas a
     dividir, extrae el número de ticket/tarea del nombre y genera
     `docs/_migracion-por-cliente.csv` (`origen;numero;tipo_numero;cliente;destino;estado`). El
     cliente lo completa el agente con `detalle_ticket` (≈40 tickets, uno por número distinto) o
     con la tarea (`NRO_TICKET`); lo no resuelto queda `estado=pendiente`.
   - El desarrollador revisa y completa la tabla (incluidos los 3 archivos de destino indefinido).
     **Nada se mueve mientras quede una fila `pendiente`.**
   - Script `aplicar-tabla.ps1` corre desde `REPO_REAL_PATH`: `git mv` por fila y luego reemplazo
     literal de cada ruta vieja por la nueva (relativa a la raíz del repo y la forma `explorations/x`
     usada en links relativos dentro de `docs/`) en `openspec/`, `docs/`, `db-scripts/`, `.claude/`.
     Tiene modo `-WhatIf` que lista movimientos y archivos a tocar sin escribir.
   - Todo en un único commit; el CSV y los scripts se borran en el mismo commit (quedan en el
     historial).
7. **Los scripts viven en `scripts/docs-por-cliente/`** (fuera de `.claude/` y `docs/`) y corren
   contra la carpeta real, no contra `Z:`, por velocidad y por la regla de git.

## Risks / Trade-offs

- **Links a rutas viejas en changes archivados** → se reescriben igual: son documentación, no
  evidencia firmada; la historia original queda en git.
- **Reemplazo literal con falsos positivos** (ej. `explorations/7008-` como prefijo de otro) → se
  reemplaza la ruta completa del archivo, no prefijos; `-WhatIf` muestra cada cambio antes.
- **Trabajo en curso de otros desarrolladores** con documentos sin commitear en rutas viejas → se
  avisa al equipo antes del push; los skills los siguen encontrando por la lectura con `**`.
- **Tickets de un cliente con muchas bases** (Medellín, Campos de Paz pueden ser bases de un mismo
  cliente) → el slug sale del cliente del ticket, no del nombre de la base; la tabla lo desambigua.
- **Costo del MCP de tickets**: ≈40 llamadas a `detalle_ticket`, una por número distinto, sin
  reintentos en loop; los no resueltos van a la revisión humana.
