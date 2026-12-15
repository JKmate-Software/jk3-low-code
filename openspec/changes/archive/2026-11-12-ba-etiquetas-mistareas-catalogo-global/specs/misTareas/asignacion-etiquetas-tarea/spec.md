## MODIFIED Requirements

### Requirement: Selector de etiqueta en el modal de tarea

El modal de agregar/editar tarea de `abm/misTareas` SHALL incluir un picker de selección MÚLTIPLE
(input de búsqueda que abre un modal con una grilla) que liste el catálogo GLOBAL de etiquetas
(ya no filtrado por `COD_USUARIO`), obtenidas vía `PROC_LIST_ETIQUETAS_TAREAS` (recreado desde
`PROC_LIST_ETIQUETAS_PERSONALES` para sacar "PERSONAL" del nombre ahora que el catálogo es global) y
cargadas una sola vez al abrir el formulario, y permita elegir cero, una o varias.

> Nota de implementación: el diseño original proponía un control SELECT con autocompletado/ajax
> (`DATASET` parametrizado con `@P_COD_USUARIO` contra el procedure). Se descartó porque el motor
> de JK3 no soporta un parámetro `@` dentro de una llamada a stored procedure en el `DATASET` de un
> SELECT AJAX (confirmado: el único precedente real en la plataforma, `cboCalendario`, usa `@param`
> en una cláusula WHERE sobre una tabla plana, no dentro de un procedure call). Se reemplazó por el
> mismo patrón de picker de modal + grilla ya usado en este formulario para asignar un ticket
> (`txtAsignarTicket`/`grillaAsigTickets`), extendido a selección múltiple.

#### Scenario: Apertura del picker de etiqueta
- **WHEN** el usuario toca el input de etiqueta del modal de agregar/editar tarea
- **THEN** el sistema abre un modal con una grilla de selección que lista el catálogo global de
  etiquetas

### Requirement: Máximo una etiqueta por tarea

El sistema SHALL permitir que una tarea tenga asociadas CERO, UNA o VARIAS etiquetas
simultáneamente. El picker SHALL ser de selección múltiple, permitiendo marcar o desmarcar cada
etiqueta de la grilla de forma independiente, sin que seleccionar una quite la selección de otra ya
marcada en el mismo modal.

#### Scenario: Selección de una etiqueta
- **WHEN** el usuario marca una fila de etiqueta en la grilla del picker (sin ninguna otra marcada
  todavía en esa apertura del modal)
- **THEN** el sistema deja esa etiqueta seleccionada, sin reemplazar ninguna otra (ya no hay
  reemplazo: el picker es de selección múltiple)

#### Scenario: Selección de varias etiquetas
- **WHEN** el usuario marca 2 filas de etiqueta distintas en la grilla del picker, en la misma
  apertura del modal
- **THEN** el sistema conserva ambas etiquetas como seleccionadas (el input queda reflejando que
  hay más de una), sin reemplazar ninguna selección previa dentro del mismo modal

#### Scenario: Deselección de una etiqueta
- **WHEN** el usuario, con 2 etiquetas ya marcadas en la grilla del picker, desmarca una de ellas
- **THEN** esa etiqueta deja de estar seleccionada y la otra permanece marcada

### Requirement: Persistencia de la etiqueta asociada a la tarea

Al guardar el alta o la edición de una tarea (`ASIGNACION_JK3`) con una o más etiquetas
seleccionadas en el picker, el sistema SHALL persistir esa selección como filas de la tabla puente
tarea-etiqueta, asociadas a `COD_ASIGNACION_JK3` de esa tarea. Al editar una tarea, la nueva
selección completa (incluida "ninguna") SHALL reemplazar completamente el conjunto previo de
etiquetas asociadas a esa tarea — no se acumulan selecciones de guardados anteriores.

#### Scenario: Alta de tarea con etiqueta
- **WHEN** el usuario guarda el alta de una tarea nueva con una o más etiquetas seleccionadas en el
  picker
- **THEN** el sistema persiste una asociación en la tabla puente tarea-etiqueta por cada etiqueta
  seleccionada, para la tarea recién creada

#### Scenario: Alta de tarea con etiquetas
- **WHEN** el usuario guarda el alta de una tarea nueva con 2 etiquetas seleccionadas en el picker
- **THEN** el sistema persiste ambas asociaciones en la tabla puente tarea-etiqueta para la tarea
  recién creada

#### Scenario: Edición de tarea reemplaza la etiqueta asociada
- **WHEN** el usuario guarda la edición de una tarea que ya tenía una etiqueta asociada, eligiendo
  una selección distinta en el picker (otra etiqueta, varias, o ninguna)
- **THEN** el sistema reemplaza el conjunto de asociaciones de esa tarea en la tabla puente
  tarea-etiqueta por el nuevo conjunto seleccionado

#### Scenario: Edición de tarea reemplaza el conjunto de etiquetas asociadas
- **WHEN** el usuario guarda la edición de una tarea que ya tenía 2 etiquetas asociadas, dejando
  marcada solo una de ellas y agregando una tercera distinta
- **THEN** el sistema deja a la tarea con exactamente las 2 etiquetas resultantes de esa edición (la
  que se mantuvo + la nueva), quitando la asociación con la que se desmarcó

#### Scenario: Edición de tarea sin ninguna etiqueta seleccionada
- **WHEN** el usuario guarda la edición de una tarea que tenía etiquetas asociadas, dejando el
  picker sin ninguna seleccionada
- **THEN** el sistema elimina todas las asociaciones previas de esa tarea en la tabla puente
  tarea-etiqueta

### Requirement: Recuperación de la etiqueta al reabrir el modal de edición

Al abrir el modal de edición de una tarea que tiene una o más etiquetas asociadas, el sistema SHALL
precargar el picker de etiquetas con el nombre de TODAS las etiquetas ya asociadas a esa tarea.

#### Scenario: Reapertura del modal de edición con etiqueta previa
- **WHEN** el usuario abre el modal de edición de una tarea que tiene una etiqueta asociada
- **THEN** el picker de etiquetas del modal queda precargado con esa etiqueta marcada como
  seleccionada

#### Scenario: Reapertura del modal de edición con etiquetas previas
- **WHEN** el usuario abre el modal de edición de una tarea que tiene 2 etiquetas asociadas
- **THEN** el picker de etiquetas del modal queda precargado con ambas etiquetas marcadas como
  seleccionadas
