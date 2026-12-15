-- Change OpenSpec: ba-color-perfil-fijo-usuario (Tarea JKmate #6143)
--
-- YA APLICADO (verificado contra RDB$RELATION_FIELDS): ALTER TABLE USUARIOS ADD
-- COLOR_PERFIL_JK VARCHAR(7). No lo repitas — este script ya no lo incluye.
--
-- FALTA APLICAR (lo que sigue): el SP privado PRV_ASIG_COLOR_PERFIL_JK (elige un color de la
-- paleta fija de 32 por "rondas": menor cantidad de usos actuales, sorteo entre empatados) y
-- la modificación de PROC_GET_USUARIO_JK3 (SP de login, arma _usuario) para asignar el color
-- en el primer login si viene nulo.
--
-- Nota: se sacó el COMMIT que antes iba justo antes del SET TERM — un intento previo de correr
-- el script completo terminó en "invalid transaction handle (expecting explicit transaction
-- start)" después de ese COMMIT, así que este script asume UNA sola transacción de punta a
-- punta (correlo entero de una vez, sin cortar en el medio).

SET TERM ^ ;

-- 1) SP privado: elige un color de la paleta fija de 32, priorizando los de menor uso actual
CREATE OR ALTER PROCEDURE PRV_ASIG_COLOR_PERFIL_JK
RETURNS (
    COLOR_PERFIL_JK VARCHAR(7)
)
AS
BEGIN
  SELECT FIRST 1 T.COLOR
  FROM (
      SELECT P.COLOR,
             RANK() OVER (ORDER BY COUNT(U.COD_USUARIO) ASC) AS RNK
      FROM (
          SELECT '#26A69A' COLOR FROM RDB$DATABASE UNION ALL
          SELECT '#F44336' FROM RDB$DATABASE UNION ALL
          SELECT '#7E57C2' FROM RDB$DATABASE UNION ALL
          SELECT '#03A9F4' FROM RDB$DATABASE UNION ALL
          SELECT '#FF9800' FROM RDB$DATABASE UNION ALL
          SELECT '#9CCC65' FROM RDB$DATABASE UNION ALL
          SELECT '#E91E63' FROM RDB$DATABASE UNION ALL
          SELECT '#795548' FROM RDB$DATABASE UNION ALL
          SELECT '#42A5F5' FROM RDB$DATABASE UNION ALL
          SELECT '#CDDC39' FROM RDB$DATABASE UNION ALL
          SELECT '#673AB7' FROM RDB$DATABASE UNION ALL
          SELECT '#FF7043' FROM RDB$DATABASE UNION ALL
          SELECT '#00BCD4' FROM RDB$DATABASE UNION ALL
          SELECT '#5C6BC0' FROM RDB$DATABASE UNION ALL
          SELECT '#4CAF50' FROM RDB$DATABASE UNION ALL
          SELECT '#EF5350' FROM RDB$DATABASE UNION ALL
          SELECT '#FFC107' FROM RDB$DATABASE UNION ALL
          SELECT '#AB47BC' FROM RDB$DATABASE UNION ALL
          SELECT '#29B6F6' FROM RDB$DATABASE UNION ALL
          SELECT '#8D6E63' FROM RDB$DATABASE UNION ALL
          SELECT '#EC407A' FROM RDB$DATABASE UNION ALL
          SELECT '#2196F3' FROM RDB$DATABASE UNION ALL
          SELECT '#D4E157' FROM RDB$DATABASE UNION ALL
          SELECT '#9C27B0' FROM RDB$DATABASE UNION ALL
          SELECT '#66BB6A' FROM RDB$DATABASE UNION ALL
          SELECT '#FF5722' FROM RDB$DATABASE UNION ALL
          SELECT '#3F51B5' FROM RDB$DATABASE UNION ALL
          SELECT '#8BC34A' FROM RDB$DATABASE UNION ALL
          SELECT '#26C6DA' FROM RDB$DATABASE UNION ALL
          SELECT '#FFCA28' FROM RDB$DATABASE UNION ALL
          SELECT '#009688' FROM RDB$DATABASE UNION ALL
          SELECT '#FFA726' FROM RDB$DATABASE
      ) P
      LEFT JOIN USUARIOS U ON U.COLOR_PERFIL_JK = P.COLOR
      GROUP BY P.COLOR
  ) T
  WHERE T.RNK = 1
  ORDER BY RAND()
  INTO :COLOR_PERFIL_JK;

  SUSPEND;
END
^

