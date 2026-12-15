## Context

Ver `proposal.md` — Why. La Plantilla "Portal de Tickets" (`COD_PLANTILLA_JK3 170424`) centraliza
las clases de color `badge-*` que usan estado/prioridad/resultado en toda la plataforma, incluido el
badge de bandeja de `misTicketsInterno`. El mapeo valor → clase vive en `plantilla.js`; el color de
cada clase vive en `plantilla.css`.

## Goals / Non-Goals

**Goals:**
- Cobertura completa del mapeo valor → clase de badge: todo valor vigente de `ESTADOS_RECLAMOS`/
  `RESULTADOS_RECLAMOS` (activo o legacy) tiene una clase `badge-*` asignada.
- Corregir el contraste de las clases `badge-*` de bajo contraste, sin tocar tipografía/tamaño/forma
  ni la paleta/estética general.
- Eliminar el efecto `:hover` de los badges.

**Non-Goals:**
- No se rediseña la paleta general del sistema.
- No se modifica la lógica de agrupamiento por bandeja de `misTicketsInterno` (`getEstiloBandeja`
  sigue local; solo hereda el fix de contraste de las clases que ya usa).
- No se modifican `ESTADOS_RECLAMOS`/`RESULTADOS_RECLAMOS` como tablas de catálogo.

## Decisions

- **Todo el fix vive en la Plantilla**: tanto el mapeo valor→clase (`plantilla.js`) como el color de
  las clases `badge-*` (`plantilla.css`) se corrigen en un único lugar — no se duplican mapeos por
  formulario consumidor.
- **Agregar/quitar entradas del mapeo existente, no un mecanismo nuevo**: completar cobertura es
  agregar/quitar pares valor→clase en la estructura que ya existe en `plantilla.js`, contra el
  listado real de `query_database` — no se introduce un dominio/abstracción nueva.

## Risks / Trade-offs

- [Un valor de catálogo puede no tener una clase `badge-*` "natural" disponible] → al completar el
  mapeo, reutilizar una clase existente de la paleta en vez de crear una nueva, salvo que ninguna
  encaje razonablemente.
- [Quitar del mapeo un valor que todavía aparece en tickets históricos dejaría ese badge sin
  estilo] → antes de quitar una entrada, confirmar contra `query_database` que el valor no aparece
  ni activo ni en uso histórico, no solo que esté marcado inactivo en el catálogo.
