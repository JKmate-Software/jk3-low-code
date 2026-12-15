# listado-agenda-tickets Specification

## Purpose

Permite a los responsables de tickets del listado interno `abm/misTicketsInterno` ver, ordenar y
filtrar los tickets según la última agenda (evento de calendario, tabla `EVENTOS`) asociada a cada
uno, sin tener que abrir el detalle del ticket para saberlo.

## Requirements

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
`PRIORIDAD`/`RESPONSABLE`/`CLIENTE`/`TIPO_SISTEMA` cuando no tienen valor, sin error. Cuando el fondo
de la fila (ver `misTicketsInterno/fila-presupuesto-pendiente`) hace que ese azul no mantenga
contraste legible contra ese fondo, el texto "SIN ASIGNAR" de la columna AGENDA SHALL mostrarse con
una variante de color en hex definida para ese fondo puntual, documentada en comentario.

#### Scenario: Ticket con agenda cargada
- **WHEN** un ticket tiene al menos una fila en `EVENTOS` con `COD_RECLAMO` igual al del ticket
- **THEN** la columna AGENDA de ese ticket muestra el ícono, el `EVENTO` y la `FECHA_EVENTO` (con hora)
  de la fila con mayor `FECHA_EVENTO` para ese ticket

#### Scenario: Ticket sin ninguna agenda cargada
- **WHEN** un ticket no tiene ninguna fila en `EVENTOS` con ese `COD_RECLAMO`
- **THEN** la columna AGENDA de ese ticket muestra "SIN ASIGNAR" en `text-primary` (azul), igual que
  las demás columnas sin valor, sin generar ningún error en la grilla

#### Scenario: "SIN ASIGNAR" de AGENDA sobre un fondo con bajo contraste recibe variante
- **WHEN** un ticket no tiene ninguna fila en `EVENTOS` y la fila cae sobre un fondo donde el azul
  `text-primary` no mantiene contraste legible
- **THEN** la columna AGENDA muestra "SIN ASIGNAR" con la variante de color en hex definida para ese
  fondo, en vez del azul fijo

### Requirement: Color del texto de la agenda según vencimiento
En la columna AGENDA de `GRID_MISTICKETS` (`CONTROL_GRID_17042216_12`), modo normal (sin
`chk_modo_reducido`), el texto de la agenda (título `EVENTOS.EVENTO` y fecha `EVENTOS.FECHA_EVENTO`)
SHALL colorearse en verde si la agenda está a fecha (`FECHA_EVENTO` no vencida respecto al momento
actual del navegador) o en rojo si está vencida (`FECHA_EVENTO` en el pasado). Este es el único
criterio de color base del texto — reemplaza cualquier coloreado anterior basado en si la agenda
pertenece o no al usuario actual. Cuando el fondo de la fila (ver
`misTicketsInterno/fila-presupuesto-pendiente`) hace que ese verde o ese rojo no mantengan contraste
legible contra ese fondo (en particular el rojo de vencida sobre el fondo naranja combinado), el
texto de la agenda SHALL mostrarse con una variante de color en hex definida para ese fondo puntual,
documentada en comentario.

#### Scenario: Agenda a fecha se muestra en verde
- **WHEN** un ticket tiene una agenda cuya `FECHA_EVENTO` todavía no pasó
- **THEN** el título y la fecha de esa agenda se muestran en verde

#### Scenario: Agenda vencida se muestra en rojo
- **WHEN** un ticket tiene una agenda cuya `FECHA_EVENTO` ya pasó
- **THEN** el título y la fecha de esa agenda se muestran en rojo

#### Scenario: Ticket sin agenda no se ve afectado
- **WHEN** un ticket no tiene ninguna fila en `EVENTOS`
- **THEN** la columna AGENDA sigue mostrando "SIN ASIGNAR" en `text-primary` (azul), sin aplicar
  color verde/rojo

#### Scenario: Agenda vencida sobre fondo naranja combinado recibe variante si hace falta
- **WHEN** una agenda vencida (texto rojo) cae en una fila con fondo naranja combinado y ese rojo no
  mantiene contraste legible sobre el naranja
- **THEN** el texto de la agenda se muestra con la variante de color en hex definida para el fondo
  naranja, en vez del rojo fijo

### Requirement: Dot de pertenencia al usuario actual sobre el ícono de agenda
En modo normal, el ícono `icon-calendar` que antecede al texto de la agenda SHALL llevar
superpuesto, arriba a la derecha, un dot/badge de notificación que indica si esa agenda pertenece al
usuario actual (`AGENDA_COD_USUARIO === _usuario.COD_USUARIO`):
- Azul, con tooltip indicando que la agenda es del usuario actual, si la agenda es del usuario
  actual y no vence hoy.
- Morado, con tooltip indicando que la agenda es del usuario actual y vence hoy, si la agenda es del
  usuario actual y además vence hoy.
- Sin dot, si la agenda no pertenece al usuario actual.

El ícono `icon-calendar` en sí no cambia de apariencia por este requirement — solo gana el dot
superpuesto. Cuando el fondo de la fila (ver `misTicketsInterno/fila-presupuesto-pendiente`) hace que
el azul o el morado del dot no mantengan contraste legible contra ese fondo, el dot SHALL mostrarse
con una variante de color en hex definida para ese fondo puntual, documentada en comentario.

#### Scenario: Agenda del usuario actual que no vence hoy
- **WHEN** una fila tiene una agenda con `AGENDA_COD_USUARIO` igual al usuario actual y
  `AGENDA_FECHA` no es hoy
- **THEN** el ícono de calendario muestra un dot azul, y al pasar el cursor por encima un tooltip
  indica que la agenda es del usuario actual

#### Scenario: Agenda del usuario actual que vence hoy
- **WHEN** una fila tiene una agenda con `AGENDA_COD_USUARIO` igual al usuario actual y
  `AGENDA_FECHA` es hoy
- **THEN** el ícono de calendario muestra un dot morado, y al pasar el cursor por encima un tooltip
  indica que la agenda es del usuario actual y vence hoy

#### Scenario: Agenda de otro usuario
- **WHEN** una fila tiene una agenda con `AGENDA_COD_USUARIO` distinto del usuario actual
- **THEN** el ícono de calendario no muestra ningún dot

#### Scenario: Dot sobre un fondo con bajo contraste recibe variante
- **WHEN** el dot azul o morado de pertenencia cae en una fila cuyo fondo hace que ese color no
  mantenga contraste legible
- **THEN** el dot se muestra con la variante de color en hex definida para ese fondo, en vez del
  color fijo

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
