## Context

Ver `proposal.md` - Why. Dato adicional relevante para el diseño: la tarea JKmate #6223 tiene
`HORAS_ESTIMADAS: 1` — el presupuesto de tiempo es acotado, lo que pesa a favor de una solución de
bajo riesgo/bajo esfuerzo de implementación sobre una más ambiciosa, salvo que el desarrollador
decida explícitamente invertir más al revisar la comparación de alternativas.

El desarrollador asignado aclaró que hoy la mayoría de los colores se maneja por plantilla en
`portal_de_tickets` (Portal de Tickets) — ese formulario no está montado en este checkout
(`JK3-ADA/Forms/` de esta instancia no lo lista), así que su mecanismo de theming actual no pudo
verificarse con evidencia directa durante la planificación; queda como primer paso del
relevamiento en `tasks.md`.

Evidencia confirmada en este checkout: `abm/dashboardTicketsInterno` define colores hex inline en
`eventos/170421174-FORM_SCRIPTS.js` (ej. uso de `color:#1C6EBF`/`#7B4DCC` en otras plantillas del
mismo módulo) - consistente con el diagnóstico de la tarea de que el mapeo es manual y por
plantilla.

## Goals / Non-Goals

**Goals:**
- Dejar un mecanismo único (`badge(tipo, valor)` / `statCard(...)`) del que toda plantilla
  `abm/` obtiene color/estilo por estado o prioridad.
- Que la migración sea verificable: mismo aspecto visual antes/después, salvo inconsistencias de
  stat-card ya aprobadas.
- Dejar la estructura abierta a un futuro backend editable (tabla + ABM) sin tener que rehacer el
  contrato del helper (`badge`/`statCard` ya desacoplan a las plantillas del origen del dato).

**Non-Goals:**
- No se decide ni implementa en este change el ABM de administración de colores, aunque se
  recomiende una ruta de evolución hacia él (ver Decisiones).
- No se rediseña ningún color existente (fuera de alcance explícito de la tarea).
- No se migra `portal_de_tickets` en este change si resulta no estar montado en el checkout del
  desarrollador asignado al momento de implementar — se deja como hallazgo del relevamiento y,
  si corresponde, como change/tarea separada.

## Decisions

### Alternativa de implementación: comparación

| Alternativa | Modificación sin deploy | Performance / cache | Mantenibilidad | Riesgo de implementación |
|---|---|---|---|---|
| (a) Tabla en BD + ABM | Sí — un usuario no técnico edita un color sin tocar código | Requiere cache (JS o server-side) para no pegarle a la BD en cada render de badge/stat-card; cache mal invalidado es la fuente de bugs más probable | Alta a largo plazo (fuente de verdad única y editable), pero agrega una tabla + SPs (`PROC_LIST_`/`PROC_INS_`/`PROC_MOD_`) + ABM nuevo a mantener | Alto para el presupuesto de esta tarea (1h estimada): requiere DDL (`db-scripts/.../pendientes/`, confirmación explícita), webservice nuevo, y un formulario ABM nuevo o un CRUD sobre uno existente |
| (b) Archivo/config CSS + helper JS centralizado | No — cambiar un color requiere editar el helper/CSS y `compilar_y_previsualizar` | Óptima, sin necesidad de cache (valores ya en el bundle de la plantilla) | Buena para el volumen actual de estados/prioridades (no son decenas); un solo lugar de edición igual cumple el objetivo central de la tarea | Bajo - no toca BD, no agrega entidades nuevas, solo helper JS + clases CSS reutilizadas desde plantillas existentes |
| (c) Híbrido: clases/variables CSS + valores inyectados desde BD | Sí, para los valores (no para la estructura/clases) | Necesita cache igual que (a) para los valores de BD | Alta, pero con la complejidad combinada de (a) y (b) | Alto - mismo riesgo de (a) más la capa de inyección CSS |

**Recomendación: (b) archivo/config CSS + helper JS centralizado**, como primer paso. Razones:
- Cumple el objetivo central de la tarea (una única fuente de verdad para badges y stat-cards,
  sin colores hardcodeados por plantilla) con el menor riesgo y esfuerzo, coherente con el
  presupuesto de 1h estimada de la tarea.
- `badge(tipo, valor)`/`statCard(...)` actúan como capa de indirección: si más adelante se aprueba
  mover la fuente de verdad a una tabla editable (alternativa a/c), el cambio queda contenido
  dentro del helper - ninguna plantilla migrada en este change necesita tocarse de nuevo.
- No dispara el protocolo de DDL/confirmación humana (`CLAUDE.md` - Seguridad de datos) en este
  change, lo que reduce superficie de riesgo para una tarea de alcance acotado.

**Esta recomendación es una propuesta técnica, no la decisión final.** Según los criterios de
aceptación de la tarea #6223, la comparación de alternativas y el formato común de stat-cards se
presentan al desarrollador para aprobación explícita antes de implementar - `tasks.md` modela ese
punto de control como una tarea separada, previa a cualquier tarea de migración.

### Estructura del helper (aprobado — alternativa b extendida)