-- 2) PROC_GET_USUARIO_JK3 (SP de login, arma _usuario): agrega COLOR_PERFIL_JK a la salida y,
--    si viene nulo para el usuario que se loguea, lo asigna en el momento.
CREATE OR ALTER PROCEDURE PROC_GET_USUARIO_JK3 (
    ALIAS_ENTRADA VARCHAR(50),
    CLAVE_ACCESO_ENTRADA VARCHAR(100)
)
RETURNS (
    COD_USUARIO INTEGER,
    COD_EMPLEADO INTEGER,
    ALIAS VARCHAR(50),
    NOMBRE VARCHAR(50),
    CLAVE_ACCESO VARCHAR(100),
    PUEDE_AUTORIZAR SMALLINT,
    DE_CREAR SMALLINT,
    ES_ADMIN SMALLINT,
    FECHA_BAJA DATE,
    EMAIL VARCHAR(40),
    PROPIO SMALLINT,
    COD_HUELLA INTEGER,
    CARGO VARCHAR(30),
    COD_USUARIO_CAJA INTEGER,
    COD_SUCURSAL_LOGUEO INTEGER,
    COD_VENDEDOR_POR_DEFECTO INTEGER,
    VER_TODAS_CAJAS SMALLINT,
    COD_GERENCIA_VENTA INTEGER,
    SITIO_EN_MANTENCION SMALLINT,
    FECHA_ALTA VARCHAR(100),
    TEXTO1 VARCHAR(1000),
    TEXTO2 VARCHAR(1000),
    TEXTO3 VARCHAR(1000),
    TEXTO4 VARCHAR(1000),
    COD_SUPERVISOR SMALLINT,
    ES_SANATORIO_EXTERNO SMALLINT,
    COD_DESARROLLADOR INTEGER,
    COD_MEDICO INTEGER,
    COLOR_PERFIL_JK VARCHAR(7)
)
AS
BEGIN
  SITIO_EN_MANTENCION =0; --Si es 0, no esta en mantencion.  Si es 1, sitio esta en mantencion
  FECHA_ALTA='21/09/2015 hora 11:00 '; --Fecha Fija, que determina a modo informacion, que el sitio estara en mantencion
  TEXTO1 ='Estimado Usuario, estamos trabajando en estos momentos en mejorar este sistema.';
  TEXTO2 ='Favor intente mas tarde, o cuando nosotros se lo indiquemos.'; --Este texto saldra siempre y cuando Fecha_Alta sea '' o nulo
  TEXTO3 ='Atentamente,';
  TEXTO4 ='Equipo de desarrollo Parques de Chile/JKMate';

  FOR
    SELECT  U.COD_USUARIO              ,
            U.COD_EMPLEADO             ,
            U.ALIAS                    ,
            U.NOMBRE                   ,
            U.CLAVE_ACCESO             ,
            U.PUEDE_AUTORIZAR          ,
            U.DE_CREAR                 ,
--            U.COD_PERFIL_FACTURACION   ,
            U.ES_ADMIN                 ,
            U.FECHA_BAJA               ,
            U.EMAIL                    ,
            U.PROPIO                   ,
            U.COD_HUELLA               ,
            U.CARGO                    ,
            U.COD_USUARIO_CAJA         ,
            U.COD_SUCURSAL_LOGUEO      ,
            U.COD_VENDEDOR_POR_DEFECTO ,
            U.VER_TODAS_CAJAS          ,
            U.COD_GERENCIA_VENTA       ,
            U.SUPERVISOR               ,
            --U.ES_SANATORIO_EXTERNO,
			U.COD_DESARROLLADOR,
			U.COD_MEDICO,
			U.COLOR_PERFIL_JK
    FROM USUARIOS  U
    WHERE upper(U.ALIAS) = upper(:ALIAS_ENTRADA)
    AND U.CLAVE_ACCESO = :CLAVE_ACCESO_ENTRADA
    INTO :COD_USUARIO              ,
            :COD_EMPLEADO             ,
            :ALIAS                    ,
            :NOMBRE                   ,
            :CLAVE_ACCESO             ,
            :PUEDE_AUTORIZAR          ,
            :DE_CREAR                 ,
--            :COD_PERFIL_FACTURACION   ,
            :ES_ADMIN                 ,
            :FECHA_BAJA               ,
            :EMAIL                    ,
            :PROPIO                   ,
            :COD_HUELLA               ,
            :CARGO                    ,
            :COD_USUARIO_CAJA         ,
            :COD_SUCURSAL_LOGUEO      ,
            :COD_VENDEDOR_POR_DEFECTO ,
            :VER_TODAS_CAJAS          ,
            :COD_GERENCIA_VENTA       ,
            :COD_SUPERVISOR           ,
            --:ES_SANATORIO_EXTERNO,
			:COD_DESARROLLADOR,
			:COD_MEDICO,
			:COLOR_PERFIL_JK
  DO
  BEGIN
    IF (:COLOR_PERFIL_JK IS NULL) THEN
    BEGIN
      EXECUTE PROCEDURE PRV_ASIG_COLOR_PERFIL_JK RETURNING_VALUES :COLOR_PERFIL_JK;
      UPDATE USUARIOS SET COLOR_PERFIL_JK = :COLOR_PERFIL_JK WHERE COD_USUARIO = :COD_USUARIO;
    END
    SUSPEND;
  END
END
^

SET TERM ; ^

COMMIT;
