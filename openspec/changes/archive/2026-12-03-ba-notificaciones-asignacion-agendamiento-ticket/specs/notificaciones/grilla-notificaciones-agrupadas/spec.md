## MODIFIED Requirements

### Requirement: Texto de la notificación compuesto por tipo, con link al ticket
Cada fila SHALL mostrar un texto compuesto según su `TIPO_NOTIF`, siguiendo el mismo criterio de
armado que `cargarListadoDropdownCampana` de la campanita: tipo 1 ("mensaje nuevo") agrupado
("Tenés N mensajes nuevos en el ticket") o individual ("Mensaje nuevo de &lt;remitente&gt; en el
ticket"); tipo 2 ("cambio de estado", "El ticket cambió de estado a &lt;estado&gt;"); los tipos
"Ticket asignado" y "Evento de ticket agendado" SHALL parsear `ESTADO_NUEVO` (formato fijo
"&lt;nombre&gt; te asignó/te agendó el ticket #&lt;cod&gt;" armado en el SP) para mostrar el nombre
de quien ejecutó la acción en negrita y el ticket como link, igual criterio visual que el resto de
los tipos (si el texto no matchea ese formato, se muestra `ESTADO_NUEVO` tal cual sin romper);
cualquier otro tipo con la descripción de su catálogo (`DESCRIPCION_TIPO_NOTIF`, con color
verde/rojo para "Presupuesto aprobado"/"Presupuesto rechazado") seguida de "en el ticket". La mención
al ticket dentro de ese texto SHALL ser un link al ticket (ver Requirement siguiente).

#### Scenario: Grupo de mensajes nuevos
- **WHEN** una fila agrupa 4 notificaciones de tipo "mensaje nuevo" del ticket #456
- **THEN** el texto de la fila es "Tenés 4 mensajes nuevos en el ticket #456" (con el ticket como
  link)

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
