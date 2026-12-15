# marcado-visto-individual-y-grupal Specification

## Purpose

Define cómo se marca como vista una notificación individual o un grupo completo desde
`abm/notificaciones`, sin necesidad de entrar al ticket.

## Requirements

### Requirement: Marcado individual desde el detalle expandible
Cada notificación individual listada dentro del detalle expandible de una fila agrupada SHALL tener
su propio botón (un tilde) para marcarla como vista, visible solo mientras no esté vista. Al hacer
click, el formulario SHALL invocar `PROC_MARCAR_VISTA_NOTIF_TICKET` con `P_COD_NOTIF_MENSAJE_TICKET`
igual al `COD_NOTIF_MENSAJE_TICKET` de esa notificación puntual, y SHALL refrescar la grilla para
reflejar el nuevo estado sin afectar al resto de las notificaciones del grupo.

#### Scenario: Marcar una notificación individual del grupo
- **WHEN** el usuario hace click en el tilde de marcar visto de una notificación con
  `COD_NOTIF_MENSAJE_TICKET = 789` dentro del detalle del ticket #456
- **THEN** se invoca `PROC_MARCAR_VISTA_NOTIF_TICKET` con `P_COD_NOTIF_MENSAJE_TICKET = 789`, y esa
  notificación puntual pasa a vista sin afectar las demás del mismo grupo

#### Scenario: Notificación ya vista no muestra el tilde
- **WHEN** una notificación individual del detalle ya está vista
- **THEN** el tilde de marcar visto no se muestra para esa notificación

### Requirement: Marcado grupal desde la columna "Visto" de la fila principal
La grilla SHALL tener una columna "Visto" en la fila principal, con un tilde para marcar como visto
el grupo completo de un solo click, visible solo mientras no esté totalmente visto. Al activarla
sobre una fila agrupada, el formulario SHALL marcar como vistas TODAS las notificaciones
individuales que pertenecen a ese grupo (mismo `COD_RECLAMO` + `TIPO_NOTIF`) en una sola llamada de
webservice -- nunca invocando `PROC_MARCAR_VISTA_NOTIF_TICKET` en loop, uno por notificación
(prohibido por la convención de llamadas en bloque de `jk3-javascript-conventions`). Sobre una fila
sin agrupar (una sola notificación), la misma columna SHALL marcar esa notificación puntual.

#### Scenario: Marcar como visto un grupo completo
- **WHEN** el usuario activa el tilde de la columna "Visto" de la fila agrupada del ticket #456 (3
  notificaciones, todas de `TIPO_NOTIF` "mensaje nuevo")
- **THEN** las 3 notificaciones del grupo quedan marcadas como vistas en una sola llamada de
  webservice, y la fila se repinta como vista

#### Scenario: Marcar como visto una fila sin agrupar
- **WHEN** el usuario activa el tilde de la columna "Visto" de una fila que representa una única
  notificación
- **THEN** esa notificación puntual queda marcada como vista

#### Scenario: Fila ya totalmente vista no muestra el tilde
- **WHEN** todas las notificaciones de una fila (agrupada o no) ya están vistas
- **THEN** la columna "Visto" de esa fila no muestra el tilde
