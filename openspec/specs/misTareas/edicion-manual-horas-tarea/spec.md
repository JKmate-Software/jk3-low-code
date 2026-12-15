# edicion-manual-horas-tarea Specification

## Purpose

Permite corregir el tiempo TOTAL acumulado de una tarea (ajustando el registro de
`HORARIOS_DESARROLLADORES` más reciente) cuando quedó distorsionado (ej. por una tarea olvidada sin
pausar), exigiendo siempre un motivo que justifique la corrección. Solo disponible para tareas que no
están `EN_CURSO`.

## Requirements

### Requirement: Acción de edición manual del tiempo total, con dos disparadores equivalentes

El sistema SHALL ofrecer dos disparadores que abren el mismo modal de edición manual de horas para
una tarea:
- Un ícono de lápiz que aparece al hacer hover sobre el bloque de reloj/tiempo de la card de esa
  tarea en el tablero kanban, detectando el click en toda el área de ese hover (no solo sobre el
  ícono).
- Un botón en el header del panel "Control de horarios" (`visorHistorial()`/`#contenedor-historial`)
  del detalle de la tarea, equivalente al botón de edición ya existente en el header del panel
  "Descripción".

Ambos disparadores SHALL estar disponibles únicamente cuando la tarea no está `EN_CURSO` **y** tiene
al menos un registro de `HORARIOS_DESARROLLADORES` (sin registros no hay "registro más reciente"
sobre el cual aplicar el ajuste).

#### Scenario: Hover sobre el tiempo de una tarea pausada/finalizada en el kanban

- **WHEN** el desarrollador pasa el mouse sobre el bloque de reloj/tiempo de una card cuya tarea no
  está `EN_CURSO`
- **THEN** el contenido de ese bloque baja de opacidad y aparece un ícono de lápiz

#### Scenario: Click en cualquier punto del hover del kanban abre el modal

- **WHEN** el desarrollador hace click en cualquier parte del bloque de reloj/tiempo en hover (el
  ícono de lápiz o el resto del área)
- **THEN** se abre el modal de edición manual de horas para esa tarea

#### Scenario: Botón en el header del panel Control de horarios abre el mismo modal

- **WHEN** el desarrollador hace click en el botón de edición del header del panel "Control de
  horarios" del detalle de una tarea que no está `EN_CURSO`
- **THEN** se abre el mismo modal de edición manual de horas para esa tarea

#### Scenario: Disparadores ausentes para una tarea EN_CURSO

- **WHEN** la tarea está `EN_CURSO`
- **THEN** ni el ícono de lápiz del kanban ni el botón del panel "Control de horarios" están
  disponibles para esa tarea

#### Scenario: Disparadores ausentes para una tarea sin ningún registro de horario

- **WHEN** la tarea no tiene ningún registro de `HORARIOS_DESARROLLADORES` asociado
- **THEN** ni el ícono de lápiz del kanban ni el botón del panel "Control de horarios" están
  disponibles para esa tarea

### Requirement: El modal renderiza la tarea como card con inputs de horas/minutos en el lugar del tiempo

El modal SHALL renderizar la tarea con el mismo formato visual de card que el tablero kanban (en un
tamaño mayor), reemplazando el bloque de tiempo total (no el de horas estimadas) por 2 inputs
numéricos -- horas y minutos -- ubicados en el mismo lugar visual donde se muestra ese tiempo en la
card real, precargados con el valor total actual. El borde izquierdo de la card SHALL mostrar el
color de prioridad de la tarea de forma estática, sin el efecto hover que tienen las cards reales del
kanban.

#### Scenario: Abrir el modal precarga el total actual

- **WHEN** se abre el modal de edición manual de una tarea
- **THEN** los inputs de horas y minutos muestran el tiempo total acumulado actual de esa tarea

### Requirement: El motivo de edición es obligatorio

El modal de edición manual SHALL exigir un motivo/justificación no vacío antes de habilitar la
confirmación, y SHALL rechazar el guardado (sin invocar el webservice) si el motivo queda vacío.

#### Scenario: Intentar guardar sin motivo

- **WHEN** el desarrollador modifica horas/minutos y presiona "Guardar" sin completar el campo de
  motivo
- **THEN** el sistema muestra un aviso (`BSNotify`) y no invoca el webservice de edición manual

#### Scenario: Guardar con motivo completo

- **WHEN** el desarrollador modifica horas/minutos, completa el motivo y presiona "Guardar"
- **THEN** el sistema invoca el webservice de edición manual con los nuevos valores y el motivo
  ingresado

### Requirement: Select de motivos predefinidos autocompleta el textarea de motivo

El modal de edición manual de horas (`modal-editar-horas-manual`) SHALL ofrecer, a la izquierda del
textarea `txtMotivoEdicionManual` y en la misma línea, un control select con motivos predefinidos.
El select SHALL incluir una opción "Ninguno" y cuatro motivos predefinidos (etiqueta corta -> texto
predefinido, redactado en primera persona porque el historial lo muestra como "Editado por: <texto>",
como si lo escribiera el propio desarrollador, y sin tildes porque el VFS no renderiza bien los
acentos en los literales de `DATASET`/eventos de este formulario -- se ven como "." en `form.html`):
"Sin conexion al sistema" ("Trabaje sin conexion al sistema (en el cliente/en campo) y cargo el
tiempo manualmente."), "Horas en otra tarea" ("Cargue estas horas por error en otra tarea y las
corrijo en esta."), "Olvido de pausar" ("Me olvide de pausar la tarea y quedo en curso de un dia
para el otro, acumulando mas horas de las esperadas.") y "Olvido poner en curso" ("Me olvide de
poner la tarea en curso antes de empezar a trabajar, asi que cargo las horas manualmente."). Al
elegir cualquiera de los cuatro motivos predefinidos, el sistema
SHALL reemplazar el contenido de `txtMotivoEdicionManual` con el texto predefinido de esa opción. Al
elegir "Ninguno", el sistema SHALL vaciar el contenido de `txtMotivoEdicionManual`. El textarea SHALL
seguir siendo editable por el desarrollador después de cualquiera de esos reemplazos.

#### Scenario: Elegir una opción predefinida autocompleta el motivo

- **WHEN** el desarrollador abre el modal de edición manual de horas y selecciona uno de los cuatro
  motivos predefinidos en el select de motivos
- **THEN** `txtMotivoEdicionManual` queda con el texto predefinido de esa opción

#### Scenario: El textarea sigue siendo editable tras el autocompletado

- **WHEN** el desarrollador selecciona una opción predefinida y luego edita manualmente el texto de
  `txtMotivoEdicionManual`
- **THEN** el textarea acepta la edición manual sin quedar bloqueado ni revertir al texto predefinido

#### Scenario: Elegir "Ninguno" vacía el textarea

- **WHEN** el desarrollador selecciona la opción "Ninguno" del select de motivos, con o sin texto
  previamente escrito en `txtMotivoEdicionManual`
- **THEN** `txtMotivoEdicionManual` queda vacío y el desarrollador puede seguir escribiendo
  libremente como hoy

#### Scenario: El guardado sigue enviando el texto final del textarea

- **WHEN** el desarrollador guarda la edición manual de horas, sin importar si el motivo se originó
  por selección del select o por tipeo manual
- **THEN** el webservice de edición manual recibe el texto final presente en `txtMotivoEdicionManual`
  en ese momento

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
