## ADDED Requirements

### Requirement: Color del texto de la agenda según vencimiento
En la columna AGENDA de `GRID_MISTICKETS` (`CONTROL_GRID_17042216_12`), modo normal (sin
`chk_modo_reducido`), el texto de la agenda (título `EVENTOS.EVENTO` y fecha `EVENTOS.FECHA_EVENTO`)
SHALL colorearse en verde si la agenda está a fecha (`FECHA_EVENTO` no vencida respecto al momento
actual del navegador) o en rojo si está vencida (`FECHA_EVENTO` en el pasado). Este es el único
criterio de color del texto — reemplaza cualquier coloreado anterior basado en si la agenda
pertenece o no al usuario actual.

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
superpuesto.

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
