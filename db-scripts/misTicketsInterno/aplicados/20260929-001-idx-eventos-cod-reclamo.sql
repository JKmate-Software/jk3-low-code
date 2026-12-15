-- Change: ba-agenda-mis-tickets-interno
-- Motivo: soporte de las subconsultas correlacionadas nuevas de PROC_GET_TICKETS_ADMIN_PORTAL
-- (última agenda por ticket para orden, columna AGENDA y filtro por fecha de agenda). Sin este
-- índice, cada subconsulta hace full scan de EVENTOS por fila del listado.
CREATE INDEX IDX_EVENTOS_COD_RECLAMO ON EVENTOS (COD_RECLAMO, FECHA_EVENTO);
