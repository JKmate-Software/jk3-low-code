## MODIFIED Requirements

### Requirement: Selector de etiqueta en el modal de tarea

El modal de agregar/editar tarea de `abm/misTareas` SHALL incluir un picker de selección MÚLTIPLE
(input de búsqueda que abre un modal con una grilla) que liste el catálogo GLOBAL de etiquetas
(ya no filtrado por `COD_USUARIO`), obtenidas vía `PROC_LIST_ETIQUETAS_TAREAS` (recreado desde
`PROC_LIST_ETIQUETAS_PERSONALES` para sacar "PERSONAL" del nombre ahora que el catálogo es global) y
cargadas al abrir `#modal-agregar-tarea` (tanto en alta como en edición de tarea), de forma que la
grilla del submodal de selección ya quede precargada antes de que el usuario toque la lupa
(`btnbuscar`), evitando el parpadeo de recargarla en ese momento. El picker permite elegir cero,
una o varias etiquetas.

> Nota de implementación: el diseño original proponía un control SELECT con autocompletado/ajax
> (`DATASET` parametrizado con `@P_COD_USUARIO` contra el procedure). Se descartó porque el motor
> de JK3 no soporta un parámetro `@` dentro de una llamada a stored procedure en el `DATASET` de un
> SELECT AJAX (confirmado: el único precedente real en la plataforma, `cboCalendario`, usa `@param`
> en una cláusula WHERE sobre una tabla plana, no dentro de un procedure call). Se reemplazó por el
> mismo patrón de picker de modal + grilla ya usado en este formulario para asignar un ticket
> (`txtAsignarTicket`/`grillaAsigTickets`), extendido a selección múltiple.

#### Scenario: Apertura del modal de tarea precarga la grilla del picker
- **WHEN** el usuario abre `#modal-agregar-tarea` (alta o edición de tarea)
- **THEN** el sistema carga la grilla de selección de etiquetas de `#modal-select-etiqueta` con el
  catálogo global de etiquetas, antes de que el usuario toque `btnbuscar`

#### Scenario: Apertura del picker de etiqueta no recarga la grilla
- **WHEN** el usuario toca el input de etiqueta (`btnbuscar`) del modal de agregar/editar tarea, ya
  con `#modal-agregar-tarea` abierto
- **THEN** el sistema abre `#modal-select-etiqueta` mostrando la grilla ya precargada, sin volver a
  solicitar los datos
