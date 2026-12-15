# Relevamiento — Centralizar colores de badges y stat-cards

Resultado de las tasks 1.1–1.4. Ver `design.md` para el contexto previo y `tasks.md` para el
checklist completo.

## 1.1 — Grep global sobre `abm/` (formularios montados en esta instancia)

Formularios montados en `JK3-ADA/Forms/`: los 7 de `proposal.md` + 2 no listados allí
(`170421183-misTareas`, `1111111512-usuarios`).

| Formulario | COD_PLANTILLA_JK3 | Badges (estado/prioridad) | Stat-cards |
|---|---|---|---|
| `abm/dashboardDesarrollo` (170421184) | 170424 | no | sí — 6 cards, `form.html` |
| `abm/dashboardTicketsCliente` (170421167) | 170424 | no | sí — 5 cards + 4 action-cards |
| `abm/dashboardTicketsInterno` (170421174) | 170424 | no | sí — 7 cards |
| `abm/detalleTicket` (170421168) | 170424 | sí — vía `aplicarBadgeEstado`/`aplicarBadgePrioridad` | no |
| `abm/detalleTicketInterno` (170421176) | 170424 | sí — vía `getEstiloEstado` | no |
| `abm/misTickets` (170421172) | 170424 | sí — vía `getEstiloEstado`/`getEstiloPrioridad` | no |
| `abm/misTicketsInterno` (170421179) | 170424 | sí — vía `getEstiloEstado`/`getEstiloPrioridad` + `badgeMap` propio | no |
| `abm/misTareas` (170421183) — **no estaba en la lista de `proposal.md`** | 170424 | sí — vía `getEstiloEstado`/`getEstiloPrioridad` + mapa `PRIORIDADES` propio duplicado | no |
| `abm/usuarios` (1111111512) | 1 (plantilla genérica, no es Portal de Tickets) | no | no |

**Hallazgo principal, corrige una asunción de `design.md`:** `portal_de_tickets` no es un
formulario de `abm/` — es la **Plantilla** `JK3-ADA/Plantillas/Portal de Tickets/` (código
`COD_PLANTILLA_JK3 = 170424`), que sí está montada en este checkout, y es la que todos los
formularios de la tabla (salvo `usuarios`) referencian. Esa plantilla ya define un mecanismo
centralizado parcial:

- `plantilla.js`: objetos `ESTILOS_ESTADO` / `ESTILOS_PRIORIDAD` (estado o prioridad →
  `{badge, color}`/`{text, badge, color}`, con `_default` de fallback) y las funciones
  `getEstiloEstado(estado)` / `getEstiloPrioridad(prioridad)` / `aplicarBadgeEstado(selector, estado)`
  / `aplicarBadgePrioridad(selector, prioridad, tipo)`.
- `plantilla.css`: clases `.badge-azul`, `.badge-verde`, `.badge-rojo`, `.badge-amarillo`,
  `.badge-morado`, `.badge-ambar`, `.badge-critica` (fondo/texto/hover) y `.stat-card` /
  `.accent-text` basadas en una variable CSS `--card-accent` fijada inline por card.

Esto responde además la Open Question de `design.md` sobre si JK3 permite compartir código de
`SCRIPT` entre formularios: **sí**, vía `Plantillas` (`COD_PLANTILLA_JK3`) — el helper no necesita
replicarse por formulario, ya existe un lugar natural para extenderlo.

## 1.2 — `portal_de_tickets` y su mecanismo de theming

Confirmado con evidencia directa de archivo (no hizo falta preguntarle al desarrollador): es la
Plantilla descripta arriba. No hay un formulario `abm/portal_de_tickets` en esta instancia —
`Portal de Tickets` es el layout compartido que envuelve a los 8 formularios de la tabla (salvo
`usuarios`).

## 1.3 — Duplicados e inconsistencias

