## MODIFIED Requirements

### Requirement: Texto de la notificación compuesto por tipo, con link al ticket
Cada fila SHALL mostrar un texto compuesto según su `TIPO_NOTIF`, siguiendo el mismo criterio de
armado que `cargarListadoDropdownCampana` de la campanita: tipo 1 ("mensaje nuevo") agrupado
("Tenés N mensajes nuevos en el ticket") o individual ("Mensaje nuevo de &lt;remitente&gt; en el
ticket"); tipo 2 ("cambio de estado", "El ticket cambió de estado a &lt;estado&gt;"); tipo 7
("cambio de estado/Accion del asignado") con el texto que corresponda según los campos presentes en
la notificación más reciente del grupo -- solo `ESTADO_NUEVO`: "El ticket cambió de estado a
&lt;ESTADO_NUEVO&gt;"; solo `ACCION_NUEVA`: "La próxima acción en el ticket es &lt;ACCION_NUEVA&gt;";
ambos: "El ticket cambió de estado a &lt;ESTADO_NUEVO&gt; y su próxima acción es
&lt;ACCION_NUEVA&gt;" -- anteponiendo "Tenés N novedades en el ticket:" cuando el grupo tiene más de
una notificación; los tipos "Ticket asignado" y "Evento de ticket agendado" SHALL parsear
`ESTADO_NUEVO` (formato fijo "&lt;nombre&gt; te asignó/te agendó el ticket #&lt;cod&gt;" armado en el
SP) para mostrar el nombre de quien ejecutó la acción en negrita y el ticket como link, igual
criterio visual que el resto de los tipos (si el texto no matchea ese formato, se muestra
`ESTADO_NUEVO` tal cual sin romper); cualquier otro tipo con la descripción de su catálogo
(`DESCRIPCION_TIPO_NOTIF`, con color verde/rojo para "Presupuesto aprobado"/"Presupuesto rechazado")
seguida de "en el ticket". La mención al ticket dentro de ese texto SHALL ser un link al ticket (ver
Requirement siguiente).

Para los tipos 1 (mensaje nuevo), 5 (ticket asignado) y 6 (evento de ticket agendado), el
agrupamiento por ticket SHALL separar las notificaciones según `VISTA`: un grupo con las no vistas
(`VISTA = 0`) y, si existen, otro grupo distinto con las vistas (`VISTA = 1`) del mismo ticket --
nunca un solo grupo mezclado (evita que una novedad no vista quede tapada/mezclada detrás de una
más vieja ya vista, o viceversa). Cada grupo separado es su propia fila de grilla, con su propio
detalle expandible (ver "La mención al ticket..." más abajo) mostrando solo las notificaciones de
ESE grupo. El resto de los `TIPO_NOTIF` (2 y 7, genéricos) sigue agrupando solo por ticket+tipo, sin
separar por `VISTA`.

Para tipo 1 puntualmente: el grupo de no vistas usa el formato ya existente ("Tenés N mensajes
nuevos en el ticket"); el grupo de vistas usa el formato nuevo ("Tenés M mensajes vistos en el
ticket"). `N`/`M` SHALL ser la cantidad de notificaciones de ESE grupo ya separado por `VISTA`
(nunca del ticket+tipo sin separar), calculada por `PROC_LIST_NOTIF_MSJ_TICKET` -- el cliente no
cuenta ni filtra por `VISTA` para armar el texto. El criterio de "fila agrupada vs. individual" para
elegir el formato de texto (grupal con contador vs. individual con nombre del remitente) sigue
siendo el tamaño de CADA grupo ya separado por `VISTA` (`> 1` notificaciones en ese grupo puntual),
no el total del ticket+tipo sin separar.

Para tipo 5/6 puntualmente: cada grupo separado (vistas / no vistas) usa el mismo formato ya
existente (nombre de quien asignó/agendó en negrita + ticket como link, parseado de `ESTADO_NUEVO`
de la notificación más reciente de ESE grupo) -- sin contador nuevo, la separación solo decide QUÉ
notificación de cada estado se muestra como representativa del grupo.

#### Scenario: Grupo de mensajes nuevos
- **WHEN** una fila agrupa 4 notificaciones de tipo "mensaje nuevo" del ticket #456, las 4 con
  `VISTA = 0`
- **THEN** el texto de la fila es "Tenés 4 mensajes nuevos en el ticket #456" (con el ticket como
  link)

#### Scenario: Grupo con notificaciones vistas y no vistas mezcladas
- **WHEN** el ticket #456 tiene 14 notificaciones de tipo "mensaje nuevo", de las cuales 13 tienen
  `VISTA = 1` y 1 tiene `VISTA = 0`
- **THEN** la grilla muestra DOS filas para ese ticket: "Tenés 1 mensajes nuevos en el ticket #456"
  (con las 13 vistas) y "Tenés 13 mensajes vistos en el ticket #456" -- nunca una sola fila con
  "Tenés 14 mensajes nuevos"

#### Scenario: Grupo con varias no vistas y algunas vistas
- **WHEN** el ticket #456 tiene 5 notificaciones de tipo "mensaje nuevo", de las cuales 2 tienen
  `VISTA = 1` y 3 tienen `VISTA = 0`
- **THEN** la grilla muestra dos filas: "Tenés 3 mensajes nuevos en el ticket #456" y "Tenés 2
  mensajes vistos en el ticket #456"

#### Scenario: Grupo completamente visto
- **WHEN** el ticket #456 tiene 4 notificaciones de tipo "mensaje nuevo", todas con `VISTA = 1`
- **THEN** la grilla muestra una sola fila: "Tenés 4 mensajes vistos en el ticket #456" (nunca
  "Tenés 0 mensajes nuevos")

#### Scenario: Notificación individual de cambio de estado
- **WHEN** una fila representa una única notificación de tipo "cambio de estado" a "Resuelto" del
  ticket #789
- **THEN** el texto de la fila es "El ticket #789 cambió de estado a Resuelto" (con el ticket como
  link)

#### Scenario: Notificación de "Evento de ticket agendado" muestra el texto personalizado
- **WHEN** una fila representa una notificación de tipo "Evento de ticket agendado" con
  `ESTADO_NUEVO = "Bautista Rodriguez te agendó el ticket #1234"`
- **THEN** el texto de la fila es "Bautista Rodriguez te agendó el ticket #1234" (con "Bautista
  Rodriguez" en negrita y el ticket como link), sin la descripción genérica de catálogo

#### Scenario: Ticket con asignaciones vistas y no vistas mezcladas
- **WHEN** el ticket #1234 tiene dos notificaciones de tipo "Ticket asignado": una más vieja con
  `VISTA = 1` ("Juan Perez te asignó el ticket #1234") y una más reciente con `VISTA = 0` ("Ana
  Gomez te asignó el ticket #1234")
- **THEN** la grilla muestra DOS filas para ese ticket: una con "Ana Gomez te asignó el ticket
  #1234" (grupo no visto) y otra con "Juan Perez te asignó el ticket #1234" (grupo visto) -- nunca
  una sola fila que tape la asignación vieja detrás de la nueva (o viceversa)

#### Scenario: Notificación de cambio de estado/Accion del asignado, variante unificada
- **WHEN** una fila agrupa 2 notificaciones `TIPO_NOTIF = 7` del ticket #456 cuya más reciente trae
  `ESTADO_NUEVO = "En proceso"` y `ACCION_NUEVA = "Para facturar"`
- **THEN** el texto de la fila es "Tenés 2 novedades en el ticket #456: El ticket cambió de estado a
  En proceso y su próxima acción es Para facturar" (con el ticket como link)

#### Scenario: Notificación individual de solo cambio de Accion del asignado
- **WHEN** una fila representa una única notificación `TIPO_NOTIF = 7` del ticket #789 con
  `ESTADO_NUEVO` nulo y `ACCION_NUEVA = "Para facturar"`
- **THEN** el texto de la fila es "La próxima acción en el ticket #789 es Para facturar"
