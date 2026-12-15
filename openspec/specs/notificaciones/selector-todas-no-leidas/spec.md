# selector-todas-no-leidas Specification

## Purpose

Permite al usuario de `abm/notificaciones` acotar la grilla a solo lo no leído mediante un selector
de vista "Todas"/"No leídas" debajo del título, reutilizando server-side el parámetro
`P_INCLUIR_VISTAS` que `PROC_LIST_NOTIF_MSJ_TICKET` ya acepta.

## Requirements

### Requirement: Selector de vista "Todas"/"No leídas" debajo del título
`abm/notificaciones` SHALL mostrar, debajo del título del formulario, un selector de vista con dos
opciones -- "Todas" y "No leídas" -- con la misma estructura y clases que `.selector-mostrar-grupo` /
`.selector-mostrar-btn` ya usa `misTicketsInterno` (contenedor con fondo gris, botones donde el
vigente lleva la clase `active`).

#### Scenario: Render inicial del selector
- **WHEN** `abm/notificaciones` termina de cargar
- **THEN** el selector se muestra debajo del título con las opciones "Todas" y "No leídas", cada una
  como un `.selector-mostrar-btn` dentro de un `.selector-mostrar-grupo`

### Requirement: "Todas" es la opción por defecto
Al cargar el formulario, el selector SHALL mostrar "Todas" como opción activa (clase `active`), y la
grilla SHALL traer tanto notificaciones vistas como no vistas, igual que el comportamiento previo a
este change.

#### Scenario: Carga inicial sin interacción del usuario
- **WHEN** el usuario abre `abm/notificaciones` por primera vez en la sesión
- **THEN** "Todas" aparece marcada como activa y la grilla incluye notificaciones vistas y no vistas

### Requirement: Cambiar de opción recarga la grilla vía webservice, no es un filtro client-side
Al hacer click en la opción no activa del selector, el formulario SHALL marcar esa opción como
activa (clase `active`) y SHALL volver a invocar `PROC_LIST_NOTIF_MSJ_TICKET` vía
`notifCargarGrilla`/`notifArmarParametrosDestino`, enviando `P_INCLUIR_VISTAS = 1` para "Todas" o
`P_INCLUIR_VISTAS = 0` para "No leídas", respetando además los filtros vigentes del panel de filtros
(`notificaciones/panel-filtros`). El cambio de vista SHALL NOT ocultar/mostrar filas ya cargadas en
el cliente sin volver a llamar al webservice.

#### Scenario: Click en "No leídas"
- **WHEN** el usuario hace click en la opción "No leídas" estando "Todas" activa
- **THEN** "No leídas" pasa a estar activa, se invoca de nuevo `PROC_LIST_NOTIF_MSJ_TICKET` con
  `P_INCLUIR_VISTAS = 0`, y la grilla se recarga mostrando solo notificaciones con `VISTA = 0`

#### Scenario: Volver a "Todas" después de "No leídas"
- **WHEN** el usuario, con "No leídas" activa, hace click en "Todas"
- **THEN** "Todas" pasa a estar activa, se invoca de nuevo `PROC_LIST_NOTIF_MSJ_TICKET` con
  `P_INCLUIR_VISTAS = 1`, y la grilla vuelve a mostrar notificaciones vistas y no vistas

#### Scenario: Cambio de vista respeta los filtros del panel ya aplicados
- **WHEN** el usuario tiene aplicado un filtro de tipo de notificación vía `panel-filtros` y hace
  click en "No leídas"
- **THEN** la grilla se recarga combinando `P_INCLUIR_VISTAS = 0` con el filtro de tipo ya vigente,
  sin perderlo
