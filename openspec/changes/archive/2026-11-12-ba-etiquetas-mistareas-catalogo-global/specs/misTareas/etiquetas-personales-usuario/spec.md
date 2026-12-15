## MODIFIED Requirements

### Requirement: Listado de etiquetas propias con eliminación inline

El modal "Etiquetas" SHALL mostrar el catálogo GLOBAL de etiquetas (ya no filtrado por
`COD_USUARIO` de sesión: todas las etiquetas creadas por cualquier usuario), cada una renderizada
como badge con la clase `badge-*` correspondiente a su color (o sin clase de color si no tiene).
Cada etiqueta del listado SHALL incluir un control para eliminarla que invoca directamente el
webservice de baja (`PROC_DEL_ETIQUETA_TAREAS`, recreado desde `PROC_DEL_ETIQUETA_PERSONAL` para
sacar "PERSONAL" del nombre ahora que el catálogo es global), sin mostrar ningún modal de
confirmación previo.

Antes de borrar, el procedure de baja SHALL validar si la etiqueta tiene alguna tarea asociada (vía
la tabla puente tarea-etiqueta):
- Si tiene al menos una tarea asociada, SHALL rechazar el borrado (`RESULTADO = 0` +
  `MENSAJE_ERROR` describiendo que no se puede eliminar una etiqueta con tareas asociadas) y el
  cliente SHALL mostrar ese mensaje con `BSNotify` de error, sin quitar la etiqueta del listado.
- Si no tiene ninguna tarea asociada, SHALL borrarla directo (`RESULTADO = 1`) y el cliente SHALL
  quitarla del listado del modal sin recargar el formulario.