| # | Hallazgo | Dónde | Detalle |
|---|---|---|---|
| A | **Mapa de prioridad duplicado** | `misTareas` (`PRIORIDADES`, por código numérico 1-5) vs. `plantilla.js` (`ESTILOS_PRIORIDAD`, por label de texto) | Mismos colores hoy, pero son dos fuentes de verdad independientes — cambiar uno no actualiza el otro. |
| B | **`color` del mapa de estado no coincide con el color real del badge** | `plantilla.js`/`plantilla.css` | Ej. estado `INICIADO` → `badge-azul`, pero `ESTILOS_ESTADO.INICIADO.color = "#7A9EEB"` mientras que `.badge-azul` en CSS usa `color:#1C5FAE`/`background:#EBF1FB`. Mismo patrón en `amarillo` (`#EEBF32` vs. `#F4A644` del CSS). El campo `color` se usa aparte para el borde izquierdo de fila (`data-color`, `aplicarColoresTickets()`), no para el badge — son dos colores distintos para el mismo estado, ya inconsistentes **antes** de este change. |
| C | **Stat-cards con paleta propia por formulario, sin relación con `ESTILOS_ESTADO`** | `dashboardDesarrollo`/`dashboardTicketsCliente`/`dashboardTicketsInterno` | Cada dashboard define sus propios hex en `--card-accent` directo en `form.html` (no hay JS/mapa detrás). Mismo concepto de negocio con hex distinto entre dashboards: "verde/resuelto" es `#27AE60` en 2 de los 3 dashboards pero `#1D8040` en el tercero; "azul" varía entre `#2980B9`, `#1C5FAE` y `#3B82F6` según el dashboard. Ningún stat-card reutiliza los hex de `ESTILOS_ESTADO`/`ESTILOS_PRIORIDAD` (la única coincidencia, `#EEBF32` en un card de `dashboardDesarrollo`, parece casual). |
| D | **Colores decorativos hardcodeados fuera del helper, en los formularios que sí usan el helper para sus badges principales** | `misTickets`/`misTicketsInterno`: `style="color:#1C6EBF;"` en el número de ticket (`COD_RECLAMO`); `misTicketsInterno`: `style="color:#7B4DCC !important;"` para resaltar fecha de agenda hoy/mañana (coincide con `badge-morado`/prioridad ALTA por casualidad, no por referencia); `detalleTicket`: botón aprobar presupuesto `background:#FE504B`, fondos de burbujas de chat, indicador de vencimiento (`badge-counter`/`badge-counter-verde`, binario vencido/no-vencido sin pasar por el helper). Estos no son estrictamente "estado/prioridad" pero sí colores hardcodeados por plantilla, parte del espíritu del change. |
| E | **Posible bug preexistente, no introducido por este relevamiento** | `misTareas` línea 402 | `getEstiloPrioridad(estadoNormalizado)` recibe un ESTADO (no una prioridad) — con las claves actuales de `ESTILOS_PRIORIDAD` (labels de prioridad) esto cae siempre en `_default`. Se señala como hallazgo, no se corrige en este change salvo que el desarrollador lo pida explícitamente (fuera del alcance declarado de "no cambiar colores/comportamiento actual"). |

## 1.4 — Propuesta de formato común para stat-cards (a aprobar)

Dado que hoy cada stat-card ya usa `--card-accent` (una variable CSS, mecanismo correcto) pero con
hex "sueltos" sin mapa detrás, la propuesta es:

- Las stat-cards que representan un **estado o prioridad de negocio ya cubierto por
  `ESTILOS_ESTADO`/`ESTILOS_PRIORIDAD`** (ej. "Finalizados", "Pendientes", "Cancelados") pasan a
  tomar su `--card-accent` del mismo mapa centralizado que ya usan los badges — incluyendo, de
  paso, la corrección del Hallazgo B (unificar el `color` del mapa con el color real del badge,
  ya que hoy ninguno de los dos "gana": conviene fijar explícitamente cuál es la fuente de verdad
  visual antes de propagarla a las stat-cards).
- Las stat-cards que representan una **métrica sin equivalente en badges** (ej. "Total del mes",
  conteos agregados sin estado asociado) quedan con un color propio, pero definido una única vez
  en el mismo archivo centralizado (no repetido por dashboard) — eliminando el Hallazgo C.
- Esto es una propuesta técnica para aprobación explícita (task 2.1), no una decisión tomada.

## Hallazgo adicional, fuera de alcance de este capability

`dashboardTicketsInterno` (`eventos/170421174-FORM_SCRIPTS.js`) tiene además `mapaIconos`/`iconos`
(colores de íconos de notificación, eje distinto a estado/prioridad) y `MAPA_PRIORIDADES` (paleta
propia, cuarta copia independiente de los colores de prioridad, con hex totalmente distintos a
`ESTILOS_PRIORIDAD`) usada para los segmentos de un gráfico de torta (Chart.js) de tickets por
prioridad. Esto no es un badge ni una stat-card — es un gráfico, fuera del alcance literal del
capability `shared/centralizacion-estilos-badges-stat-cards` (spec.md solo cubre badges y
stat-cards). Se señala como hallazgo para una iniciativa de centralización más amplia, pero no se
migra en este change.

## Alcance adicional detectado (no estaba en `proposal.md`)

- `abm/misTareas` (170421183) usa el mismo mecanismo de badges y tiene su propio mapa de prioridad
  duplicado (Hallazgo A) — corresponde incluirlo en la migración (sección 4, task 4.7 ya lo
  contempla como "cualquier otro formulario detectado").
- `abm/usuarios` (1111111512) no usa la Plantilla de Portal de Tickets ni tiene badges/stat-cards
  — confirmado fuera de alcance.
