-- Change: flc-agendaeventotickets
-- Procedure nuevo. Valida disponibilidad de varias agendas (principal + hasta 2 asistentes) en una
-- sola llamada, para no invocar el webservice en loop (convencion del repo, ver
-- jk3-javascript-conventions). Reusa la misma logica de superposicion/ADMITE_HORARIOS_SUPERPUESTOS
-- que PROC_CHECK_DISPONIB_AGENDA_FORM, pero recorriendo internamente (PSQL) la lista de agendas
-- recibida en P_AGENDAS (CSV separado por ';'), usando el helper ya existente
-- SPLIT_STRING_DELIMITADOR para parsearla.
--
-- P_COD_EVENTO: NULL para un evento nuevo. Al editar un evento existente, es el COD_EVENTO de la
-- fila PRINCIPAL -- se excluye tanto esa fila como sus filas-copia (COD_EVENTO_PRINCIPAL =
-- P_COD_EVENTO) del conteo de superposicion, para que editar sin cambiar el horario no se rechace
-- contra si mismo (ver spec.md, escenario "Editar un evento existente no lo cuenta contra si mismo").

CREATE OR ALTER PROCEDURE PROC_CHECK_DISPONIB_AGENDAS
/*
Nombre: PROC_CHECK_DISPONIB_AGENDAS (PROC_CHECK_DISPONIB_MULTIPLE_AGENDAS excede el limite de 31
  caracteres de identificador de Firebird 3 -- se acorta quitando "MULTIPLE", que ya queda
  implicito en el plural "AGENDAS" y en que P_AGENDAS es una lista).
Descripcion: Recibe una lista de COD_AGENDA_EVENTO (P_AGENDAS, separados por ';') y devuelve una
  fila (COD_AGENDA_EVENTO, DISPONIBLE) por cada una, validando superposicion de horario contra
  EVENTOS respetando AGENDA_EVENTOS.ADMITE_HORARIOS_SUPERPUESTOS. Uso exclusivo de
  abm/agendaEventoTickets, antes de grabar/modificar un evento con asistentes.
Ultima modificacion: 2026-09-24
*/
(
    P_AGENDAS BLOB SUB_TYPE TEXT,
    FECHA_DESDE TIMESTAMP,
    FECHA_HASTA TIMESTAMP,
    P_COD_EVENTO INTEGER
)
RETURNS (
    COD_AGENDA_EVENTO INTEGER,
    DISPONIBLE INTEGER
)
AS
DECLARE VARIABLE V_ADMITE_SUPERPUESTOS INTEGER;
DECLARE VARIABLE V_EXISTE INTEGER;
BEGIN
  FOR
    SELECT CAST(PART AS INTEGER)
    FROM SPLIT_STRING_DELIMITADOR(:P_AGENDAS, ';', '')
    WHERE PART <> ''
    INTO :COD_AGENDA_EVENTO
  DO
  BEGIN
    DISPONIBLE = 0;
    V_ADMITE_SUPERPUESTOS = NULL;

    SELECT AE.ADMITE_HORARIOS_SUPERPUESTOS
    FROM AGENDA_EVENTOS AE
    WHERE AE.COD_AGENDA_EVENTO = :COD_AGENDA_EVENTO
    INTO :V_ADMITE_SUPERPUESTOS;

    IF (:V_ADMITE_SUPERPUESTOS = 1) THEN
    BEGIN
      DISPONIBLE = 1;
    END
    ELSE IF (:V_ADMITE_SUPERPUESTOS IS NOT NULL) THEN
    BEGIN
      SELECT COUNT(*)
      FROM EVENTOS EV
      WHERE EV.COD_AGENDA = :COD_AGENDA_EVENTO
        AND (EV.COD_EVENTO <> :P_COD_EVENTO OR :P_COD_EVENTO IS NULL)
        AND (EV.COD_EVENTO_PRINCIPAL <> :P_COD_EVENTO OR EV.COD_EVENTO_PRINCIPAL IS NULL OR :P_COD_EVENTO IS NULL)
        AND (:FECHA_DESDE <= EV.FECHA_HASTA)
        AND (:FECHA_HASTA >= EV.FECHA_EVENTO)
      INTO :V_EXISTE;

      IF (:V_EXISTE = 0) THEN
        DISPONIBLE = 1;
    END

    SUSPEND;
  END
END
