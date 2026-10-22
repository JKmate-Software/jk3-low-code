-- Change: flc-agendaeventotickets-finalizar-evento-contacto
-- Alta de PROC_FINALIZAR_EVENTO: marca EVENTOS.REALIZADO = 1 para un COD_EVENTO puntual, sin tocar
-- el resto de los campos del evento ni sus asistentes/sub-eventos (ver design.md - Decisions:
-- deliberadamente no se reutiliza PROC_MODIFICAR_EVENTO, que borra EVENTOS_USUARIOS y sub-eventos
-- como parte de su UPDATE completo).

CREATE OR ALTER PROCEDURE PROC_FINALIZAR_EVENTO (
    P_COD_EVENTO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = 'No se encontro el evento indicado.';

  UPDATE EVENTOS SET REALIZADO = 1 WHERE COD_EVENTO = :P_COD_EVENTO;

  IF (ROW_COUNT > 0) THEN
  BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = '';
  END

  SUSPEND;
END