**Resuelto durante el relevamiento de la fase de apply (ver `relevamiento.md`):** JK3 sí permite
compartir código entre formularios — vía **Plantillas** (`COD_PLANTILLA_JK3`), no por formulario.
Los 8 formularios en alcance (los 7 de `proposal.md` + `abm/misTareas`, detectado en el
relevamiento) ya referencian la misma Plantilla `Portal de Tickets`
(`JK3-ADA/Plantillas/Portal de Tickets/`, código `170424`), que **ya** define un mecanismo
centralizado parcial en `plantilla.js`/`plantilla.css`:
`ESTILOS_ESTADO`/`ESTILOS_PRIORIDAD` (mapas estado/prioridad → `{badge, color}`/`{text, badge,
color}`, con `_default`), `getEstiloEstado()`/`getEstiloPrioridad()`,
`aplicarBadgeEstado()`/`aplicarBadgePrioridad()`, y clases `.badge-azul`/`.badge-verde`/etc.

En consecuencia, el alcance de implementación de este change **no es construir `badge()`/
`statCard()` desde cero**, sino:
- Extender ese mismo mecanismo ya existente en la Plantilla (no crear un módulo nuevo) para que
  cubra también stat-cards — agregando el análogo a `statCard({tipo, valor, cantidad, icono,
  ...})` en `plantilla.js`, que internamente resuelve el color vía `getEstiloEstado`/
  `getEstiloPrioridad` para los casos con equivalente de negocio, y un color propio centralizado
  (definido una sola vez en la Plantilla, no por dashboard) para las métricas sin estado asociado.
- Unificar el Hallazgo B del relevamiento (el campo `color` de `ESTILOS_ESTADO`/
  `ESTILOS_PRIORIDAD` no coincide hoy con el color real del badge CSS) antes de propagar ese color
  a las stat-cards, fijando el color del badge CSS como fuente de verdad única — aprobado junto
  con la propuesta de formato común de stat-cards (relevamiento.md, 1.4).
- Unificar el mapa de prioridad duplicado de `misTareas` (Hallazgo A) para que consuma
  `ESTILOS_PRIORIDAD` en vez de su propio `PRIORIDADES` local.
- Las plantillas/formularios migrados reemplazan su HTML/CSS inline de badge o stat-card por una
  llamada a las funciones ya existentes (`aplicarBadgeEstado`/`aplicarBadgePrioridad`/
  `getEstiloEstado`/`getEstiloPrioridad`) o al nuevo helper de stat-card, sin volver a definir
  colores en el propio formulario.

## Risks / Trade-offs

- **[Riesgo] Migrar una plantilla introduce una regresión visual no detectada** → Mitigación:
  criterio de aceptación explícito de paridad visual; comparar captura antes/después por
  formulario migrado (`capturar_vista_previa_formulario` vía MCP) antes de dar la tarea por
  completa.
- ~~**[Riesgo] `portal_de_tickets` no está montado...**~~ Descartado: está montado (es una
  Plantilla, no un formulario) y su mecanismo de theming se relevó con evidencia directa.
- ~~**[Riesgo] JK3 no soporta código de `SCRIPT` verdaderamente compartido entre formularios**~~
  Descartado: sí lo soporta vía Plantillas — los 8 formularios en alcance ya comparten
  `plantilla.js`/`plantilla.css` de `Portal de Tickets`.
- **[Trade-off] Elegir (b) en vez de (a)/(c) pospone la edición sin deploy** → Aceptado
  explícitamente como parte del objetivo "dejar la infraestructura lista para un rediseño
  posterior, sin hacerlo todavía" del proposal.

## Migration Plan

1. Relevamiento (grep global `abm/` + verificación de `portal_de_tickets`) → documento de
   hallazgos.
2. Presentar hallazgos + comparación de alternativas + propuesta de formato común de stat-cards
   al desarrollador asignado → esperar aprobación explícita.
3. Implementar el helper centralizado y migrar un formulario piloto (`abm/dashboardTicketsInterno`,
   que ya tiene evidencia confirmada de colores inline) → verificar paridad visual.
4. Migrar el resto de los formularios relevados, uno por uno, verificando paridad visual en cada
   uno antes de pasar al siguiente.
5. Documentar cómo agregar/modificar un color desde el esquema centralizado.

No requiere rollback de datos (sin cambios de esquema en la alternativa recomendada); el rollback
de un formulario migrado es revertir su plantilla a la versión anterior vía el historial normal de
`compilar_y_previsualizar`/control de versiones del repo.

## Open Questions

Ambas resueltas durante el relevamiento de la fase de apply (ver `relevamiento.md`):

- ~~¿JK3 permite compartir una función de `SCRIPT` entre formularios distintos...?~~ Sí, vía
  Plantillas (`COD_PLANTILLA_JK3`) — ver "Estructura del helper" arriba.
- ~~¿`portal_de_tickets` está disponible para tomar en esta instancia...?~~ No es un formulario:
  es la Plantilla `Portal de Tickets` (código `170424`), montada y ya en uso por los 8
  formularios en alcance.
