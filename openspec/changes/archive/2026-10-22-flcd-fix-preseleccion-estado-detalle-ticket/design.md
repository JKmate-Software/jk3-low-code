## Context

Ver `proposal.md` - Why para el caso concreto (reclamo 74825). `PROC_GET_INFO_TICKET_PORTAL` ya hace
el `JOIN` necesario contra `DET_RECLAMOS_CLIENTES D` (para `ESTADO`, `COD_USUARIO_DESTINO`, etc.):
`D.COD_RESULTADO_RECLAMO` está disponible en el mismo `SELECT FIRST 1 ... NOT EXISTS (...)` que ya
filtra la fila vigente, sin joins ni subconsultas nuevas.

## Goals / Non-Goals

**Goals:**
- Que `select-estado` precargue el resultado realmente vigente del ticket al abrir el modal de
  edición de `abm/detalleTicketInterno`.
- No modificar el significado de ningún campo de salida existente de `PROC_GET_INFO_TICKET_PORTAL`,
  para no arriesgar a los demás consumidores del procedure.

**Non-Goals:**
- No se toca `abm/detalleTicket`: su modal de edición (`FORM_ONLOAD.js:36-47`) no tiene `select-estado`
  ni ningún control de estado/resultado (solo prioridad, tipo y asignado) — confirmado al revisar el
  código del formulario, no hay bug que corregir ahí.
- No se renombra el campo `COD_ESTADO` existente (sigue siendo `ER.COD_ESTADO_RECLAMO`) ni se audita
  el resto de los consumidores del procedure (`abm/agendaEvento`, `abm/agendaEventoTickets`,
  `abm/agendaEventoTicketsErr`, `abm/emisioncomprobantev2`, `abm/pruebaAdjuntos`): no están tomados en
  esta instancia y, al ser un campo agregado (no modificado), no hay riesgo de romperlos.
- No se revisa el resto del modal de edición (`select-prioridad`, `select-tipo`, `select-asignado`):
  esos usan como clave el mismo valor textual/numérico que ya devuelve el procedure para ese campo
  (`PRIORIDAD`, `TIPO_SISTEMA`, `COD_USUARIO_ASIGNADO`), sin el desfasaje de espacios de ID que tiene
  `COD_ESTADO` vs. `select-estado`.

## Decisions

**Agregar un campo de salida nuevo, no corregir el valor de `COD_ESTADO`.** Ver proposal.md - Impact:
varios formularios consumen `PROC_GET_INFO_TICKET_PORTAL` (5 de ellos no tomados en esta instancia),
así que no se puede confirmar si alguno depende del valor actual de `COD_ESTADO`
(`ER.COD_ESTADO_RECLAMO`). Agregar `COD_RESULTADO_RECLAMO_VIGENTE` como columna nueva es riesgo BAJO
(agregar campo de salida, no cambiar uno existente — tabla de riesgo de `donde-se-usa.md`); corregir
el valor de `COD_ESTADO` in situ sería riesgo ALTO (cambiar el dominio de un campo existente) para
esos consumidores. Alternativa descartada: renombrar `COD_ESTADO` a algo más preciso — rompería la
firma para todo consumidor existente, el mismo riesgo que corregir su valor.

**De dónde sale el valor.** `D.COD_RESULTADO_RECLAMO` (alias `D` sobre `DET_RECLAMOS_CLIENTES`) ya es
parte del `FROM`/`JOIN` del `SELECT FIRST 1` existente, filtrado por el mismo `NOT EXISTS` que
garantiza "la última fila" del ticket — el mismo criterio que ya usa `PROC_GET_HITOS_TICKET_PORTAL` y
`PROC_INS_MEN_TICKET_PORTAL` para "resultado vigente". Solo hace falta sumarlo a la lista de columnas
del `SELECT`/`INTO`, sin joins nuevos.

**Nombre del campo nuevo.** `COD_RESULTADO_RECLAMO_VIGENTE`: usa el nombre real de la columna de
origen (`COD_RESULTADO_RECLAMO`, consistente con el resto del ecosistema que ya usa ese nombre en
`DET_RECLAMOS_CLIENTES`/`PROC_GET_HITOS_TICKET_PORTAL`/`PROC_INS_MEN_TICKET_PORTAL`) más el sufijo
`_VIGENTE` para distinguirlo del `COD_ESTADO` existente y dejar explícito que es el resultado de la
fila actual, no el estado. 30 caracteres, dentro del límite de 31 de Firebird 3.

**En el frontend, usar el campo nuevo solo para la clave del `selectItem`.** En
`FORM_ONLOAD.js` de `abm/detalleTicketInterno`, `datos.COD_ESTADO` se reemplaza por
`datos.COD_RESULTADO_RECLAMO_VIGENTE` como primer argumento de
`JKSelectInstances['select-estado'].selectItem(...)`; el segundo argumento (`datos.ESTADO`, la
etiqueta visible) no cambia.

## Risks / Trade-offs

- [Trade-off] `PROC_GET_INFO_TICKET_PORTAL` queda con dos campos relacionados al estado/resultado del
  ticket (`COD_ESTADO` y `COD_RESULTADO_RECLAMO_VIGENTE`) de significado distinto → aceptado: separar
  ambos conceptos es justamente la corrección; fusionarlos de nuevo reintroduciría el bug.
- [Riesgo] Los 5 consumidores no tomados en esta instancia podrían, en teoría, también necesitar el
  resultado vigente (no solo el estado) y no saberlo → Mitigación: ninguna en este change (fuera de
  alcance); si alguno lo necesita, puede empezar a leer el campo nuevo sin que este change lo rompa.

## Migration Plan

- `CREATE OR ALTER PROCEDURE PROC_GET_INFO_TICKET_PORTAL` en
  `db-scripts/detalleTicketInterno/pendientes/`, con su extracción de estado actual en
  `db-scripts/detalleTicketInterno/rollback/`. Aditivo (agrega columna de salida): `CREATE OR ALTER`
  es idempotente, no requiere ventana de mantenimiento.
- Edición directa de `FORM_ONLOAD.js` de `abm/detalleTicketInterno` (evento ya existente, no requiere
  tool MCP de creación), seguida de `compilar_y_previsualizar` y relectura en frío de
  `form.json`/`form.html` antes de dar la tanda por terminada.
