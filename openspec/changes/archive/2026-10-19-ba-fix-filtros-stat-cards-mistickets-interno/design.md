## Context

Ver `proposal.md` - Why. Los 3 bugs viven en el mismo archivo de evento ya existente
(`eventos/170421179-FORM_SCRIPTS.js`, formulario `abm/misTicketsInterno`), en la función
`aplicarFiltroStatCard(nombre, fn)` (limpia toda la dimensión de filtros antes de ejecutar la `fn`
propia de cada card) y en `pasaPorAgendar` dentro de `cargarTickets()`. No hay cambio de esquema ni
de webservice: todo el trabajo es sobre columnas que `PROC_GET_TICKETS_ADMIN_PORTAL` ya devuelve.

## Goals / Non-Goals

**Goals:**
- Que el filtro aplicado por cada una de las 3 stat-cards ("Sin movimiento", "Por agendar",
  "Nuevos") sea consistente con el conteo mostrado en la propia card.
- Identificar, antes de tocar código, el campo exacto que indica "el ticket no tiene ninguna agenda
  cargada" (ni vencida ni vigente), ya que `TIENE_AGENDA_ACTIVA` solo cubre agenda vigente.

**Non-Goals:**
- No se cambia el diseño visual de cards/badges (ver proposal.md - Fuera de alcance de la tarea).
- No se modifica `PROC_GET_TICKETS_ADMIN_PORTAL` ni ningún objeto de base de datos.
- No se toca el comportamiento de ningún otro badge/stat-card/switch del formulario.

## Decisions

- **Campo para "sin ninguna agenda cargada"**: se usa `AGENDA_FECHA` nula/vacía como señal de "sin
  agenda", en vez de depender de `TIENE_AGENDA_ACTIVA`. Es el mismo campo que ya usa
  `armarFilasGrilla` para decidir si pinta "SIN ASIGNAR" en la columna AGENDA de esta misma grilla
  (ver spec `misTicketsInterno/listado-agenda-tickets`), por lo que no requiere tocar el webservice:
  el dato ya viaja en la respuesta de `PROC_GET_TICKETS_ADMIN_PORTAL`. Alternativa descartada: agregar
  un flag nuevo tipo `TIENE_AGENDA` al SP — implicaría un cambio de BD/webservice para un dato que el
  cliente ya puede derivar de `AGENDA_FECHA`.
- **Unión (OR) en vez de reemplazo** para "Sin movimiento" y "Nuevos": ambas cards siguen activando
  su propio criterio de estado/fecha y además fijan `presupuestoPendienteActivo=true`, dejando que el
  OR ya existente en `cargarTickets()` (que evalúa `estadosFiltroActivos` OR
  `presupuestoPendienteActivo` OR `porAgendar`) haga el trabajo de combinar criterios — no se duplica
  lógica de filtrado en los handlers de las cards.

## Risks / Trade-offs

- [Riesgo] `AGENDA_FECHA` podría no ser exactamente el campo que marca "sin agenda" en todos los
  casos (por ejemplo, si el webservice lo deja vacío por otro motivo que no sea ausencia de agenda).
  → Mitigación: antes de implementar el punto de "Por agendar", confirmar contra
  `consultar_webservice_por_código`/`consultar_parametros_webservice` (o inspección directa del
  resultado de `PROC_GET_TICKETS_ADMIN_PORTAL`) que `AGENDA_FECHA` nula/vacía efectivamente coincide
  con "cero filas en `EVENTOS` para ese `COD_RECLAMO`" antes de dar la tarea por terminada.
- [Riesgo] Cambiar el orden de evaluación de `presupuestoPendienteActivo` en "Sin movimiento"/"Nuevos"
  podría, si se implementa mal, pisar el toggle on/off ya existente de cada card. → Mitigación:
  probar explícitamente el toggle (click dos veces) de las 3 cards como parte de la verificación
  manual, tal como pide el criterio de aceptación de la tarea.
