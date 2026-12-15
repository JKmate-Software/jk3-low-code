-- Change: ba-perfil-usuario-titulo-panel-admin
-- Fix sobre 20261211-crear_proc_get_datos_perfil_usuario.sql (reportado por el desarrollador):
-- 1) NOMBRE usaba COALESCE(ALIAS, NOMBRE) -- el alias (ej. "bautistar") tapaba el nombre real
--    ("Bautista Rodriguez") para usuarios sin COD_CLIENTE. El panel ya muestra ALIAS en su propio
--    campo, asi que NOMBRE no debe repetir ese fallback.
-- 2) Cuando el usuario tenia COD_CLIENTE, NOMBRE salia de CLIENTES.NOMBRE, que puede ser una razon
--    social (ej. "FUTURO S.A.") en vez del nombre de la persona (caso COD_CLIENTE 501870). NOMBRE
--    pasa a salir siempre de USUARIOS.NOMBRE, sin excepcion por tipo de usuario.
-- TELEFONO no cambia (segue saliendo de CLIENTES/EMPLEADOS segun corresponda, no fue reportado
-- como incorrecto).

CREATE OR ALTER PROCEDURE PROC_GET_DATOS_PERFIL_USUARIO (
    P_COD_USUARIO INTEGER
)
RETURNS (
    NOMBRE VARCHAR(100),
    ALIAS VARCHAR(50),
    EMAIL VARCHAR(150),
    TELEFONO VARCHAR(50),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_COD_EMPLEADO INTEGER;
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  SELECT COD_EMPLEADO, COD_CLIENTE, ALIAS, NOMBRE, EMAIL
    FROM USUARIOS
    WHERE COD_USUARIO = :P_COD_USUARIO
    INTO :V_COD_EMPLEADO, :V_COD_CLIENTE, :ALIAS, :NOMBRE, :EMAIL;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Usuario no encontrado';
    SUSPEND;
    EXIT;
  END

  IF (:V_COD_CLIENTE IS NOT NULL) THEN
    SELECT TELEFONO FROM CLIENTES WHERE COD_CLIENTE = :V_COD_CLIENTE INTO :TELEFONO;
  ELSE IF (:V_COD_EMPLEADO IS NOT NULL) THEN
    SELECT TELEFONO FROM EMPLEADOS WHERE COD_EMPLEADO = :V_COD_EMPLEADO INTO :TELEFONO;

  SUSPEND;
END
^
