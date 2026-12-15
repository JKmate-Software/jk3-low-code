## Context

`abm/misTareas` (`170421183-misTareas`) ya tiene el ABM de etiquetas personales funcionando (tarea
6752): alta/listado/baja desde `#modal-etiquetas`, invocando `PROC_DEL_ETIQUETA_PERSONAL` sin
confirmación ni limpieza posterior, y sin refresco del listado. El panel de filtros
(`COLLAPSE_FILTROS`) ya tiene varios campos (prioridad, desarrollador, estado, etc.) pero ninguno por
etiqueta. Ver proposal.md - Why para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Confirmar antes de ejecutar la baja de una etiqueta, con el patrón estándar `BSConfirm()` ya
  documentado en `skills/api/api-mensajes.md` de este formulario.
- Garantizar que ninguna tarea quede con un FK huérfano a una etiqueta eliminada.
- Refrescar el listado automáticamente tras confirmar la baja, reutilizando `recargarTareas()`.
- Sumar un filtro multi-selección por etiqueta al panel de filtros existente.

**Non-Goals:**
- No se toca el ABM de alta/edición de etiquetas.
- No se agrega borrado en lote de etiquetas.
- No se cambia el mecanismo de polling/auto-refresh ya cubierto por
  `misTareas/actualizacion-automatica-listado` — solo se dispara el mismo `recargarTareas()` desde un
  punto nuevo (confirmación de baja de etiqueta).

## Decisions

- **Limpieza del FK huérfano: dentro de `PROC_DEL_ETIQUETA_PERSONAL`, no en un SP nuevo.** Es la
  misma transacción que ya hace la baja; agregar un `UPDATE ASIGNACION_JK3 SET
  COD_ETIQUETAS_PERSONALES = NULL WHERE COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETA_PERSONAL` antes del
  `DELETE` evita una segunda llamada desde JS y un posible estado intermedio si el cliente corta la
  conexión entre ambas. Alternativa descartada: un `ON DELETE SET NULL` a nivel de constraint —
  cambia el modelo de datos existente (no confirmado si el FK ya tiene esa acción) y excede el
  alcance de esta tarea; si al inspeccionar el DDL real ya existe esa acción, el `UPDATE` explícito
  queda igual como no-op seguro.
- **Confirmación con `BSConfirm()`**, no un modal custom — es el patrón estándar ya documentado y
  usado en el resto del sistema (`skills/api/api-mensajes.md`), evita introducir un segundo mecanismo
  de confirmación en el mismo formulario.
- **Reload vía `recargarTareas()` existente**, no una función nueva — ya es el punto único de
  refresco del tablero (botón manual, polling, cierre de detalle con cambios), documentado en
  `misTareas/actualizacion-automatica-listado`.
- **Filtro de etiquetas con selección múltiple vs. una sola etiqueta**: se elige múltiple porque
  `PROC_LIST_ETIQUETAS_PERSONALES` ya devuelve varias etiquetas por usuario y no hay ninguna razón de
  negocio para limitar el filtro a una sola (el criterio de aceptación de la tarea 6760 pide
  explícitamente "una o más etiquetas"). El filtro combina con `OR` entre etiquetas seleccionadas y
  `AND` con el resto de los campos del panel — mismo criterio que ya usan los filtros multi-valor
  existentes del panel (si alguno los tuviera) o, en su defecto, el criterio más intuitivo para un
  filtro de pertenencia a un conjunto.
- **Dónde se resuelve el filtro: en el webservice/procedure de listado, no en JS.** El listado de
  tareas ya se arma server-side (`GET_ASIGNACION_DESARROLLADORES`); aplicar el filtro ahí evita traer
  al cliente tareas que luego se ocultan en JS y mantiene un único lugar con la lógica de filtrado.

## Risks / Trade-offs

- [Modificar `PROC_DEL_ETIQUETA_PERSONAL` es un cambio de contrato de datos, no solo de UI] →
  mitigado por el protocolo normal del repo: el script va a
  `db-scripts/misTareas/pendientes/`, se confirma explícitamente con el desarrollador antes de
  aplicarse, y no se ejecuta ningún `UPDATE`/`DELETE` directo fuera del SP.
- [Si `GET_ASIGNACION_DESARROLLADORES` no soporta hoy filtrar por un campo multi-valor, puede
  requerir un parámetro nuevo tipo `BLOB`/CSV con los códigos de etiqueta seleccionados] → se
  resuelve en la etapa de tasks, revisando primero la firma real del webservice antes de asumir que
  alcanza con agregar un parámetro simple.
