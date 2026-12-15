## MODIFIED Requirements

### Requirement: La edición ajusta el registro más reciente de la tarea

Al confirmar una edición manual, el sistema SHALL insertar un registro NUEVO en
`HORARIOS_DESARROLLADORES` asociado a la misma tarea (`COD_ASIGNACION_JK3`), con
`HORARIO_INICIO`/`HORARIO_FIN` calculados de forma que la nueva suma total de todos los registros de
la tarea sea igual al valor de horas/minutos ingresado -- incluso cuando ese valor es MENOR a la suma
de los registros previos ya preservados, en cuyo caso el registro nuevo SHALL tener una duración
NEGATIVA (una resta al total, no una ventana de trabajo real) en vez de bloquear el guardado -- y
SHALL persistir ese registro nuevo con
`ES_EDITADO_MANUAL = 1`, `MOTIVO_EDICION_MANUAL` igual al motivo ingresado, y `DURACION_ANTERIOR_MIN`
igual a la duración que tenía el registro más reciente de la tarea antes de esta edición (para poder
mostrar "antes -> después" en el historial). El sistema SHALL dejar intacto el registro más reciente
preexistente (y cualquier otro registro previo de la tarea), sea su origen una fichada automática o
una edición manual anterior -- ninguna edición manual SHALL hacer `UPDATE` sobre un registro
preexistente de `HORARIOS_DESARROLLADORES`. El sistema SHALL determinar cuál es "el registro más
reciente de la tarea" (para `HORARIO_FIN` de referencia, `DURACION_ANTERIOR_MIN` y la suma de los
demás registros) por orden de CREACIÓN (`COD_HORARIOS_DESARROLLADORES` descendente), no por
`HORARIO_INICIO` -- una edición manual recalcula `HORARIO_INICIO` hacia atrás, por lo que un registro
editado puede tener un `HORARIO_INICIO` anterior al de otro registro real posterior de la misma
tarea. El sistema SHALL tomar ese estado real de `HORARIOS_DESARROLLADORES` al momento de abrir el
modal de edición, sin reusar datos cacheados de una apertura anterior -- independientemente de qué
acción haya creado ese registro más reciente (una edición manual previa, pausar, reanudar,
finalizar, u otro fichaje normal de la tarea).

#### Scenario: Confirmar una edición manual

- **WHEN** la edición manual se guarda exitosamente
- **THEN** se inserta un registro nuevo de `HORARIOS_DESARROLLADORES` para esa tarea con
  `HORARIO_INICIO`/`HORARIO_FIN` calculados para que el total coincida con lo ingresado,
  `ES_EDITADO_MANUAL = 1`, `MOTIVO_EDICION_MANUAL` igual al texto ingresado por el desarrollador, y
  `DURACION_ANTERIOR_MIN` igual a la duración que tenía el registro más reciente antes de esta
  edición, **y** el registro preexistente más reciente permanece sin modificar

#### Scenario: El panel refleja la edición al refrescar

- **WHEN** el panel "Control de horarios" vuelve a consultar `GET_HORARIOS_ASIGNACION` tras guardar
  una edición manual
- **THEN** aparece un card nuevo con los valores de la edición, además de los cards de los registros
  previos de la tarea (sin que ninguno desaparezca ni cambie), y la card de la tarea en el kanban
  muestra el nuevo tiempo total

#### Scenario: Editar la misma hora dos veces seguidas

- **WHEN** el desarrollador edita manualmente las horas de una tarea y, luego de guardar, repite la
  edición manual una segunda vez sobre la misma tarea (reabriendo el modal de edición)
- **THEN** la segunda edición inserta OTRO registro nuevo adicional en `HORARIOS_DESARROLLADORES`, sin
  reemplazar ni eliminar el registro insertado por la primera edición, **y** `DURACION_ANTERIOR_MIN`
  de la segunda edición refleja la duración del registro insertado por la primera edición (no la del
  registro que esa primera edición ya dejó atrás)

#### Scenario: Editar horas después de que otra acción generó un registro nuevo

- **WHEN** entre que se abrió el detalle de la tarea y que se confirma una edición manual, ocurre
  otra acción que crea un registro nuevo en `HORARIOS_DESARROLLADORES` para esa tarea (por ejemplo,
  pausar o reanudar la tarea) sin que el modal de edición se haya reabierto desde entonces
- **THEN** el registro insertado por la edición manual toma como base el registro real más reciente
  (el creado por esa otra acción, identificado por tener el `COD_HORARIOS_DESARROLLADORES` más alto,
  no necesariamente el `HORARIO_INICIO` más tardío), y aparece primero en el historial -- que ordena
  por `COD_HORARIOS_DESARROLLADORES` descendente -- sin calcularse contra un registro que ya dejó de
  ser el más reciente

#### Scenario: Bajar el total por debajo de lo ya acumulado en registros previos

- **WHEN** el desarrollador ingresa un total de horas MENOR a la suma de los registros previos ya
  preservados de la tarea (por ejemplo, una tarea con varios registros previos que suman 5hs, y el
  desarrollador corrige el total a 2hs porque se olvidó de pausar)
- **THEN** el guardado NO se bloquea, se inserta un registro nuevo con duración NEGATIVA (la resta
  necesaria para que la suma total dé el valor ingresado), `ES_EDITADO_MANUAL = 1` y
  `MOTIVO_EDICION_MANUAL` igual al motivo ingresado, **y** el total que se ve en el kanban, "Horas
  sobre estimado" y el panel coincide exactamente con el valor ingresado, **y** ese registro negativo
  se muestra en el historial con su duración formateada de forma legible (ej. `-3:00`, no `-3:-0` ni
  texto roto)

#### Scenario: Editar una fichada automática preexistente

- **WHEN** la tarea ya tenía un registro de `HORARIOS_DESARROLLADORES` generado por una fichada
  normal (no manual, `ES_EDITADO_MANUAL = 0`) y el desarrollador edita manualmente sus horas
- **THEN** ese registro original de la fichada automática permanece intacto (sin tocar sus campos) y
  se agrega un registro nuevo con `ES_EDITADO_MANUAL = 1` y el valor editado
