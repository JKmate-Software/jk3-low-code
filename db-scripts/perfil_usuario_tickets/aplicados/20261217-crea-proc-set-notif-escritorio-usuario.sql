-- Change: ba-notificaciones-escritorio-portal-tickets | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Depende de: agrega-preferencia-notif-escritorio.sql (columna USUARIOS.HABILITA_NOTIF_ESCRITORIO)
--
-- Motivo: SP público que el evento del checkbox "Habilitar notificaciones de escritorio" de
-- abm/perfil_usuario_tickets invoca vía WebserviceJKMT.Ejecutar() para persistir la preferencia
-- (ver openspec/changes/ba-notificaciones-escritorio-portal-tickets/tasks.md, tasks 2.3/2.4).
-- Contrato RESULTADO/MENSAJE_ERROR de firebird-conventions.
-- Nombre acortado (PROC_SET_NOTIF_ESC_USUARIO en vez de PROC_SET_NOTIF_ESCRITORIO_USUARIO): el
-- nombre completo excede el límite de 31 caracteres para identificadores de Firebird.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_NOTIF_ESC_USUARIO (
    P_COD_USUARIO INTEGER,
    P_HABILITADO SMALLINT
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (:P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar el usuario.';
    SUSPEND;
    EXIT;
  END

  IF (:P_HABILITADO IS NULL OR :P_HABILITADO NOT IN (0, 1)) THEN
  BEGIN
    MENSAJE_ERROR = 'El valor de habilitado debe ser 0 o 1.';
    SUSPEND;
    EXIT;
  END

  UPDATE USUARIOS
  SET HABILITA_NOTIF_ESCRITORIO = :P_HABILITADO
  WHERE COD_USUARIO = :P_COD_USUARIO;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el usuario indicado.';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  SUSPEND;
END
^

SET TERM ; ^
