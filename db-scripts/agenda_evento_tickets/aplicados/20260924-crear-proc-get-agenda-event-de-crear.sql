-- Change: flc-agendaeventotickets
-- Procedure nuevo, exclusivo del formulario agendaEventoTickets. Lista las agendas (AGENDA_EVENTOS)
-- cuyo dueno es un usuario con DE_CREAR = 1, para el panel de seleccion de agenda y el combo del
-- modal en la vista de coordinacion. No toca ni reemplaza PROC_GET_AGENDA_EVENT_PUBL_USUA (usado
-- por agendaEvento) -- ver design.md, Decision 1, para el porque de mantenerlos separados.

CREATE OR ALTER PROCEDURE PROC_GET_AGENDA_EVENT_DE_CREAR
/*
Nombre: PROC_GET_AGENDA_EVENT_DE_CREAR
Descripcion: Lista agendas (COD_AGENDA_EVENTO, COD_USUARIO, NOMBRE) cuyo dueno tiene
  USUARIOS.DE_CREAR = 1. Uso exclusivo de abm/agendaEventoTickets (vista coordinacion).
Ultima modificacion: 2026-09-24
*/
RETURNS (
    COD_AGENDA_EVENTO INTEGER,
    COD_USUARIO INTEGER,
    NOMBRE VARCHAR(50)
)
AS
BEGIN
  FOR
    SELECT AE.COD_AGENDA_EVENTO, AE.COD_USUARIO, AE.NOMBRE
    FROM AGENDA_EVENTOS AE
    JOIN USUARIOS U ON U.COD_USUARIO = AE.COD_USUARIO
    WHERE U.DE_CREAR = 1
    ORDER BY AE.NOMBRE
    INTO :COD_AGENDA_EVENTO, :COD_USUARIO, :NOMBRE
  DO
    SUSPEND;
END
