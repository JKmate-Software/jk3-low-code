-- Change: ba-perfil-usuario-titulo-panel-admin
-- Ajuste sobre 20261211-fix_proc_get_datos_perfil_usuario_nombre.sql, a pedido del desarrollador:
-- agrega P_COD_CLIENTE INTEGER opcional (sentinel 0, nunca NULL, misma convencion que el resto
-- del repo para parametros opcionales de WebserviceJKMT). Si el llamador pasa un COD_CLIENTE > 0,
-- NOMBRE/EMAIL/TELEFONO salen de CLIENTES (nombre real, no USUARIOS.NOMBRE) para ese cliente
-- puntual. Si pasa 0 (o no lo pasa), el comportamiento es el mismo que antes: datos directos de
-- USUARIOS, con TELEFONO de EMPLEADOS si el usuario es personal interno (COD_EMPLEADO > 0).
-- De paso corrige que COD_EMPLEADO = 0 (no NULL) entraba igual a la rama de EMPLEADOS.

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
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_COD_EMPLEADO INTEGER;
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  SELECT COD_EMPLEADO, ALIAS, NOMBRE, EMAIL
    FROM USUARIOS
    WHERE COD_USUARIO = :P_COD_USUARIO
    INTO :V_COD_EMPLEADO, :ALIAS, :NOMBRE, :EMAIL;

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
