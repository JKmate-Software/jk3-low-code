-- Change: dm-calcular-edad-preconfig-clientes | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-26
-- Change: dm-calcular-edad-preconfig-clientes
-- Guarda PRE_CONFIG_CLIENTE.EDAD (años cumplidos a CURRENT_DATE, vía PROC_CALC_EDAD) al guardar
-- desde abm/solicitudes_posibles_editar. Misma firma que la versión vigente.
-- Destructivo sobre objeto existente: respaldo en
-- db-scripts/solicitudes_posibles_editar/rollback/proc_set_cliente_preconfig_edad-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_CLIENTE_PRECONFIG (
    COD_CONFIGURACION INTEGER,
    COD_USUARIO INTEGER,
    COD_CLIENTE INTEGER,
    ORDEN INTEGER,
    NOMBRE_CLIENTE VARCHAR(100),
    APELLIDO_CLIENTE VARCHAR(100),
    COD_CAT_AFILIADO INTEGER,
    FECHA_NACIMIENTO DATE
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE VARCHAR(300)
)
AS
/*
  Nombre: PROC_SET_CLIENTE_PRECONFIG
  Descripción: Actualiza nombre, apellido, categoría, fecha de nacimiento y edad (años cumplidos a la
               fecha actual) de un integrante de PRE_CONFIG_CLIENTE, y su categoría en
               CONFIG_CUOTA_PER_CLI_TEMP. Usado por abm/solicitudes_posibles_editar.
  Última modificación: 2026-11-26 - dm-calcular-edad-preconfig-clientes: cálculo de EDAD.
*/
DECLARE VARIABLE V_EDAD INTEGER;
BEGIN
  SELECT E.EDAD
  FROM PROC_CALC_EDAD(:FECHA_NACIMIENTO, CURRENT_DATE) E
  INTO :V_EDAD;

  UPDATE PRE_CONFIG_CLIENTE P
  SET P.NOMBRE = TRIM(:NOMBRE_CLIENTE),
      P.APELLIDO = TRIM(:APELLIDO_CLIENTE),
      P.COD_CATEGORIA_AFILIADO = :COD_CAT_AFILIADO,
      P.FECHA_NACIMIENTO = :FECHA_NACIMIENTO,
      P.EDAD = :V_EDAD,
      P.COD_USUARIO_CAMBIO_PRECONFIG = :COD_USUARIO
  WHERE P.COD_CONFIGURACION = :COD_CONFIGURACION
  AND P.COD_CLIENTE = :COD_CLIENTE
  AND P.ORDEN = :ORDEN;

  UPDATE CONFIG_CUOTA_PER_CLI_TEMP P
  SET P.COD_CATEGORIA_AFILIADO = :COD_CAT_AFILIADO
  WHERE P.COD_CONFIGURACION = :COD_CONFIGURACION
  AND P.COD_CLIENTE = :COD_CLIENTE
  AND P.ORDEN = :ORDEN;

  RESULTADO = ROW_COUNT;
  SUSPEND;
END^

SET TERM ; ^
