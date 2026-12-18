-- Change: dm-ticket-75773-sac-adjuntos-email-cierre | Task: 3.6 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-18
-- ALTER de PROC_INSERT_MENSAJE_RECLAMO (webservice GuardarTicketSac, solo lo usa abm/sac): misma firma.
-- Corrige que el FOR final usaba la salida COD_MENSAJE_CLIENTE como variable de recorrido, asi que el SP
-- devolvia el codigo de otro mensaje de la gestion (el ultimo recorrido, sin orden) en lugar del que acaba
-- de insertar. El SAC usa ese codigo para grabar los adjuntos y encolar las notificaciones.
-- Unico cambio: variable local V_COD_MENSAJE en el FOR. Mismo comportamiento en todo lo demas.
-- Inverso: rollback/alterar-proc-insert-mensaje-reclamo-cod-mensaje-rollback.sql

SET TERM ^ ;

/*
  Nombre:               PROC_INSERT_MENSAJE_RECLAMO
  Descripcion:          Graba un mensaje del SAC (MENSAJES_CLIENTES) y, si la categoria genera
                        reclamos, su detalle en la gestion (DET_RECLAMOS_CLIENTES), creando la gestion
                        (RECLAMOS) si no viene COD_RECLAMO. Propaga COD_PROPUESTA y
                        COD_SERVICIO_SEPELIO a todos los mensajes de la gestion. Devuelve el
                        COD_MENSAJE_CLIENTE insertado y la gestion.
  Ultima modificacion:  2026-12-18 - devuelve el COD_MENSAJE_CLIENTE insertado (el FOR lo pisaba)
*/
CREATE OR ALTER PROCEDURE PROC_INSERT_MENSAJE_RECLAMO (
    COD_CLIENTE INTEGER,
    COD_CATEGORIA_MENSAJE INTEGER,
    COD_USUARIO INTEGER,
    MENSAJE BLOB SUB_TYPE TEXT,
    COD_VENDEDOR INTEGER,
    COD_ENTIDAD INTEGER,
    COD_RESULTADO_RECLAMO INTEGER,
    COD_RECLAMO INTEGER,
    COD_EVENTO INTEGER,
    COD_ORIGEN_MENSAJE INTEGER,
    COD_USUARIO_DESTINO INTEGER,
    COD_AREA_USUARIO INTEGER,
    COD_SUCURSAL INTEGER,
    COD_PROPUESTA INTEGER,
    COSTO_RECLAMO NUMERIC(12, 3),
    MOTIVO_ANULACION BLOB SUB_TYPE TEXT,
    FECHA_HORA_AGENDA TIMESTAMP,
    COD_SERVICIO_SEPELIO INTEGER,
    SEMAFORO VARCHAR(50)
)
RETURNS (
    RESULTADO SMALLINT,
    COD_MENSAJE_CLIENTE INTEGER,
    COD_RECLAMO_RES INTEGER
)
AS
DECLARE VARIABLE GEN_RECLAMO SMALLINT;
DECLARE VARIABLE V_COD_MENSAJE INTEGER;
BEGIN
  COD_MENSAJE_CLIENTE = 0;

  IF (:COD_CATEGORIA_MENSAJE IS NOT NULL) THEN
    IF (:COD_CATEGORIA_MENSAJE <= 0) THEN
       COD_CATEGORIA_MENSAJE = NULL;

  IF (:COD_AREA_USUARIO <= 0) THEN
    COD_AREA_USUARIO = NULL;

  IF (:COD_CATEGORIA_MENSAJE IS NOT NULL) THEN
  BEGIN
    RESULTADO = 1;
    COD_MENSAJE_CLIENTE = GEN_ID(GEN_MENSAJES_CLIENTES,1);

    INSERT INTO MENSAJES_CLIENTES (
      COD_CLIENTE           ,  FECHA_HORA            ,
      COD_CATEGORIA_MENSAJE ,  COD_USUARIO           ,
      MENSAJE               ,  LEIDO                 ,
      COD_MENSAJE_CLIENTE   , COD_EVENTO,
      COD_ORIGEN_MENSAJE    , COD_USUARIO_DESTINO,
      COD_SUCURSAL, COD_AREA_USUARIO, COD_PROPUESTA, FECHA_HORA_AGENDA, COD_SERVICIO_SEPELIO, SEMAFORO)
      VALUES(:COD_CLIENTE, CURRENT_TIMESTAMP, :COD_CATEGORIA_MENSAJE,
      :COD_USUARIO, :MENSAJE, 0, :COD_MENSAJE_CLIENTE, :COD_EVENTO,
      :COD_ORIGEN_MENSAJE, :COD_USUARIO_DESTINO,
      :COD_SUCURSAL, :COD_AREA_USUARIO, :COD_PROPUESTA, :FECHA_HORA_AGENDA, :COD_SERVICIO_SEPELIO, :SEMAFORO);

    GEN_RECLAMO = NULL;

    SELECT  CASE
              WHEN  C.GENERA_RECLAMOS = 1 OR C.GENERA_SEGUIMIENTO_VENDEDOR = 1 THEN 1
              ELSE 0 END
    FROM CAT_MENSAJE C
    WHERE C.COD_CATEGORIA_MENSAJE = :COD_CATEGORIA_MENSAJE
    INTO :GEN_RECLAMO;

    IF (:GEN_RECLAMO IS NULL) THEN
    BEGIN
      GEN_RECLAMO = 0;
    END

    IF (:GEN_RECLAMO = 1) THEN
    BEGIN
      IF (:COD_RESULTADO_RECLAMO >= 0) THEN
      BEGIN
        IF (:COD_RECLAMO IS NULL) THEN
        BEGIN
          COD_RECLAMO = GEN_ID (GEN_RECLAMOS, 1);

          INSERT INTO RECLAMOS (
          COD_RECLAMO  ,  FECHA_HORA   ,
          COD_USUARIO  ,  COD_VENDEDOR )
          VALUES (:COD_RECLAMO, CURRENT_TIMESTAMP, :COD_USUARIO, :COD_VENDEDOR);
        END

        INSERT INTO DET_RECLAMOS_CLIENTES(
        COD_RECLAMO           ,  COD_RESULTADO_RECLAMO ,
        COD_MENSAJE_CLIENTE   ,  FECHA_ORDEN           ,
        COD_ENTIDAD           ,  COD_USUARIO_DESTINO,
        COSTO_RECLAMO, MOTIVO_ANULACION)
        VALUES(:COD_RECLAMO, :COD_RESULTADO_RECLAMO,
        :COD_MENSAJE_CLIENTE, CURRENT_TIMESTAMP,
        :COD_ENTIDAD, :COD_USUARIO_DESTINO,
        :COSTO_RECLAMO, :MOTIVO_ANULACION
        );

        -- Variable propia para el recorrido: COD_MENSAJE_CLIENTE es la salida y debe seguir siendo el
        -- mensaje recien insertado.
        FOR
          SELECT D.COD_MENSAJE_CLIENTE
          FROM DET_RECLAMOS_CLIENTES D
          WHERE D.COD_RECLAMO = :COD_RECLAMO
          INTO :V_COD_MENSAJE
        DO
        BEGIN
          UPDATE MENSAJES_CLIENTES M
          SET M.COD_PROPUESTA = :COD_PROPUESTA,
              M.COD_SERVICIO_SEPELIO = :COD_SERVICIO_SEPELIO
          WHERE M.COD_MENSAJE_CLIENTE = :V_COD_MENSAJE;
        END
      END
    END
  END

  COD_RECLAMO_RES = :COD_RECLAMO;

  SUSPEND;
END^

SET TERM ; ^