Como consecuencia de que el borrado ya rechaza etiquetas con tareas asociadas, ninguna etiqueta
eliminada con éxito puede dejar tareas huérfanas: ya no hace falta limpiar `ASIGNACION_JK3` ni
recargar el listado/kanban de tareas al eliminar una etiqueta (ver escenarios "Confirmar la baja
limpia las tareas asociadas", "Confirmar la baja recarga el listado de tareas" y "Tareas filtradas
por la etiqueta eliminada dejan de verse", que documentan por qué esos efectos ya no aplican).

#### Scenario: Aislamiento por usuario
- **WHEN** dos usuarios distintos abren el modal "Etiquetas"
- **THEN** ya NO hay aislamiento por usuario: ambos ven exactamente el mismo catálogo de etiquetas,
  incluidas las creadas por el otro usuario

#### Scenario: Alta visible sin recargar
- **WHEN** el usuario crea una etiqueta nueva
- **THEN** la etiqueta aparece en el listado inferior del modal sin recargar el formulario, visible
  para cualquier usuario que abra el modal después

#### Scenario: Baja de una etiqueta
- **WHEN** el usuario hace click en el control "x" de una etiqueta de su listado que no tiene
  ninguna tarea asociada
- **THEN** se invoca directamente el webservice de baja (ya sin modal de confirmación previo) y, al
  finalizar con éxito, la etiqueta desaparece del listado sin recargar el formulario

#### Scenario: Confirmación previa al eliminar
- **WHEN** el usuario hace click en el control "x" de cualquier etiqueta del listado, tenga o no
  tareas asociadas
- **THEN** en ningún caso se muestra el modal `BSConfirm` que antes preguntaba "¿Seguro desea
  eliminar la etiqueta...?": el click invoca el webservice de baja directamente

#### Scenario: Cancelar la confirmación no elimina la etiqueta
- **WHEN** ya no existe el modal de confirmación, el rol equivalente lo cumple la validación del
  servidor: el usuario hace click en "x" sobre una etiqueta que tiene al menos una tarea asociada
- **THEN** el webservice de baja devuelve `RESULTADO = 0` (bloqueo en vez de cancelación manual), no
  se ejecuta el `DELETE` y la etiqueta sigue visible en el listado sin cambios

#### Scenario: Confirmar la baja limpia las tareas asociadas
- **WHEN** se elimina con éxito una etiqueta (lo cual, con la validación nueva, solo puede ocurrir
  si no tenía ninguna tarea asociada)
- **THEN** no hace falta limpiar ninguna tarea en `ASIGNACION_JK3`/tabla puente, porque ninguna
  tarea tenía esa etiqueta asignada al momento del borrado

#### Scenario: Confirmar la baja recarga el listado de tareas
- **WHEN** el usuario elimina una etiqueta con éxito
- **THEN** ya NO hace falta recargar automáticamente el listado/kanban de tareas (`recargarTareas()`),
  porque al no tener tareas asociadas (requisito para poder borrarla) ninguna tarea visible se ve
  afectada por el borrado

#### Scenario: Tareas filtradas por la etiqueta eliminada dejan de verse
- **WHEN** el listado de tareas está filtrado por una etiqueta
- **THEN** esa etiqueta ya NO puede eliminarse mientras exista alguna tarea que la tenga asociada
  (bloqueo de la validación nueva), por lo que nunca ocurre que una tarea filtrada deje de verse a
  causa de la eliminación de la etiqueta por la que estaba filtrada

#### Scenario: Eliminar una etiqueta sin tareas asociadas
- **WHEN** el usuario hace click en el control "x" de una etiqueta del listado que no tiene ninguna
  tarea asociada
- **THEN** se invoca directamente el webservice de baja (sin modal de confirmación previo) y, al
  finalizar con éxito, la etiqueta desaparece del listado sin recargar el formulario

#### Scenario: Intento de eliminar una etiqueta con tareas asociadas
- **WHEN** el usuario hace click en el control "x" de una etiqueta del listado que tiene una o más
  tareas asociadas
- **THEN** el webservice de baja devuelve `RESULTADO = 0`, el sistema muestra un `BSNotify` de error
  indicando que no se puede eliminar una etiqueta con tareas asociadas, y la etiqueta permanece
  visible en el listado sin cambios

### Requirement: Ubicación de la etiqueta en la kanban-card

La `kanban-card` SHALL mostrar, en la misma columna donde se muestra la fecha de compromiso,
inmediatamente debajo de esta, la PRIMERA etiqueta asociada a la tarea (según el orden de
asociación: la más antigua) y, si la tarea tiene más de una etiqueta asociada, un indicador "+N"
junto a esa primera etiqueta, donde N es la cantidad de etiquetas adicionales (total de etiquetas
asociadas menos 1). Si la tarea no tiene ninguna etiqueta asociada, esa columna SHALL mostrar
únicamente la fecha de compromiso (o nada, si tampoco corresponde mostrar fecha), sin dejar un
espacio en blanco reservado ni mostrar ningún indicador "+N".

#### Scenario: Tarea con etiqueta y fecha de compromiso
- **WHEN** se renderiza la `kanban-card` de una tarea con `FECHA_COMPROMISO` no nula y exactamente
  una etiqueta asociada
- **THEN** la columna de la fecha de compromiso muestra la fecha arriba y esa etiqueta debajo, sin
  ningún indicador "+N"

#### Scenario: Tarea sin etiqueta
- **WHEN** se renderiza la `kanban-card` de una tarea sin ninguna etiqueta asociada
- **THEN** la columna de la fecha de compromiso no muestra ninguna fila de etiqueta ni ningún
  indicador "+N"

#### Scenario: Tarea con una sola etiqueta
- **WHEN** se renderiza la `kanban-card` de una tarea con exactamente una etiqueta asociada
- **THEN** la columna de la fecha de compromiso muestra esa etiqueta, sin ningún indicador "+N"

#### Scenario: Tarea con varias etiquetas
- **WHEN** se renderiza la `kanban-card` de una tarea con 3 etiquetas asociadas
- **THEN** la columna de la fecha de compromiso muestra la primera etiqueta (la de asociación más
  antigua) seguida del indicador "+2"

### Requirement: Etiqueta correcta en el modal de detalle de tarea

El modal de detalle de tarea SHALL mostrar, en la zona de etiquetas (reemplazo de
`#etiqueta-ticket`), TODAS las etiquetas asociadas a la tarea actualmente abierta, cada una como su
propio badge con nombre y color, y SHALL actualizar ese listado cada vez que se abre el detalle de
una tarea distinta — no debe persistir las etiquetas de una tarea previamente vista.

#### Scenario: Abrir detalle de dos tareas distintas con etiquetas distintas
- **WHEN** el usuario abre el detalle de la tarea A (con 2 etiquetas) y luego, sin recargar el
  formulario, abre el detalle de la tarea B (con una etiqueta diferente)
- **THEN** la zona de etiquetas muestra las 2 etiquetas de la tarea A al abrir su detalle, y la
  etiqueta de la tarea B al abrir el detalle de esta

#### Scenario: Tarea sin etiqueta
- **WHEN** el usuario abre el detalle de una tarea sin ninguna etiqueta asociada
- **THEN** la zona de etiquetas del modal de detalle queda oculta

### Requirement: Precarga de etiqueta en el modal de edición abierto desde el detalle

Cuando el modal de edición de tarea (`#modal-editar-desc`, función `abrirModalEdicion`) se abre
desde el modal de detalle de una tarea que tiene una o más etiquetas asociadas, el picker de
selección múltiple de etiquetas SHALL venir precargado con TODAS las etiquetas ya asociadas a esa
tarea, sin requerir que el usuario las vuelva a seleccionar.

#### Scenario: Edición de una tarea con etiqueta ya asignada
- **WHEN** el usuario abre el detalle de una tarea que tiene 2 etiquetas asociadas y luego abre su
  modal de edición
- **THEN** el picker de etiquetas aparece precargado con las 2 etiquetas ya asignadas a esa tarea

#### Scenario: Edición de una tarea sin etiqueta asignada
- **WHEN** el usuario abre el detalle de una tarea sin ninguna etiqueta asociada y luego abre su
  modal de edición
- **THEN** el picker de etiquetas aparece vacío
