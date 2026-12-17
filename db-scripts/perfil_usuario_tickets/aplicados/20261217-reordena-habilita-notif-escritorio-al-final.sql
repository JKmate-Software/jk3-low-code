-- Change: ba-notificaciones-escritorio-portal-tickets | Task: 2.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-17
-- Motivo: el server de la app lee las columnas de salida de este webservice por posicion (cacheado
-- de antes de este change) -- insertar HABILITA_NOTIF_ESCRITORIO en el medio del RETURNS (antes de
-- RESULTADO/MENSAJE_ERROR) corrio esas dos columnas un lugar en la respuesta real (confirmado
-- probando el formulario: RESULTADO devolvia el valor de HABILITA_NOTIF_ESCRITORIO y MENSAJE_ERROR
-- el de RESULTADO). Se mueve al final del RETURNS para no correr columnas existentes aunque el
-- server siga leyendo por posicion. Requiere ademas reiniciar el server de DESARROLLO una vez para
-- que tome la columna nueva (el caching es en el proceso de la app, no en la base).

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
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    HABILITA_NOTIF_ESCRITORIO SMALLINT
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
