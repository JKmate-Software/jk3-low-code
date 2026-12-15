# grilla-notificaciones-agrupadas Specification

## Purpose

Define la grilla principal de `abm/notificaciones`: trae el historial completo de notificaciones
(vistas y no vistas) del usuario/cliente actual, agrupadas con el mismo criterio que la campanita,
con un texto compuesto por tipo de notificación, un detalle expandible por grupo y una columna de
ticket con su título.

## Requirements

### Requirement: La grilla trae todas las notificaciones del usuario/cliente actual, vistas y no vistas, con tope de 100
Al cargar `abm/notificaciones` (`FORM_onLoad`), el formulario SHALL invocar
`PROC_LIST_NOTIF_MSJ_TICKET` con `P_COD_USUARIO = _usuario.COD_USUARIO`, `P_INCLUIR_VISTAS = 1` y,
si la sesión es de cliente (`_usuario.COD_CLIENTE` informado), también
`P_COD_CLIENTE = _usuario.COD_CLIENTE`, y volcar el resultado completo a la grilla -- sin filtrar las
notificaciones ya vistas. El SP, con `P_INCLUIR_VISTAS = 1`, SHALL devolver como máximo 100
notificaciones (las más recientes por `FECHA_HORA`) para evitar que un historial sin límite colapse
la grilla.

#### Scenario: Usuario admin con notificaciones vistas y no vistas
- **WHEN** `abm/notificaciones` carga con `_usuario.COD_USUARIO = 501` y
  `PROC_LIST_NOTIF_MSJ_TICKET` (con `P_INCLUIR_VISTAS = 1`) devuelve 5 notificaciones (2 vistas, 3 no
  vistas)
- **THEN** la grilla muestra las 5, sin excluir las ya vistas

#### Scenario: Usuario con más de 100 notificaciones en el historial
- **WHEN** el usuario tiene 150 notificaciones históricas (vistas y no vistas)
- **THEN** `PROC_LIST_NOTIF_MSJ_TICKET` devuelve únicamente las 100 más recientes

#### Scenario: Usuario sin notificaciones
- **WHEN** `PROC_LIST_NOTIF_MSJ_TICKET` no devuelve filas para el usuario actual
- **THEN** la grilla se muestra vacía, sin error

### Requirement: Agrupamiento por ticket + tipo de notificación, igual criterio que la campanita
La grilla SHALL agrupar en una sola fila las notificaciones que comparten el mismo `COD_RECLAMO` y el
mismo `TIPO_NOTIF` (mismo criterio que `portal_de_tickets/campana-notificaciones`, generalizado a
cualquier `TIPO_NOTIF`), y SHALL NOT combinar en una misma fila notificaciones de `TIPO_NOTIF`
distintos del mismo ticket, aunque pertenezcan al mismo `COD_RECLAMO`.

#### Scenario: Varios mensajes nuevos del mismo ticket se agrupan en una fila
- **WHEN** el listado trae 3 notificaciones de `TIPO_NOTIF` "mensaje nuevo" para el ticket #456
- **THEN** la grilla muestra una sola fila agrupada para esas 3 notificaciones del ticket #456

#### Scenario: Mensaje nuevo y cambio de estado del mismo ticket no se combinan
- **WHEN** el listado trae una notificación de "mensaje nuevo" y una de "cambio de estado" para el
  mismo ticket #789
- **THEN** la grilla muestra dos filas separadas, una por cada `TIPO_NOTIF`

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

### Requirement: El ticket se referencia como link que navega al detalle en una pestaña nueva
El link al ticket dentro del texto de la notificación SHALL navegar al detalle del ticket
(`detalleTicketInterno` si `_usuario.DE_CREAR = 1`, `detalleTicket` en caso contrario) en una pestaña
nueva, y SHALL mostrarse subrayado y en color azul.

#### Scenario: Click en el link del ticket
- **WHEN** el usuario hace click en el link "#456" dentro del texto de una notificación, siendo
  `_usuario.DE_CREAR = 1`
- **THEN** se abre una pestaña nueva en `detalleTicketInterno` para el ticket 456

### Requirement: Columna "Ticket" muestra el título del ticket
La grilla SHALL tener una columna "Ticket" que muestre el título/asunto del ticket
(`RECLAMOS.TITULO`), no su número. Cuando ese título no entre en el ancho disponible de la celda, la
columna SHALL truncarlo visualmente con ellipsis (`...`) en vez de desbordar la celda o forzar scroll
horizontal en la grilla, y SHALL exponer el título completo vía `title`/tooltip nativo sobre la
celda.

