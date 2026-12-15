-- Tarea JKmate #7181 -- Unificar avatar de usuario (imagen + color + iniciales) en procs con COLOR_PERFIL_JK
-- Agrega FOTO_USUARIO al final de RETURNS, proyectando U.FOTO_USUARIO (mismo join directo a USUARIOS
-- ya usado para COLOR_PERFIL_JK). Sin consumidor JS detectado -- se agrega por consistencia de
-- contrato. No reordena columnas existentes.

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
    COLOR_PERFIL_JK VARCHAR(7),
    FOTO_USUARIO VARCHAR(500)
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
			U.COLOR_PERFIL_JK,
			U.FOTO_USUARIO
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
			:COLOR_PERFIL_JK,
			:FOTO_USUARIO
  DO
  BEGIN
    IF (:COLOR_PERFIL_JK IS NULL) THEN
    BEGIN
      EXECUTE PROCEDURE PRV_ASIG_COLOR_PERFIL_JK :ALIAS RETURNING_VALUES :COLOR_PERFIL_JK;
      UPDATE USUARIOS SET COLOR_PERFIL_JK = :COLOR_PERFIL_JK WHERE COD_USUARIO = :COD_USUARIO;
    END
    SUSPEND;
  END
END
