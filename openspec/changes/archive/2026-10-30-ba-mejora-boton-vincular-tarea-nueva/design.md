## Context

`detalleTicketInterno` (`170421176`) ya abre el modal de "vincular tarea nueva" (clon de
`#modal-agregar-tarea` de `misTareas`) con el ticket asociado oculto y fijado
(`vinculacion-tarea-interna`, implementado en `ba-vincular-tareas-detalle-ticket-interno`). Falta
precargar nombre/descripción/prioridad/desarrollador con los datos del ticket actual. Ver
proposal.md - Why.

Las escalas de prioridad no coinciden (confirmado contra la estructura real de ambas tablas vía
`query_database`):
- `RECLAMOS.PRIORIDAD` (ticket): texto, valores reales en uso `SIN ASIGNAR`, `BAJA`, `MEDIA`, `ALTA`,
  `URGENTE`, `CRITICA`.
- `ASIGNACION_JK3.PRIORIDAD` (tarea): numérico, valores en uso `null`, `1`, `2`, `3`, `4`, `5`.

El usuario asignado a un ticket no vive en `RECLAMOS` sino en `DET_RECLAMOS_USUARIOS`
(`COD_USUARIO_DESTINO`), que registra asignaciones de usuario por ticket; el registro vigente es el
de mayor `FECHA_ORDEN` para ese `COD_RECLAMO` (mismo criterio que ya deba usar, si existe, cualquier
control de "asignado a" ya pintado en `detalleTicketInterno` -- a confirmar contra el webservice real
que alimenta esa pantalla al tomar el formulario en inspección).

## Goals / Non-Goals

**Goals:**
- Precargar nombre, descripción, prioridad y desarrollador del modal de "vincular tarea nueva" a
  partir de datos que el ticket ya tiene, dejándolos editables.
- Definir una equivalencia fija y determinística entre la escala de prioridad del ticket y la de la
  tarea, sin heurísticas ambiguas.

**Non-Goals:**
- No se cambia la escala de prioridad de `ASIGNACION_JK3` ni la de `RECLAMOS` -- la equivalencia es
  una conversión de presentación en el momento de precargar el campo, no una migración de datos.
- No se toca el flujo de "vincular tarea existente" (grilla + botón "Vincular") de la misma
  capability -- sigue igual.
- No se toca `misTareas` ni el modal de creación de tarea cuando se abre desde ahí.

## Decisions

- **Equivalencia de prioridad** (confirmada con el desarrollador): mapeo fijo, 1 a 1 salvo
  `SIN ASIGNAR`:

  | Ticket (`RECLAMOS.PRIORIDAD`) | Tarea (`ASIGNACION_JK3.PRIORIDAD`) |
  |---|---|
  | `SIN ASIGNAR` | (vacío / sin prioridad) |
  | `BAJA` | 1 |
  | `MEDIA` | 2 |
  | `ALTA` | 3 |
  | `URGENTE` | 4 |
  | `CRITICA` | 5 |

  Alternativa descartada: comprimir a menos niveles (ej. BAJA/MEDIA→1-2, ALTA/URGENTE/CRITICA→3-5) --
  se descarta por perder granularidad sin necesidad real; el mapeo 1 a 1 es más simple de implementar
  y de auditar.
- **Fuente del nombre/descripción**: se arma en el propio evento JS del modal, a partir de los datos
  del ticket que `detalleTicketInterno` ya tiene cargados en la página (es la pantalla de detalle del
  ticket) -- no se agrega ninguna consulta nueva solo para esto. Si algún campo (`TITULO`,
  `PEDIDO_NORMALIZADO`, `PRIORIDAD`) no estuviera ya disponible en el DOM/variables de la pantalla,
  se obtiene con el mismo webservice que ya puebla el detalle del ticket (a confirmar en la fase de
  apply).
- **Fuente del desarrollador asignado**: `DET_RECLAMOS_USUARIOS.COD_USUARIO_DESTINO` del registro
  vigente (mayor `FECHA_ORDEN`) para el `COD_RECLAMO` actual. Si `detalleTicketInterno` ya expone este
  dato en pantalla (típico de una vista de detalle de ticket), se reusa esa fuente en vez de agregar
  una consulta nueva; si no, se linkea/usa el webservice correspondiente, con confirmación explícita
  si hace falta declarar una dependencia nueva (ver proposal.md - Impact).
- **"Primer mensaje del ticket" como fallback de descripción**: se reusa el mismo mecanismo que ya use
  la pantalla para mostrar el historial/mensajes del ticket (p.ej. el primer registro de
  `PROC_GET_MENSAJES_X_RECLAMOS` o equivalente ya consumido por `detalleTicketInterno`), sin
  introducir un webservice nuevo si ya existe uno linkeado para esto.

## Risks / Trade-offs

- [El mapeo de prioridad es una decisión de negocio, no derivable de la BD] → Mitigación: quedó
  fijado explícitamente arriba con el desarrollador antes de implementar, en vez de asumirlo.
- [No tener `detalleTicketInterno` checked out en esta instancia de desarrollo impide confirmar hoy
  qué datos ya están disponibles en pantalla vs. cuáles requieren una consulta nueva] → Mitigación:
  confirmar al tomar el formulario en inspección en la fase de apply, antes de escribir el evento
  JS final.
