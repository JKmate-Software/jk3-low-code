## ADDED Requirements

### Requirement: Sincronización visual de los badges al clickearlos
Al clickear el badge "Mis tareas" (`CONTROL_FORM_17042398`) o el badge "Todo el equipo"
(`CONTROL_FORM_17042400`) en el panel `COLLAPSE_FILTROS`, el sistema SHALL marcar visualmente como
activo el badge clickeado y SHALL desmarcar el otro badge, además del comportamiento de filtrado ya
existente (actualizar `codDesarrolladorFiltro`, la URL y recargar el tablero).

#### Scenario: Click en "Mis tareas"
- **WHEN** el usuario admin clickea el badge "Mis tareas" (`CONTROL_FORM_17042398`) en
  `170421183-FORM_ONLOAD.js`
- **THEN** `CONTROL_FORM_17042398` queda marcado visualmente como activo y `CONTROL_FORM_17042400`
  queda desmarcado

#### Scenario: Click en "Todo el equipo"
- **WHEN** el usuario admin clickea el badge "Todo el equipo" (`CONTROL_FORM_17042400`) en
  `170421183-FORM_ONLOAD.js`
- **THEN** `CONTROL_FORM_17042400` queda marcado visualmente como activo y `CONTROL_FORM_17042398`
  queda desmarcado

### Requirement: Sincronización visual de los badges al aplicar el filtro por select/Buscar
Al aplicar el filtro de desarrollador mediante el control `CONTROL_FORM_17042370` y el botón
"Buscar" (`170421183-170422529-BTN_BUSCAR_FILTROS_CLICK.js`), el sistema SHALL actualizar el estado
visual de los badges `CONTROL_FORM_17042398` ("Mis tareas") y `CONTROL_FORM_17042400` ("Todo el
equipo") según el valor resultante de `codDesarrolladorFiltro` comparado contra `codDesarrollador`
(el desarrollador de la sesión), sin alterar qué desarrollador queda filtrado ni los datos que trae
el tablero.

#### Scenario: Filtro aplicado con el propio desarrollador seleccionado
- **WHEN** el usuario admin selecciona su propio desarrollador en `CONTROL_FORM_17042370` y presiona
  "Buscar", de forma que `codDesarrolladorFiltro === codDesarrollador`
- **THEN** `CONTROL_FORM_17042398` ("Mis tareas") queda marcado visualmente como activo y
  `CONTROL_FORM_17042400` ("Todo el equipo") queda desmarcado

#### Scenario: Filtro aplicado sin desarrollador seleccionado
- **WHEN** el usuario admin deja `CONTROL_FORM_17042370` vacío y presiona "Buscar", de forma que
  `codDesarrolladorFiltro === undefined`
- **THEN** `CONTROL_FORM_17042400` ("Todo el equipo") queda marcado visualmente como activo y
  `CONTROL_FORM_17042398` ("Mis tareas") queda desmarcado

#### Scenario: Filtro aplicado con un desarrollador distinto al propio
- **WHEN** el usuario admin selecciona en `CONTROL_FORM_17042370` un desarrollador distinto al de su
  sesión y presiona "Buscar"
- **THEN** ni `CONTROL_FORM_17042398` ("Mis tareas") ni `CONTROL_FORM_17042400` ("Todo el equipo")
  quedan marcados visualmente como activos

#### Scenario: Carga inicial con filtro restaurado desde la URL
- **WHEN** el formulario `abm/misTareas` se carga con un filtro de desarrollador persistido en la
  URL (bloque de restauración de `170421183-FORM_ONLOAD.js`, líneas 118-140)
- **THEN** el sistema aplica al badge correspondiente (`CONTROL_FORM_17042398` o
  `CONTROL_FORM_17042400`, o ninguno si el desarrollador restaurado es un tercero) el mismo estado
  visual que resultaría de aplicar ese mismo filtro manualmente, sin requerir interacción del
  usuario
