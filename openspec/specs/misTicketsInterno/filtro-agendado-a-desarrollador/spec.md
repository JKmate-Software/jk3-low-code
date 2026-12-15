# filtro-agendado-a-desarrollador Specification

## Purpose

Permite acotar el listado interno de tickets (`abm/misTicketsInterno`) a los tickets que tienen al
menos una agenda (histórica, no solo la última) asignada a un desarrollador puntual.

## Requirements

### Requirement: Filtro "Agendado a" por desarrollador
El formulario `abm/misTicketsInterno` SHALL ofrecer un control de filtro "Agendado a" que permite
seleccionar un único desarrollador (SELECT AJAX sobre `PROC_GET_USUARIOS_CREAR`, mismo
comportamiento de búsqueda que el filtro "Responsable" existente), ubicado en el contenedor de
filtros `17042357`.

#### Scenario: Selector de desarrolladores con búsqueda
- **WHEN** el usuario abre el control "Agendado a" y escribe parte de un nombre
- **THEN** el control ofrece coincidencias de `PROC_GET_USUARIOS_CREAR` filtradas por ese texto,
  igual que el control "Responsable"

### Requirement: Filtrado por cualquier agenda del ticket
El procedure `PROC_GET_TICKETS_ADMIN_PORTAL` SHALL aceptar un parámetro de entrada opcional
`P_AGENDADO_A` (default `NULL`). Cuando viene informado, el resultado SHALL incluir únicamente
tickets (`RECLAMOS`) que tienen AL MENOS UNA fila en `EVENTOS` (relacionada vía
`EVENTOS.EVENTO = R.COD_RECLAMO`) cuya agenda (`EVENTOS.COD_AGENDA -> AGENDA_EVENTOS`) pertenece a
ese desarrollador (`AGENDA_EVENTOS.COD_USUARIO = :P_AGENDADO_A`) — sin limitarse a la última agenda
del ticket.

#### Scenario: Ticket con agenda histórica de otro desarrollador y agenda actual propia
- **WHEN** un ticket tiene dos filas en `EVENTOS` con agendas de distintos desarrolladores (una
  histórica y otra vigente) y se filtra por `P_AGENDADO_A` = el desarrollador de la agenda histórica
- **THEN** el ticket aparece en el resultado, aunque su última agenda pertenezca a otro desarrollador

#### Scenario: Sin filtro seleccionado
- **WHEN** `P_AGENDADO_A` no se informa (`NULL`)
- **THEN** el resultado del procedure no cambia respecto del comportamiento actual

#### Scenario: Desarrollador sin ninguna agenda en el ticket
- **WHEN** se filtra por un desarrollador que no tiene ninguna fila en `EVENTOS`/`AGENDA_EVENTOS`
  asociada a ningún ticket
- **THEN** el listado resultante queda vacío

### Requirement: Integración con el mecanismo de filtros existente
El filtro "Agendado a" SHALL integrarse con el mecanismo de filtros ya existente del formulario:
persistencia en la URL, `filtrosActivos`, el contador de filtros activos y el botón "Limpiar
filtros".

#### Scenario: Persistencia en URL
- **WHEN** se carga `abm/misTicketsInterno` con el parámetro del filtro "Agendado a" presente en la
  URL
- **THEN** el control queda preseleccionado con ese desarrollador y el listado se filtra en
  consecuencia

#### Scenario: Contador de filtros activos
- **WHEN** el usuario selecciona un desarrollador en "Agendado a"
- **THEN** el badge de filtros activos incrementa en 1

#### Scenario: Limpiar filtros
- **WHEN** el usuario hace clic en "Limpiar filtros" con "Agendado a" seleccionado
- **THEN** el control "Agendado a" se resetea, se quita de `filtrosActivos`, se quita de la URL y el
  listado vuelve a mostrar los tickets sin ese filtro
