-- Change: ba-notificaciones-escritorio-portal-tickets | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Depende de: agrega-preferencia-notif-escritorio.sql (columna USUARIOS.HABILITA_NOTIF_ESCRITORIO)
--
-- Motivo: el checkbox "Habilitar notificaciones de escritorio" de abm/perfil_usuario_tickets debe
-- pintarse tildado/destildado según la preferencia persistida al cargar el formulario (ver
-- openspec/changes/ba-notificaciones-escritorio-portal-tickets/tasks.md, task 2.2). Se agrega
-- HABILITA_NOTIF_ESCRITORIO al RETURNS, leído siempre de USUARIOS (no se pisa con los datos de
-- CLIENTES cuando hay P_COD_CLIENTE: es una preferencia del usuario logueado, no del cliente).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_DATOS_PERFIL_USUARIO (
    P_COD_USUARIO INTEGER,
    P_COD_CLIENTE INTEGER
)
RETURNS (
    NOMBRE VARCHAR(100),
    ALIAS VARCHAR(50),
    EMAIL VARCHAR(150),
    TELEFONO VARCHAR(50),
    HABILITA_NOTIF_ESCRITORIO SMALLINT,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_COD_EMPLEADO INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  SELECT COD_EMPLEADO, ALIAS, NOMBRE, EMAIL, COALESCE(HABILITA_NOTIF_ESCRITORIO, 0)
    FROM USUARIOS
    WHERE COD_USUARIO = :P_COD_USUARIO
    INTO :V_COD_EMPLEADO, :ALIAS, :NOMBRE, :EMAIL, :HABILITA_NOTIF_ESCRITORIO;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Usuario no encontrado';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_CLIENTE IS NOT NULL AND :P_COD_CLIENTE > 0) THEN
    SELECT NOMBRE, EMAIL, TELEFONO FROM CLIENTES WHERE COD_CLIENTE = :P_COD_CLIENTE INTO :NOMBRE, :EMAIL, :TELEFONO;
  ELSE IF (:V_COD_EMPLEADO IS NOT NULL AND :V_COD_EMPLEADO > 0) THEN
    SELECT TELEFONO FROM EMPLEADOS WHERE COD_EMPLEADO = :V_COD_EMPLEADO INTO :TELEFONO;

  SUSPEND;
END
^

SET TERM ; ^
