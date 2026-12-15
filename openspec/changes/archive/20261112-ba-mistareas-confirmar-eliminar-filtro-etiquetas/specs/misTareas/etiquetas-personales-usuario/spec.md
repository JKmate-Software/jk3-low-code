## MODIFIED Requirements

### Requirement: Listado de etiquetas propias con eliminación inline
El modal "Etiquetas" SHALL mostrar únicamente las etiquetas creadas por el usuario autenticado
(filtradas por `COD_USUARIO` de sesión), cada una renderizada como badge con la clase `badge-*`
correspondiente a su color (o sin clase de color si no tiene). Cada etiqueta del listado SHALL incluir
un control para eliminarla que, antes de invocar el webservice de baja, muestra un modal de
confirmación (patrón estándar de confirmación ya usado en el resto del sistema); solo si el usuario
confirma se invoca el webservice de baja. Al confirmarse la baja de una etiqueta:
- El webservice de baja SHALL dejar `COD_ETIQUETAS_PERSONALES` en `NULL` (tabla `ASIGNACION_JK3`) en
  todas las tareas que tenían esa etiqueta asignada, de modo que ninguna tarea quede referenciando una
  etiqueta ya eliminada.
- El sistema SHALL recargar automáticamente el listado/kanban de tareas (`recargarTareas()`), sin
  intervención manual del usuario, de forma que las tareas afectadas (o las que estaban filtradas por
  esa etiqueta) dejen de mostrarla o de aparecer según corresponda.
- La etiqueta eliminada SHALL desaparecer del listado del modal "Etiquetas" sin recargar el formulario.

Si el usuario cancela la confirmación, el sistema SHALL NOT invocar el webservice de baja y la
etiqueta SHALL permanecer sin cambios en el listado.

#### Scenario: Aislamiento por usuario
- **WHEN** dos usuarios distintos tienen etiquetas propias creadas
- **THEN** cada uno ve en su modal únicamente las etiquetas que él mismo creó

#### Scenario: Alta visible sin recargar
- **WHEN** el usuario crea una etiqueta nueva
- **THEN** la etiqueta aparece en el listado inferior del modal sin recargar el formulario

#### Scenario: Baja de una etiqueta
- **WHEN** el usuario hace click en el control "x" de una etiqueta de su listado
- **THEN** se invoca el webservice de baja para esa etiqueta y, al finalizar con éxito, la etiqueta
  desaparece del listado sin recargar el formulario

#### Scenario: Confirmación previa al eliminar
- **WHEN** el usuario hace click en el control "x" de una etiqueta de su listado
- **THEN** se muestra un modal de confirmación y NO se invoca el webservice de baja hasta que el
  usuario confirme

#### Scenario: Cancelar la confirmación no elimina la etiqueta
- **WHEN** el usuario hace click en "x" y luego cancela el modal de confirmación
- **THEN** no se invoca el webservice de baja y la etiqueta sigue visible en el listado sin cambios

#### Scenario: Confirmar la baja limpia las tareas asociadas
- **WHEN** el usuario confirma la eliminación de una etiqueta que tenía tareas asociadas
  (`COD_ETIQUETAS_PERSONALES` apuntando a esa etiqueta)
- **THEN** se invoca el webservice de baja, todas esas tareas quedan con `COD_ETIQUETAS_PERSONALES`
  en `NULL`, y la etiqueta desaparece del listado del modal sin recargar el formulario

#### Scenario: Confirmar la baja recarga el listado de tareas
- **WHEN** el usuario confirma la eliminación de una etiqueta
- **THEN** el listado/kanban de tareas se recarga automáticamente (`recargarTareas()`) sin que el
  usuario tenga que refrescar manualmente

#### Scenario: Tareas filtradas por la etiqueta eliminada dejan de verse
- **WHEN** el listado de tareas estaba filtrado por una etiqueta y el usuario confirma su eliminación
- **THEN** tras la recarga automática, las tareas que solo aparecían por ese filtro de etiqueta dejan
  de mostrarse
