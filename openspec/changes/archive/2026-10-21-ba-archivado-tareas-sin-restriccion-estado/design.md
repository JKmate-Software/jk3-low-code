## Context

Ver `proposal.md` - Why. Dos consumidores invocan `CAMBIAR_ESTADO_ASIGNACION` con
`P_NUEVO_ESTADO = 'ARCHIVADO'`:

1. `CONTROL_FORM_17042395_CLICK.js` (botón "Archivar" del modal de detalle) — invoca el procedure
   directo, sin pasar por ningún wrapper.
2. `SET_ORDEN_KANBAN_ASIGNACION` — lo invoca cuando el drag-and-drop del kanban mueve una tarjeta a
   la columna "Archivado". Este procedure solo lee el campo `OK` de `CAMBIAR_ESTADO_ASIGNACION` (no
   lo valida ni interrumpe su propio flujo si es 0) y siempre devuelve su propio `RESULTADO = 1` al
   final, salvo rechazo por dueño. El JS que lo invoca (`persistirOrdenKanban`) compensa esto
   comparando `ESTADO_ASIGNACION_EFECTIVO` (recalculado después de la llamada) contra la columna
   destino, y revierte la tarjeta visualmente si no coinciden.

## Goals / Non-Goals

**Goals:**
- Que `CAMBIAR_ESTADO_ASIGNACION` acepte archivar desde cualquier estado.
- Que el botón "Archivar" del modal de detalle respete el contrato `RESULTADO`/`MENSAJE_ERROR`.

**Non-Goals:**
- No se toca `SET_ORDEN_KANBAN_ASIGNACION` ni su JS (`persistirOrdenKanban`/drag-and-drop a
  "Archivado"): una vez que `CAMBIAR_ESTADO_ASIGNACION` deja de rechazar el archivado, ese camino
  pasa a funcionar correctamente sin cambios — ver Decisión 1.
- No se extiende la validación de `RESULTADO`/`MENSAJE_ERROR` a otros callers de
  `CAMBIAR_ESTADO_ASIGNACION` que no sean el botón "Archivar" (fuera del alcance reportado en la
  tarea).

## Decisions

### Decisión 1: no modificar `SET_ORDEN_KANBAN_ASIGNACION`
El bug reportado en la tarea es específico del botón "Archivar" (que no valida `RESULTADO`). El
camino del drag-and-drop ya tiene, del lado JS, una compensación existente basada en
`ESTADO_ASIGNACION_EFECTIVO` que evita dejar la tarjeta visualmente en una columna donde no quedó en
la base. Esa compensación seguía funcionando incluso con el bug (la tarjeta volvía a su columna real
al no coincidir los estados). Relajar la restricción en `CAMBIAR_ESTADO_ASIGNACION` resuelve también
este camino de forma transparente, sin necesidad de tocar `SET_ORDEN_KANBAN_ASIGNACION`: alcanza con
quitar la causa del rechazo en el procedure que ambos invocan.

**Alternativa considerada**: hacer que `SET_ORDEN_KANBAN_ASIGNACION` valide explícitamente `OK`/
`RESULTADO` de `CAMBIAR_ESTADO_ASIGNACION` y corte su propio flujo si falla. Descartada por ahora:
agrega superficie de cambio no pedida por la tarea y no resuelve nada adicional una vez que la
restricción de "Finalizada" se relaja (el único motivo de rechazo que quedaría sería la validación de
dueño, que `SET_ORDEN_KANBAN_ASIGNACION` ya valida por su cuenta antes de siquiera llegar a invocar
`CAMBIAR_ESTADO_ASIGNACION`).

### Decisión 2: cómo relajar la validación en el procedure
Quitar por completo el bloque `IF (:V_ESTADO_ACTUAL <> 'FINALIZADA') THEN ... MENSAJE_ERROR = 'Solo
puede archivar tareas finalizadas'; SUSPEND; EXIT; END` dentro de la rama `P_NUEVO_ESTADO =
'ARCHIVADO'`, dejando que `V_ESTADO_FINAL = 'ARCHIVADO'` se asigne siempre que se pida ese estado
(igual que ya ocurre para cualquier otro valor de `P_NUEVO_ESTADO` en la rama `ELSE`). El resto del
procedure (validación de dueño, `UPDATE`, contrato de retorno) no cambia.

## Risks / Trade-offs

- [Riesgo] Archivar una tarea "a medio hacer" (sin terminar) puede ocultar trabajo pendiente sin
  terminar formalmente → Mitigación: ya existe el botón "Desarchivar" (`desarchivarTarea`, sin
  cambios) para revertir: archivar deja de ser una operación de un solo sentido condicionada a
  "Finalizada", y pasa a ser reversible en cualquier caso, igual que ya lo es hoy desde "Finalizada".
