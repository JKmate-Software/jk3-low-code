## Purpose

Permite a los responsables de tickets del listado interno `abm/misTicketsInterno` ver, ordenar y
filtrar los tickets según la última agenda (evento de calendario, tabla `EVENTOS`) asociada a cada
uno, sin tener que abrir el detalle del ticket para saberlo.

## ADDED Requirements

### Requirement: Opciones del select "Ordenar por"
El select "Ordenar por" (`CONTROL_FORM_1704278`) del formulario `abm/misTicketsInterno` SHALL ofrecer
exactamente estas 4 opciones, en este orden: "Fecha creación más reciente", "Fecha creación más
antigua", "Agenda más reciente", "Agenda más antigua".

#### Scenario: Opciones visibles al abrir el select
- **WHEN** el usuario abre el desplegable `CONTROL_FORM_1704278`
- **THEN** ve las 4 opciones, en ese orden y con ese texto exacto

### Requirement: Orden del listado por fecha de creación
Elegir "Fecha creación más reciente"/"Fecha creación más antigua" SHALL ordenar el listado según
`D.FECHA_ORDEN` (fecha de la última actividad del ticket en `DET_RECLAMOS_CLIENTES`), igual que el
comportamiento ya existente antes de este change, resuelto en `PROC_GET_TICKETS_ADMIN_PORTAL`.

#### Scenario: Orden por fecha de creación más reciente primero
- **WHEN** el usuario selecciona "Fecha creación más reciente"
- **THEN** el listado se recarga ordenado por `D.FECHA_ORDEN` descendente

#### Scenario: Orden por fecha de creación más antigua primero
- **WHEN** el usuario selecciona "Fecha creación más antigua"
- **THEN** el listado se recarga ordenado por `D.FECHA_ORDEN` ascendente

### Requirement: Orden del listado por última agenda del ticket
Elegir "Agenda más reciente"/"Agenda más antigua" SHALL ordenar el listado según la fecha
(`FECHA_EVENTO`) de la última fila de `EVENTOS` para cada `COD_RECLAMO`, resuelto en
`PROC_GET_TICKETS_ADMIN_PORTAL` (no en el cliente). Los tickets sin ninguna fila en `EVENTOS` SHALL
ubicarse al final del listado, sin importar la dirección elegida.

#### Scenario: Orden por agenda más reciente primero
- **WHEN** el usuario selecciona "Agenda más reciente"
- **THEN** el listado se recarga ordenado por la `FECHA_EVENTO` de la última agenda de cada ticket,
  descendente, con los tickets sin agenda al final

#### Scenario: Orden por agenda más antigua primero
- **WHEN** el usuario selecciona "Agenda más antigua"
- **THEN** el listado se recarga ordenado por la `FECHA_EVENTO` de la última agenda de cada ticket,
  ascendente, con los tickets sin agenda al final

### Requirement: Columna AGENDA en la grilla del listado
La grilla `GRID_MISTICKETS` SHALL mostrar una columna nueva "AGENDA" con el evento/título
(`EVENTOS.EVENTO`) y la fecha+hora (`EVENTOS.FECHA_EVENTO`) de la última agenda de cada ticket, en un
layout de ícono a la izquierda y 2 líneas de texto a la derecha (título arriba, fecha completa con
hora abajo), con el menor ancho posible. Los tickets sin ninguna fila en `EVENTOS` SHALL mostrar el
texto "SIN ASIGNAR" con el mismo estilo (`text-primary`, azul) que usan las columnas
`PRIORIDAD`/`RESPONSABLE`/`CLIENTE`/`TIPO_SISTEMA` cuando no tienen valor, sin error.

#### Scenario: Ticket con agenda cargada
- **WHEN** un ticket tiene al menos una fila en `EVENTOS` con `COD_RECLAMO` igual al del ticket
- **THEN** la columna AGENDA de ese ticket muestra el ícono, el `EVENTO` y la `FECHA_EVENTO` (con hora)
  de la fila con mayor `FECHA_EVENTO` para ese ticket

#### Scenario: Ticket sin ninguna agenda cargada
- **WHEN** un ticket no tiene ninguna fila en `EVENTOS` con ese `COD_RECLAMO`
- **THEN** la columna AGENDA de ese ticket muestra "SIN ASIGNAR" en `text-primary` (azul), igual que
  las demás columnas sin valor, sin generar ningún error en la grilla

### Requirement: Filtro por fecha de agenda
El formulario SHALL ofrecer un filtro nuevo de tipo fecha ("Fecha de agenda") que, al completarse,
restringe el listado a tickets que tengan al menos una fila en `EVENTOS` cuya `FECHA_EVENTO` caiga en
el día seleccionado, resuelto en `PROC_GET_TICKETS_ADMIN_PORTAL`.

#### Scenario: Filtrar por un día con tickets agendados
- **WHEN** el usuario completa el filtro "Fecha de agenda" con una fecha que tiene tickets con
  `EVENTOS.FECHA_EVENTO` en ese día
- **THEN** el listado muestra únicamente esos tickets

#### Scenario: Filtrar por un día sin tickets agendados
- **WHEN** el usuario completa el filtro "Fecha de agenda" con una fecha sin ningún
  `EVENTOS.FECHA_EVENTO` de ningún ticket
- **THEN** el listado queda vacío, sin error
