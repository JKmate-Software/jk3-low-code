# solapas-vista Specification

## Purpose

Agrega un control de solapas sobre las cards de `abm/misTicketsInterno` que separa la vista de
"Bandejas del equipo" (existente) de la vista "Mis pendientes" (nueva), como contenedor visual único
para ambas, sin alterar la lógica interna de ninguna de las dos.

## Requirements

### Requirement: Control de solapas con dos opciones
`abm/misTicketsInterno` SHALL mostrar, sobre el contenedor de cards, un control de solapas
(`#selector-solapas-vista`) con dos opciones excluyentes: "Bandejas del equipo" y "Mis pendientes".
Seleccionar una solapa SHALL mostrar únicamente el contenedor de cards correspondiente
(`#contenedor-bandejas-trabajo` para "Bandejas del equipo", `#contenedor-mis-pendientes` para "Mis
pendientes", ver `mis_tickets_interno/mis-pendientes`).

#### Scenario: Cambiar de solapa alterna el contenedor visible
- **WHEN** el operador hace click en la solapa "Mis pendientes" estando en "Bandejas del equipo"
- **THEN** `#contenedor-bandejas-trabajo` se oculta y `#contenedor-mis-pendientes` se muestra

### Requirement: Solapa por defecto y persistencia por usuario
`abm/misTicketsInterno` SHALL abrir por defecto en la solapa "Bandejas del equipo" la primera vez que
un usuario entra a la pantalla. En cargas posteriores del mismo usuario, SHALL recordar la última
solapa elegida mediante `localStorage` con una clave que incluye `_usuario.COD_USUARIO` (ej.
`mis-tickets-interno:solapa:<COD_USUARIO>`), sin depender de ningún estado server-side nuevo.

#### Scenario: Primera carga sin preferencia guardada
- **WHEN** un usuario abre `abm/misTicketsInterno` y no existe ninguna clave
  `mis-tickets-interno:solapa:<COD_USUARIO>` en `localStorage`
- **THEN** la pantalla carga con la solapa "Bandejas del equipo" activa

#### Scenario: Carga posterior respeta la última solapa elegida
- **WHEN** un usuario eligió "Mis pendientes" en una sesión anterior y vuelve a abrir
  `abm/misTicketsInterno`
- **THEN** la pantalla carga con la solapa "Mis pendientes" activa, sin que el usuario tenga que
  volver a seleccionarla

### Requirement: Cambiar de solapa limpia la card seleccionada
Cambiar de solapa SHALL limpiar cualquier card seleccionada (filtro de grilla activo por click en una
card) de la solapa que se abandona, sin afectar el estado de selección de la otra solapa. La selección
de "Bandejas del equipo" (`bandejaActiva`) y la de "Mis pendientes" (`bandejaMiaActiva`, ver
`mis_tickets_interno/mis-pendientes`) SHALL ser estados independientes.

#### Scenario: Cambiar de solapa con una card de equipo seleccionada
- **WHEN** el operador tiene la card "En gestión" de "Bandejas del equipo" seleccionada (grilla
  filtrada a esa bandeja) y cambia a la solapa "Mis pendientes"
- **THEN** la card "En gestión" de "Bandejas del equipo" queda deseleccionada y la grilla de "Mis
  pendientes" no respeta ningún filtro de card al mostrarse
- **WHEN** el operador vuelve a la solapa "Bandejas del equipo"
- **THEN** ninguna card de bandeja queda seleccionada (el cambio de solapa limpió esa selección, no la
  conserva)

### Requirement: Texto de contexto por solapa
Junto al control de solapas, `abm/misTicketsInterno` SHALL mostrar una línea de texto chico que cambia
según la solapa activa: "Trabajo de Atención, todo el equipo" para "Bandejas del equipo", y "Mostrando
lo asignado a `<nombre del usuario logueado>`" para "Mis pendientes".

#### Scenario: Texto de contexto en Mis pendientes
- **WHEN** el operador "Juan Pérez" activa la solapa "Mis pendientes"
- **THEN** el texto de contexto muestra "Mostrando lo asignado a Juan Pérez"
