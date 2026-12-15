## Purpose

Permite asociar una etiqueta personal ya existente del usuario a una tarea puntual de
`abm/misTareas`, seleccionándola desde el modal de agregar/editar tarea y persistiendo esa
asociación para que se recupere al reabrir el modal de edición.

## ADDED Requirements

### Requirement: Selector de etiqueta en el modal de tarea

El modal de agregar/editar tarea de `abm/misTareas` SHALL incluir un picker de selección única
(input de búsqueda que abre un modal con una grilla) que liste las etiquetas personales del
usuario autenticado, obtenidas vía `PROC_LIST_ETIQUETAS_PERSONALES` y cargadas una sola vez al
abrir el formulario, y permita elegir como máximo una.

> Nota de implementación: el diseño original proponía un control SELECT con autocompletado/ajax
> (`DATASET` parametrizado con `@P_COD_USUARIO` contra el procedure). Se descartó porque el motor
> de JK3 no soporta un parámetro `@` dentro de una llamada a stored procedure en el `DATASET` de un
> SELECT AJAX (confirmado: el único precedente real en la plataforma, `cboCalendario`, usa `@param`
> en una cláusula WHERE sobre una tabla plana, no dentro de un procedure call). Se reemplazó por el
> mismo patrón de picker de modal + grilla ya usado en este formulario para asignar un ticket
> (`txtAsignarTicket`/`grillaAsigTickets`).

#### Scenario: Apertura del picker de etiqueta
- **WHEN** el usuario toca el input de etiqueta del modal de agregar/editar tarea
- **THEN** el sistema abre un modal con una grilla de selección que lista las etiquetas personales
  del usuario autenticado

### Requirement: Máximo una etiqueta por tarea

El sistema SHALL permitir que una tarea tenga como máximo una etiqueta asociada (0 o 1). El picker
SHALL ser de selección única, sin permitir elegir más de una etiqueta a la vez.

#### Scenario: Selección de una etiqueta
- **WHEN** el usuario elige una fila de etiqueta en la grilla del picker
- **THEN** el sistema deja esa etiqueta como la única seleccionada (el input queda con su nombre),
  reemplazando cualquier selección anterior en el mismo modal, y cierra el modal del picker

### Requirement: Persistencia de la etiqueta asociada a la tarea

Al guardar el alta o la edición de una tarea (`ASIGNACION_JK3`) con una etiqueta seleccionada, el
sistema SHALL persistir `COD_ETIQUETAS_PERSONALES` en el registro de esa tarea mediante el
procedure existente de alta/edición de tarea (extendido con un parámetro nullable
`P_COD_ETIQUETAS_PERSONALES`). Al editar una tarea, la nueva selección (incluida "ninguna") SHALL
reemplazar completamente la etiqueta previa de esa tarea.

#### Scenario: Alta de tarea con etiqueta
- **WHEN** el usuario guarda el alta de una tarea nueva con una etiqueta seleccionada
- **THEN** el sistema persiste `COD_ETIQUETAS_PERSONALES` en el registro de la tarea recién creada

#### Scenario: Edición de tarea reemplaza la etiqueta asociada
- **WHEN** el usuario guarda la edición de una tarea que ya tenía una etiqueta asociada, eligiendo
  una etiqueta distinta o ninguna
- **THEN** el sistema reemplaza `COD_ETIQUETAS_PERSONALES` en el registro de la tarea por el nuevo
  valor (o `NULL` si no eligió ninguna)

### Requirement: Recuperación de la etiqueta al reabrir el modal de edición

Al abrir el modal de edición de una tarea que tiene una etiqueta asociada, el sistema SHALL
precargar el input del picker de etiqueta con el nombre de la etiqueta ya asociada a esa tarea.

#### Scenario: Reapertura del modal de edición con etiqueta previa
- **WHEN** el usuario abre el modal de edición de una tarea que tiene una etiqueta asociada en
  `COD_ETIQUETAS_PERSONALES`
- **THEN** el input de etiqueta del modal queda precargado con el nombre de esa etiqueta
