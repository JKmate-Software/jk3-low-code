-- Change: dm-prospecto-alta-unica-movilb2 | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
-- Change: dm-prospecto-alta-unica-movilb2 (sin ticket ni tarea)
-- MM_PROC_SET_PROSPECCION_MOVILB2: una sola alta de prospecto, cualquiera sea el cliente.
--   * El bloque de cliente (COD_CLIENTE_FIREBIRD vacio) solo resuelve el cliente de prospeccion
--     (misma seleccion que antes); ya no inserta DOMICILIOS/PROSPECTOS. Si no existe ningun cliente
--     con COD_CAT_CLIENTE = 2000000: SALIDA = -1, MENSAJE_SALIDA con el motivo, y no graba nada.
--   * Alta (COD_PROSPECTO vacio) o actualizacion parcial (COD_PROSPECTO informado) en un unico
--     IF/ELSE, ANTES del INSERT en PROSPECTACION_MOVIL (FK_PROSPECTACION_MOVIL9 -> PROSPECTOS:
--     la prospeccion necesita un COD_PROSPECTO existente o NULL, nunca 0).
--   * El alta carga APELLIDO_MATERNO y NOMBRE = "APELLIDO_SOLO APELLIDO_MATERNO, NOMBRE_SOLO"
--     (materno solo si tiene texto), recortado a 100: la misma regla que la actualizacion.
--   * La rama de actualizacion no cambia (solo se mueve de lugar).
-- Misma firma (36 entradas) y misma salida (COD_PROSPECTACION_MOVIL, SALIDA, MENSAJE_SALIDA).
-- Objeto existente: respaldo en rollback/mm-proc-set-prospeccion-movilb2-alta-unica-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE MM_PROC_SET_PROSPECCION_MOVILB2 (
    COD_USUARIO INTEGER,
    COD_VENDEDOR INTEGER,
    COD_CLIENTE_SQLITE INTEGER,
    COD_CLIENTE_FIREBIRD INTEGER,
    COD_PROSPECTO INTEGER,
    FECHA_HORA TIMESTAMP,
    MENSAJE BLOB SUB_TYPE TEXT,
    FECHA_HORA_AGENDA TIMESTAMP,
    COD_CATEGORIA_MENSAJE INTEGER,
    COD_RESULTADO_RECLAMO INTEGER,
    COD_COMERCIALIZADORA INTEGER,
    COD_RECLAMO INTEGER,
    COD_RECLAMO_SQLITE INTEGER,
    TIPO_DOCUMENTO VARCHAR(6),
    NRO_DOCUMENTO VARCHAR(30),
    TELEFONO VARCHAR(50),
    TELEFONO_MOVIL VARCHAR(50),
    EMAIL VARCHAR(50),
    FECHA_NACIMIENTO TIMESTAMP,
    APELLIDO_SOLO VARCHAR(35),
    NOMBRE_SOLO VARCHAR(65),
    APELLIDO_MATERNO VARCHAR(35),
    DOMICILIO VARCHAR(100),
    COD_GRUPO_PROSPECTO INTEGER,
    GEO_X VARCHAR(30),
    GEO_Y VARCHAR(30),
    COD_PROVINCIA INTEGER,
    COD_LOCALIDAD INTEGER,
    COD_BARRIO INTEGER,
    FECHA_CIERRE_POSIBLE DATE,
    TIPO_PLAN_DISPONIBLE VARCHAR(20),
    COD_PLAN_DISPONIBLE INTEGER,
    FORECAST INTEGER,
    MONTO_COTIZACION INTEGER,
    CANT_EMPLEADOS INTEGER,
    CUIT VARCHAR(30)
)
RETURNS (
    COD_PROSPECTACION_MOVIL INTEGER,
    SALIDA INTEGER,
    MENSAJE_SALIDA VARCHAR(200)
)
AS
/*
  Nombre: MM_PROC_SET_PROSPECCION_MOVILB2
  Descripcion: Registra una prospeccion movil (evento CRM) y da de alta o actualiza el prospecto.
               Sin COD_PROSPECTO, da de alta domicilio y prospecto (una sola vez, para cualquier
               cliente; sin cliente, usa el cliente de prospeccion y, si no existe, devuelve
               SALIDA = -1 sin registrar nada).
               Con COD_PROSPECTO informado, actualiza solo los datos del prospecto que llegan no NULL
               y no modifica el vendedor del prospecto.
  Ultima modificacion: 2026-11-25 DMEDINA - change dm-prospecto-alta-unica-movilb2 (alta unica con
                       APELLIDO_MATERNO y NOMBRE compuesto, antes de PROSPECTACION_MOVIL).
*/
DECLARE VARIABLE TMP_STR VARCHAR(200) ;
DECLARE VARIABLE RESULTADO SMALLINT;
DECLARE VARIABLE COD_MENSAJE_CLIENTE INTEGER;
DECLARE VARIABLE COD_EVENTO INTEGER;
DECLARE VARIABLE COD_DOMICILIO INTEGER;
DECLARE VARIABLE COD_CLIENTE_PROSPECCION INTEGER;
BEGIN
  SALIDA = 0;
  MENSAJE_SALIDA = '';

  IF (:FECHA_HORA IS NULL) THEN
    FECHA_HORA = CURRENT_TIMESTAMP;

  IF (:FECHA_HORA_AGENDA IS NULL) THEN
    FECHA_HORA_AGENDA = CURRENT_TIMESTAMP;

  /* Sin cliente: el prospecto va al cliente de prospeccion.
     Si no existe, no se registra nada y se devuelve SALIDA = -1 con el motivo. */
  IF (COALESCE(:COD_CLIENTE_FIREBIRD, 0) = 0) THEN
  BEGIN
    SELECT FIRST 1 COD_CLIENTE FROM CLIENTES
    WHERE COD_CAT_CLIENTE = 2000000
    INTO :COD_CLIENTE_PROSPECCION;

    IF (:COD_CLIENTE_PROSPECCION IS NULL) THEN
    BEGIN
      COD_PROSPECTACION_MOVIL = NULL;
      SALIDA = -1;
      MENSAJE_SALIDA = 'No existe el cliente de prospección (categoría de cliente 2000000). No se registró la prospección.';
      SUSPEND;
      EXIT;
    END

    COD_CLIENTE_FIREBIRD = :COD_CLIENTE_PROSPECCION;
  END

  /* Alta o actualizacion del prospecto, antes de PROSPECTACION_MOVIL
     (FK_PROSPECTACION_MOVIL9: COD_PROSPECTO debe existir en PROSPECTOS). */
  IF (COALESCE(:COD_PROSPECTO, 0) = 0) THEN
  BEGIN
    COD_DOMICILIO = GEN_ID(GEN_DOMICILIOS,1);

    INSERT INTO DOMICILIOS(COD_DOMICILIO, DIRECCION)
    VALUES (:COD_DOMICILIO, :DOMICILIO);

    COD_PROSPECTO = GEN_ID(GEN_PROSPECTOS_COD, 1);
    INSERT INTO PROSPECTOS(
       COD_CLIENTE,
       COD_PROSPECTO,
       TIPO_DOCUMENTO,
       NRO_DOCUMENTO,
       TELEFONO,
       TELEFONO_MOVIL,
       EMAIL,
       FECHA_NACIMIENTO,
       NOMBRE_SOLO,
       APELLIDO_SOLO,
       APELLIDO_MATERNO,
       NOMBRE,
       COD_DOMICILIO,
       COD_VENDEDOR,
       CUIT
    )VALUES(
      :COD_CLIENTE_FIREBIRD,
      :COD_PROSPECTO,
      :TIPO_DOCUMENTO,
      :NRO_DOCUMENTO,
      :TELEFONO,
      :TELEFONO_MOVIL,
      :EMAIL,
      CAST(:FECHA_NACIMIENTO AS DATE), /* columna DATE (T_FECHA), parametro TIMESTAMP */
      :NOMBRE_SOLO,
      :APELLIDO_SOLO,
      :APELLIDO_MATERNO,
      /* Misma regla que la actualizacion: "<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>",
         materno solo si tiene texto, recortado a 100 (largo de PROSPECTOS.NOMBRE).
         Sin apellido o sin nombre queda NULL y falla por NOT NULL, como antes. */
      SUBSTRING(
        :APELLIDO_SOLO
        || COALESCE(' ' || NULLIF(TRIM(:APELLIDO_MATERNO), ''), '')
        || ', ' || :NOMBRE_SOLO
      FROM 1 FOR 100),
      :COD_DOMICILIO,
      :COD_VENDEDOR,
      :CUIT
    );
  END
  ELSE
  BEGIN
    SELECT P.COD_DOMICILIO
    FROM PROSPECTOS P
    WHERE P.COD_PROSPECTO = :COD_PROSPECTO
    INTO :COD_DOMICILIO;

    IF (:COD_DOMICILIO IS NULL) THEN
    BEGIN
      COD_DOMICILIO = GEN_ID(GEN_DOMICILIOS, 1);

      INSERT INTO DOMICILIOS(COD_DOMICILIO, DIRECCION)
      VALUES (:COD_DOMICILIO, :DOMICILIO);
    END
    ELSE
    BEGIN
      UPDATE DOMICILIOS D
      SET D.DIRECCION = COALESCE(:DOMICILIO, D.DIRECCION)
      WHERE D.COD_DOMICILIO = :COD_DOMICILIO;
    END

    /* Actualizacion parcial: un parametro NULL conserva el valor actual
       (crm_agenda no manda datos personales). COD_VENDEDOR no se toca. */
    UPDATE PROSPECTOS P SET
      P.TIPO_DOCUMENTO = COALESCE(:TIPO_DOCUMENTO, P.TIPO_DOCUMENTO),
      P.NRO_DOCUMENTO = COALESCE(:NRO_DOCUMENTO, P.NRO_DOCUMENTO),
      P.TELEFONO = COALESCE(:TELEFONO, P.TELEFONO),
      P.TELEFONO_MOVIL = COALESCE(:TELEFONO_MOVIL, P.TELEFONO_MOVIL),
      P.EMAIL = COALESCE(:EMAIL, P.EMAIL),
      P.FECHA_NACIMIENTO = COALESCE(CAST(:FECHA_NACIMIENTO AS DATE), P.FECHA_NACIMIENTO), /* columna DATE (T_FECHA), parametro TIMESTAMP */
      P.NOMBRE_SOLO = COALESCE(:NOMBRE_SOLO, P.NOMBRE_SOLO),
      P.APELLIDO_SOLO = COALESCE(:APELLIDO_SOLO, P.APELLIDO_SOLO),
      P.APELLIDO_MATERNO = COALESCE(:APELLIDO_MATERNO, P.APELLIDO_MATERNO),
      /* NOMBRE = "<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>" con los valores finales;
         el apellido materno solo si tiene texto; recortado a 100 (largo de PROSPECTOS.NOMBRE). */
      P.NOMBRE = COALESCE(
                   SUBSTRING(
                     COALESCE(:APELLIDO_SOLO, P.APELLIDO_SOLO)
                     || COALESCE(' ' || NULLIF(TRIM(COALESCE(:APELLIDO_MATERNO, P.APELLIDO_MATERNO)), ''), '')
                     || ', ' || COALESCE(:NOMBRE_SOLO, P.NOMBRE_SOLO)
                   FROM 1 FOR 100),
                   P.NOMBRE),
      P.COD_DOMICILIO = :COD_DOMICILIO,
      P.CUIT = COALESCE(:CUIT, P.CUIT)
    WHERE P.COD_PROSPECTO = :COD_PROSPECTO;
  END

  COD_PROSPECTACION_MOVIL= GEN_ID(GEN_PROSPECTACION_MOVIL, 1);

  IF(:COD_CATEGORIA_MENSAJE IS NULL)THEN
  BEGIN
    SELECT CG.VALOR_ENTERO
    FROM CONFIGURACION_GENERAL CG
    WHERE CG.MACRO = 'CRM_CAT'
    INTO :COD_CATEGORIA_MENSAJE;
  END

  IF(:COD_RESULTADO_RECLAMO IS NULL)THEN
  BEGIN
    SELECT CG.VALOR_ENTERO
    FROM CONFIGURACION_GENERAL CG
    WHERE CG.MACRO = 'CRM_ASIP'
    INTO :COD_RESULTADO_RECLAMO;
  END

  INSERT INTO PROSPECTACION_MOVIL (
      COD_PROSPECTACION_MOVIL ,
      COD_USUARIO             ,
      COD_VENDEDOR            ,
      COD_CLIENTE_SQLITE      ,
      COD_CLIENTE_FIREBIRD    ,
      FECHA_HORA              ,
      MENSAJE                 ,
      FECHA_HORA_AGENDA       ,
      COD_CATEGORIA_MENSAJE   ,
      COD_RESULTADO_RECLAMO   ,
      COD_COMERCIALIZADORA    ,
      COD_RECLAMO             ,
      COD_RECLAMO_SQLITE      ,
      NRO_DOCUMENTO           ,
      TELEFONO                ,
      TELEFONO_MOVIL          ,
      EMAIL                   ,
      FECHA_NACIMIENTO        ,
      APELLIDO_SOLO           ,
      COD_GRUPO_PROSPECTO     ,
      NOMBRE_SOLO             ,
      DOMICILIO               ,
      GEO_X                   ,
      GEO_Y                   ,
      COD_PROSPECTO           ,
      COD_PROVINCIA           ,
      COD_LOCALIDAD           ,
      COD_BARRIO              ,
      FECHA_CIERRE_POSIBLE    ,
      TIPO_PLAN_DISPONIBLE    ,
      COD_PLAN_DISPONIBLE     ,
      FORECAST                ,
      MONTO_COTIZACION        ,
      CANT_EMPLEADOS
  ) VALUES (
      :COD_PROSPECTACION_MOVIL ,
      :COD_USUARIO             ,
      :COD_VENDEDOR            ,
      :COD_CLIENTE_SQLITE      ,
      :COD_CLIENTE_FIREBIRD    ,
      :FECHA_HORA              ,
      :MENSAJE                 ,
      :FECHA_HORA_AGENDA       ,
      :COD_CATEGORIA_MENSAJE   ,
      :COD_RESULTADO_RECLAMO   ,
      :COD_COMERCIALIZADORA    ,
      :COD_RECLAMO             ,
      :COD_RECLAMO_SQLITE      ,
      :NRO_DOCUMENTO           ,
      :TELEFONO                ,
      :TELEFONO_MOVIL          ,
      :EMAIL                   ,
      :FECHA_NACIMIENTO        ,
      :APELLIDO_SOLO           ,
      :COD_GRUPO_PROSPECTO     ,
      :NOMBRE_SOLO             ,
      :DOMICILIO               ,
      :GEO_X                   ,
      :GEO_Y                   ,
      :COD_PROSPECTO           ,
      :COD_PROVINCIA           ,
      :COD_LOCALIDAD           ,
      :COD_BARRIO              ,
      :FECHA_CIERRE_POSIBLE    ,
      :TIPO_PLAN_DISPONIBLE    ,
      :COD_PLAN_DISPONIBLE     ,
      :FORECAST                ,
      :MONTO_COTIZACION        ,
      :CANT_EMPLEADOS
  );

  SELECT P.RESULTADO, P.MENSAJE_ERROR, P.COD_MENSAJE_CLIENTE, P.COD_EVENTO, P.COD_RECLAMO
  FROM PROC_SET_MENSAJE_RECLAMO_MOVIL(
                :COD_CLIENTE_FIREBIRD,
                :COD_CATEGORIA_MENSAJE,
                :COD_USUARIO,
                :MENSAJE,
                :COD_VENDEDOR,
                :COD_COMERCIALIZADORA,
                :COD_RESULTADO_RECLAMO,
                :COD_RECLAMO,
                :COD_RECLAMO_SQLITE,
                NULL,
                NULL,
                NULL,
                NULL,
                NULL,
                NULL,
                :FECHA_HORA,
                :FECHA_HORA_AGENDA,
                :COD_PROSPECTO
  ) P
  INTO :RESULTADO, :MENSAJE_SALIDA, :COD_MENSAJE_CLIENTE, :COD_EVENTO, :COD_RECLAMO;

  IF (:RESULTADO <> 1) THEN
  BEGIN
    SALIDA = -1;
  END

  SELECT 'EXISTE' FROM GRUPOS_PROSPECTOS_CLIENTES CC
  WHERE CC.COD_GRUPO_PROSPECTO = :COD_GRUPO_PROSPECTO
  AND CC.COD_CLIENTE = :COD_CLIENTE_FIREBIRD and CC.COD_PROSPECTO = :COD_PROSPECTO
  INTO :TMP_STR;

  IF ((:TMP_STR IS NULL) OR (:TMP_STR <> 'EXISTE')) THEN
  BEGIN
    INSERT INTO GRUPOS_PROSPECTOS_CLIENTES (
      COD_GRUPO_PROSPECTO,
      COD_CLIENTE,
      COD_PROSPECTO,
      VALOR_REFERENCIA,
      CODIGO,
      FECHA_DATO,
      FECHA_REGISTRO
    ) VALUES (
      :COD_GRUPO_PROSPECTO,
      :COD_CLIENTE_FIREBIRD,
      :COD_PROSPECTO,
      :TELEFONO,
      (SELECT (MAX(CODIGO)+1) FROM GRUPOS_PROSPECTOS_CLIENTES),
      CURRENT_TIMESTAMP,
      CURRENT_TIMESTAMP
    );
  END

  UPDATE PROSPECTACION_MOVIL M SET
  M.FECHA_SINCRONIZACION = CURRENT_TIMESTAMP,
  M.COD_CLIENTE_FIREBIRD = :COD_CLIENTE_FIREBIRD,
  M.COD_PROSPECTO = :COD_PROSPECTO,
  M.COD_RECLAMO = :COD_RECLAMO
  WHERE M.COD_PROSPECTACION_MOVIL = :COD_PROSPECTACION_MOVIL;

  SUSPEND;

END^

SET TERM ; ^
