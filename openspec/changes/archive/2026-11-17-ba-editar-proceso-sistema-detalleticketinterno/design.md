## Context

Ver `proposal.md` — Why / Impact. El modal `modal-editar-informacion` de `abm/detalleTicketInterno`
ya resuelve el mismo patrón (select AJAX precargado + guardado) para Prioridad, Usuario asignado,
Tipo sistema, Estado y Tipo Ticket; este change replica ese patrón para Proceso sistema, reusando
el dataset `PROC_GET_PROCESO_SISTEMA_TODOS` que ya usa `abm/misTareas` en
`selProcesoSistemaTarea`.

Dos SP existentes se modifican y ambos tienen consumidores fuera de `detalleTicketInterno` (ver
tabla de consumidores en `proposal.md` — Impact), así que el diseño tiene que ser explícito sobre
cómo no romperlos.

## Goals / Non-Goals

**Goals:**
- Agregar el select "Proceso sistema" al modal con el mismo mecanismo (`JKSelectInstances`) que
  los selects ya existentes del modal.
- Que `PROC_GET_INFO_TICKET_PORTAL` devuelva el proceso actual sin cambiar su firma de entrada ni
  afectar las columnas de salida que ya consumen otros formularios.
- Que `PROC_INS_MEN_TICKET_PORTAL` acepte el nuevo proceso sin romper las llamadas existentes de
  `abm/detalleTicket` y `abm/pruebaAdjuntos`, que no van a enviar ese parámetro.

**Non-Goals:**
- No se toca el modal de crear tarea de `abm/misTareas` (solo se usa como referencia).
- No se agrega el campo en ningún otro formulario que use estos dos SP.
- No se cambia el comportamiento de `PROC_GET_PROCESO_SISTEMA_TODOS` — se reusa tal cual.

## Decisions

- **Parámetro nuevo opcional con default `NULL`** en `PROC_INS_MEN_TICKET_PORTAL`
  (`P_COD_PROCESO_SISTEMA INTEGER = NULL`, agregado al final de la lista de parámetros). Si viene
  `NULL`, el SP no modifica el `COD_PROCESO_SISTEMA` actual del ticket (deja el valor existente
  intacto). Alternativa descartada: hacerlo obligatorio y exigir que todo llamador lo envíe —
  rompería a `abm/detalleTicket` y `abm/pruebaAdjuntos` sin necesidad, ya que ninguno de los dos
  pidió este cambio.
- **`PROC_GET_INFO_TICKET_PORTAL` no se modifica.** Al revisar el SP durante la implementación se
  confirmó que ya devuelve `COD_PROCESO_SISTEMA` (de `R.COD_PROCESO_SISTEMA`) y una descripción del
  proceso como `NOMBRE_PROCESO_SISTEMA` (de `PS.NOMBRE` vía `LEFT JOIN PROCESOS_SISTEMAS`) — la
  asunción original de esta sección (agregar columnas `COD_PROCESO_SISTEMA`/`PROCESO`) era
  incorrecta. La precarga del select (`FORM_ONLOAD.js`) usa directamente esos dos campos ya
  existentes, sin tocar el SP.
- **Reusar el dataset `PROC_GET_PROCESO_SISTEMA_TODOS`** para el nuevo select en vez de crear un
  SP propio para `detalleTicketInterno` — ya es el mismo listado que usa `abm/misTareas`, no hay
  razón de negocio para que difieran.
- **Control tipo 17 (select) con `crear_control`**, igual a `selProcesoSistemaTarea`, en vez de un
  combo armado a mano en el modal — consistente con el resto de los selects del mismo modal.

## Risks / Trade-offs

- [`PROC_INS_MEN_TICKET_PORTAL` gana un parámetro] → Mitigado con default `NULL` que preserva el
  comportamiento actual para los llamadores que no lo envían (`abm/detalleTicket`,
  `abm/pruebaAdjuntos`); igual queda marcado riesgo ALTO en `proposal.md` porque es un cambio de
  firma, aunque sea retrocompatible por el default.
- [`JKMT_DONDE_SE_USA` es búsqueda de texto, no dependencia estructural] → Puede haber
  consumidores no detectados (código no guardado como evento, o un alias de nombre). Antes de
  ejecutar el script de BD, confirmar con el desarrollador si hay otro consumidor conocido fuera
  de los listados.
- [Dependencia de `PROC_GET_PROCESO_SISTEMA_TODOS` en `abm/detalleTicketInterno`] → Falta verificar
  si el webservice que expone este SP ya está linkeado al formulario o hay que linkearlo/crearlo;
  queda como tarea explícita en `tasks.md`, con confirmación antes de linkear.

## Migration Plan

1. Escribir el script SQL (ALTER PROCEDURE de ambos SP) en
   `db-scripts/detalleTicketInterno/pendientes/`.
2. Esperar confirmación explícita del desarrollador antes de ejecutarlo.
3. Ejecutar (o pedirle al desarrollador que lo ejecute) y mover el archivo a
   `db-scripts/detalleTicketInterno/aplicados/` con prefijo de fecha.
4. Recién después de aplicado el script, agregar el control nuevo y actualizar los dos eventos JS
   — si se hace en el orden inverso, el control/evento queda referenciando una columna/parámetro
   que todavía no existe en BD.

No aplica rollback de datos (no hay migración de filas existentes, solo firma de SP y un control
nuevo); revertir es simplemente otro `ALTER PROCEDURE` restaurando la firma anterior si hiciera
falta.
