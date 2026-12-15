-- Change OpenSpec: ba-notificaciones-campana-portal-tickets (ampliación pedida en vivo por el
-- desarrollador: notificar al usuario asignado cuando el cliente aprueba/rechaza un presupuesto).
-- Dos filas nuevas en el catálogo extensible TIPO_NOTIF_TICKET -- no requiere columnas nuevas en
-- NOTIF_MENSAJE_TICKET (el texto completo se arma en el cliente con DESCRIPCION_TIPO_NOTIF, sin
-- necesitar un ESTADO_NUEVO como el tipo 2).

INSERT INTO TIPO_NOTIF_TICKET (COD_TIPO_NOTIF, DESCRIPCION) VALUES (3, 'Presupuesto aprobado');
INSERT INTO TIPO_NOTIF_TICKET (COD_TIPO_NOTIF, DESCRIPCION) VALUES (4, 'Presupuesto rechazado');
