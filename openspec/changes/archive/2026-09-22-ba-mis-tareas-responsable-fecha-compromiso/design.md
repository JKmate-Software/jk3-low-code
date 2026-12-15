## Context

Ver `proposal.md` - Why. Los tres puntos de este change viven en el mismo archivo de eventos
(`eventos/170421183-FORM_SCRIPTS.js`), en dos funciones: `verDetalleTarea` (detalle modal) y
`construirTarea` (card del tablero kanban). No se toca ningún control ni columna de grilla, así
que no aplica el protocolo de `compilar_y_previsualizar`.

`GET_ASIGNACION_DESARROLLADORES` ya devuelve `DESARROLLADOR_ACTUAL`/`COD_DESARROLLADOR_ACTUAL`
(usados hoy por el select "Responsable *"). `FECHA_COMPROMISO` todavía no lo devuelve -- depende
del script pendiente de aplicar del change `ba-fecha-compromiso-tareas`
(`db-scripts/misTareas/pendientes/fecha-compromiso-tareas.sql`).

## Goals / Non-Goals

**Goals:**
- Unificar qué campo se considera "Responsable" de una tarea en las tres superficies del
  formulario (detalle, card, select de editar), sin tocar ningún procedure.
- Mostrar la fecha de compromiso real en el detalle en cuanto el dato exista en la respuesta del
  procedure.
- Agregar el indicador visual de compromiso próximo sin alterar el layout ya validado de la card.

**Non-Goals:**
- Rediseñar el modal de detalle o el de agregar/editar más allá de los campos puntuales
  mencionados (ver "Fuera de alcance" en proposal.md).
- Modificar `GET_ASIGNACION_DESARROLLADORES`/`SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3` -- eso es
  responsabilidad exclusiva del change `ba-fecha-compromiso-tareas`.

## Decisions

- **Qué campo es el "Responsable" mostrado**: se usa `DESARROLLADOR_ACTUAL`/
  `COD_DESARROLLADOR_ACTUAL` (el mismo que ya carga el select "Responsable *" al editar), no
  `NOMBRE_PESPONDABLE`/`COD_DESARROLLADOR_RESP`. La tarea de origen (#6036) deja explícito este
  criterio: el detalle y la card deben coincidir con lo que ya muestra el select de editar, que se
  da por válido tal cual está hoy. Alternativa considerada -- mostrar `NOMBRE_PESPONDABLE` y
  arreglar el select en su lugar -- se descarta porque el select es el campo que efectivamente se
  usa para asignar/reasignar la tarea (edición activa), mientras que `COD_DESARROLLADOR_RESP`
  puede quedar sin cargar (por eso "a veces no se ve"); no hay evidencia en `AGENTS.md`,
  `dependencias/dependencias.json` ni las specs archivadas de `misTareas` de que
  `COD_DESARROLLADOR_RESP` tenga un significado de negocio distinto y deliberado.
- **Orden de implementación de la fecha de compromiso**: antes de tocar la línea 362, verificar
  con el desarrollador si `db-scripts/misTareas/pendientes/fecha-compromiso-tareas.sql` ya fue
  aplicado (o si el change `ba-fecha-compromiso-tareas` ya se archivó). Si no lo está, ese punto
  puntual queda bloqueado -- los otros dos (responsable consistente, indicador visual con la fecha
  que ya exista, aunque sea `null` hasta entonces) no dependen de ese script y pueden avanzar
  igual.
- **La card muestra `FECHA_COMPROMISO` en vez de `FECHA_HORA_CREA`, oculta si la tarea está
  finalizada**: la zona de fecha de la card (`construirTarea`) pasa a mostrar
  `tarea.FECHA_COMPROMISO` (vacía si es nula) en vez de la fecha de creación -- coherente con que
  esa zona ahora también aloja el punto de color de compromiso. Además, esa zona completa
  (fecha + punto + tooltip) se oculta directamente cuando `ESTADO_ASIGNACION` es `FINALIZADA` o
  `FINALIZA DESARROLLO` (`mostrarFechaCompromiso = !tareaFinalizada && !!tarea.FECHA_COMPROMISO`):
  una tarea terminada no necesita seguir avisando sobre su compromiso, sin importar si la fecha era
  próxima, vencida o lejana.
- **Implementación del indicador visual**: tres clases CSS condicionales, mutuamente excluyentes,
  agregadas al punto de color en `construirTarea` -- `card-compromiso-amarillo` (+1/+2 días),
  `card-compromiso-morado` (hoy) y `card-compromiso-rojo` (vencida; el caso vencido solo puede
  darse ya con `mostrarFechaCompromiso` en `true`, es decir tarea no finalizada) -- calculadas
  comparando `FECHA_COMPROMISO` contra la fecha de hoy con `moment.js` (`diff(..., 'days')`),
  reutilizando el patrón ya presente (pero comentado) de `colorPendiente`/`badgePendiente` como
  referencia de estilo -- no se reutiliza ese badge tal cual porque compite visualmente con la
  barra de prioridad, tal como pide el criterio de aceptación. El mismo color se aplica también
  como `style="color: ..."` en línea al texto de la fecha (no solo al punto), y el `title` con el
  motivo ("Compromiso vence hoy", "Compromiso vencido", etc.) va sobre el texto de la fecha, no
  sobre el punto -- así el tooltip aparece al pasar el mouse por la fecha, que es la zona más
  grande y visible, no solo por el punto de 6x6px. Los tres rangos son excluyentes, así que alcanza
  con un if/else if/else if en ese orden, sin necesitar prioridad entre colores. Los colores
  reutilizan la paleta ya usada por las columnas del tablero (`#EEBF32` ambar de EN_CURSO,
  `#7B4DCC` morado de FINALIZA DESARROLLO, `#C42820` rojo de REABIERTO) para mantener coherencia
  visual con el resto del formulario.

## Risks / Trade-offs

- [El script de `ba-fecha-compromiso-tareas` no está aplicado cuando se llega a implementar este
  change] → Mitigación: implementar y verificar primero los puntos 1 (responsable) y 3 (indicador
  visual, que ya puede probarse con `FECHA_COMPROMISO` en `null` sin romper nada) sin bloquear todo
  el change; dejar el punto 2 (fecha real en detalle) como último paso, condicionado a confirmar
  con el desarrollador que el script ya se aplicó.
- [Cambiar el campo de "Responsable" podría sorprender a un usuario acostumbrado a ver
  `NOMBRE_PESPONDABLE`] → Mitigación: ninguna requerida a nivel código -- es exactamente el
  comportamiento pedido por el criterio de aceptación de la tarea #6036; si surge un reclamo de
  negocio después, es una decisión a nivel de datos (cargar `COD_DESARROLLADOR_RESP`
  consistentemente), no de este formulario.
