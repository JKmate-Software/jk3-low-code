## Purpose

Define la grilla principal de `abm/notificaciones`: trae el historial completo de notificaciones
(vistas y no vistas) del usuario/cliente actual, agrupadas con el mismo criterio que la campanita,
con un texto compuesto por tipo de notificación, un detalle expandible por grupo y una columna de
ticket con su título.

## ADDED Requirements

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
ticket"); tipo 2 ("cambio de estado", "El ticket cambió de estado a &lt;estado&gt;"); cualquier otro
tipo con la descripción de su catálogo (`DESCRIPCION_TIPO_NOTIF`, con color verde/rojo para
"Presupuesto aprobado"/"Presupuesto rechazado") seguida de "en el ticket". La mención al ticket
dentro de ese texto SHALL ser un link al ticket (ver Requirement siguiente).

#### Scenario: Grupo de mensajes nuevos
- **WHEN** una fila agrupa 4 notificaciones de tipo "mensaje nuevo" del ticket #456
- **THEN** el texto de la fila es "Tenés 4 mensajes nuevos en el ticket #456" (con el ticket como
  link)

#### Scenario: Notificación individual de cambio de estado
- **WHEN** una fila representa una única notificación de tipo "cambio de estado" a "Resuelto" del
  ticket #789
- **THEN** el texto de la fila es "El ticket #789 cambió de estado a Resuelto" (con el ticket como
  link)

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
(`RECLAMOS.TITULO`), no su número.

#### Scenario: Ticket con título cargado
- **WHEN** el ticket #456 tiene `TITULO = "Falla en impresora"`
- **THEN** la columna "Ticket" de esa fila muestra "Falla en impresora"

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
