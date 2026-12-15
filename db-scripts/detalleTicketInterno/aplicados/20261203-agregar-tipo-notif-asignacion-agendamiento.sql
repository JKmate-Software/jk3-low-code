-- Change OpenSpec: ba-notificaciones-asignacion-agendamiento-ticket (Tarea JKmate #7090).
-- Dos filas nuevas en el catálogo extensible TIPO_NOTIF_TICKET para las notificaciones de
-- "ticket asignado a desarrollador" y "evento de ticket agendado a desarrollador". A diferencia de
-- "cambio de estado"/"presupuesto aprobado/rechazado", estos dos tipos usan el texto personalizado
-- de NOTIF_MENSAJE_TICKET.ESTADO_NUEVO (ver notif-asignacion-agendamiento-tickets.sql) en vez de la
-- DESCRIPCION del catálogo -- la DESCRIPCION queda solo como fallback/etiqueta administrativa.

INSERT INTO TIPO_NOTIF_TICKET (COD_TIPO_NOTIF, DESCRIPCION) VALUES (5, 'Ticket asignado');
INSERT INTO TIPO_NOTIF_TICKET (COD_TIPO_NOTIF, DESCRIPCION) VALUES (6, 'Evento de ticket agendado');
