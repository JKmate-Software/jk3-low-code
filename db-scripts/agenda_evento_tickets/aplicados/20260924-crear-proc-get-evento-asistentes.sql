-- Change: flc-agendaeventotickets
-- Gap detectado durante la implementacion de la seccion 3 (eventos JS), no contemplado en
-- tasks.md/design.md originales: al editar un evento existente (vista coordinacion), el modal
-- necesita conocer los asistentes actuales (agenda principal + copias) para precargar el/los
-- selects de asistentes y poder despues diferenciar altas/bajas al reinsertar con
-- PROC_INS_EVENTO_ASISTENTES. Contraparte de lectura de ese procedure: exclusivo de
-- agendaEventoTickets.

CREATE OR ALTER PROCEDURE PROC_GET_EVENTO_ASISTENTES
/*
Nombre: PROC_GET_EVENTO_ASISTENTES
Descripcion: Devuelve una fila (COD_AGENDA_EVENTO, COD_USUARIO) por cada asistente vigente de un
  evento (agenda principal + filas-copia via COD_EVENTO_PRINCIPAL), cruzando con EVENTOS_USUARIOS.
  Uso exclusivo de abm/agendaEventoTickets, al abrir el modal de editar evento.
Ultima modificacion: 2026-09-24
*/
(
    P_COD_EVENTO_PRINCIPAL INTEGER
)
RETURNS (
    COD_AGENDA_EVENTO INTEGER,
    COD_USUARIO INTEGER
)
AS
BEGIN
  FOR
    SELECT EV.COD_AGENDA, EU.COD_USUARIO
    FROM EVENTOS EV
    JOIN EVENTOS_USUARIOS EU ON EU.COD_EVENTO = EV.COD_EVENTO
    WHERE EV.COD_EVENTO = :P_COD_EVENTO_PRINCIPAL
       OR EV.COD_EVENTO_PRINCIPAL = :P_COD_EVENTO_PRINCIPAL
    INTO :COD_AGENDA_EVENTO, :COD_USUARIO
  DO
    SUSPEND;
END