#### Scenario: Ticket con título cargado
- **WHEN** el ticket #456 tiene `TITULO = "Falla en impresora"`
- **THEN** la columna "Ticket" de esa fila muestra "Falla en impresora"

#### Scenario: Ticket con título largo se trunca con ellipsis
- **WHEN** el ticket #789 tiene un `TITULO` que no entra en el ancho disponible de la columna
  "Ticket" (`CONTROL_GRID_170772737_3`, campo `_HTML_TICKET`)
- **THEN** la celda muestra el título cortado visualmente con "..." al final, sin generar scroll
  horizontal en la grilla, y el título completo queda disponible vía `title`/tooltip al pasar el
  mouse sobre la celda

### Requirement: Detalle expandible por fila agrupada, sin mención del ticket en los ítems individuales
Cada fila agrupada (más de una notificación bajo el mismo `COD_RECLAMO` + `TIPO_NOTIF`) SHALL
exponer, mediante una flechita en la primera columna de la grilla, un detalle expandible in-place
(expande el alto real de la fila, sin usar una ventana flotante) que lista cada notificación
individual del grupo: un avatar (iniciales + color de perfil si el remitente es un usuario interno,
un ícono genérico en caso contrario), su texto (sin repetir la mención al ticket, ya se entiende por
la fila que lo contiene) y su fecha. Una fila que representa una única notificación (grupo de tamaño
1) SHALL NOT exponer la flechita ni el detalle.

#### Scenario: Grupo con 3 notificaciones expone la flechita y el detalle
- **WHEN** el usuario togglea la flechita de la fila agrupada del ticket #456 (3 notificaciones)
- **THEN** se listan las 3 notificaciones individuales del grupo, ninguna menciona el ticket en su
  texto

#### Scenario: Fila sin agrupar no muestra flechita ni detalle
- **WHEN** una fila representa una única notificación pendiente
- **THEN** esa fila no expone ninguna flechita ni detalle expandible

### Requirement: Detalle con máximo de 5 ítems visibles y scroll por ítem completo
Cuando un grupo tiene más de 5 notificaciones, el detalle expandible SHALL mostrar como máximo 5
ítems a la vez, con scroll para ver el resto; ese scroll SHALL siempre detenerse en un ítem completo
(nunca a mitad de uno).

#### Scenario: Grupo con 45 notificaciones
- **WHEN** el usuario expande el detalle de un grupo con 45 notificaciones
- **THEN** se ven 5 ítems completos y el resto requiere scroll, que encastra siempre en un ítem
  completo

### Requirement: Pintado de fila según estado visto/no visto
La grilla SHALL pintar las filas que representan notificaciones NO vistas (`VISTA = 0`) con un gris
levemente más oscuro que el fondo por defecto. Las filas cuyas notificaciones están todas vistas
(`VISTA = 1`) SHALL quedar con el fondo por defecto (blanco, sin pintado especial). Una fila agrupada
con al menos una notificación no vista SHALL pintarse como no vista.

#### Scenario: Fila no vista se pinta gris
- **WHEN** la grilla procesa una fila cuya notificación (o alguna del grupo) tiene `VISTA = 0`
- **THEN** la fila se pinta con el color gris de fondo definido para filas no vistas

#### Scenario: Fila completamente vista queda en blanco
- **WHEN** la grilla procesa una fila cuyas notificaciones del grupo están todas vistas
- **THEN** la fila queda con el color de fondo por defecto, sin pintado especial

### Requirement: Nombre del remitente según el tipo de cuenta que escribió el mensaje
Cuando la notificación es de tipo "mensaje nuevo" (1), el nombre del remitente mostrado (en el texto
de la fila principal y en el detalle expandible) SHALL ser el nombre completo del usuario interno que
escribió el mensaje (`USUARIOS.DE_CREAR = 1`), o el nombre del CLIENTE del mensaje cuando quien
escribió fue una cuenta de portal (`USUARIOS.DE_CREAR = 0`) -- nunca el alias de usuario ni el nombre
de una cuenta de portal compartida.

#### Scenario: Mensaje escrito por un usuario interno
- **WHEN** un mensaje nuevo lo escribió un usuario con `DE_CREAR = 1`, alias "BAUTISTAR", nombre
  "Bautista Rodriguez"
- **THEN** el remitente mostrado es "Bautista Rodriguez"

#### Scenario: Mensaje escrito por una cuenta de portal de cliente
- **WHEN** un mensaje nuevo lo escribió una cuenta de portal (`DE_CREAR = 0`) cuyo mensaje pertenece
  al cliente "FUTURO S.A."
- **THEN** el remitente mostrado es "FUTURO S.A.", no el nombre de la cuenta de portal
