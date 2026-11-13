-- Rollback de 10-PROC_PROCESAR_PAGOS_YF_DET_COMP.sql (change ap-tarea-6768-nc-descuento-prorrateo-conceptos)
-- Versión vigente en DESARROLLO extraída con extract_ddl el 2026-11-11, antes de aplicar el change.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_PROCESAR_PAGOS_YF_DET_COMP (
    COD_TRANSACCION INTEGER,
    AGRUPAR_CUOTAS SMALLINT,
    COD_TALONARIO_FC INTEGER,
    NRO_COMPROBANTE_FAC VARCHAR(15),
    COD_PROPUESTA INTEGER,
    COD_CAT_IVA INTEGER,
    COD_GASTO INTEGER,
    COD_GASTO_CUOTA VARCHAR(50),
    COD_CATEGORIA_DESCUENTO INTEGER,
    PGASTOS_AUX DOUBLE PRECISION,
    PPUNITORIO_AUX DOUBLE PRECISION
)
RETURNS (
    RESULTADO INTEGER,
    SALIDA VARCHAR(100),
    CODIGO INTEGER,
    CUOTA INTEGER,
    PAGO INTEGER,
    DESCRIPCION_DET VARCHAR(80),
    MONTO NUMERIC(18, 2),
    CANCELA NUMERIC(18, 2),
    CAPITAL NUMERIC(18, 2),
    INTERES NUMERIC(18, 2),
    PUNITORIO NUMERIC(18, 2),
    GASTOS NUMERIC(18, 2),
    DESCUENTO NUMERIC(18, 2),
    TOTAL NUMERIC(18, 2),
    TABLA VARCHAR(50),
    COTIZACION NUMERIC(18, 5),
    ERROR VARCHAR(1000),
    COD_PLAN_VENTA INTEGER,
    COD_DETALLE INTEGER,
    TIPO_DETALLE VARCHAR(100),
    GASTOS_AUX_SAL DOUBLE PRECISION,
    PUNITORIO_AUX_SAL DOUBLE PRECISION,
    MONTO_PAGO_CAP DOUBLE PRECISION,
    COEFICI DOUBLE PRECISION,
    TOTAL_IMPUTA_CUOTA DOUBLE PRECISION,
    MONTO_IMPUTADO DOUBLE PRECISION,
    MONTO_IMPUTADO2 DOUBLE PRECISION
)
AS
DECLARE VARIABLE COD_ARTICULO VARCHAR(50);
  DECLARE VARIABLE IMPORTE_DET DOUBLE PRECISION;
  DECLARE VARIABLE PAGO_INTERES DOUBLE PRECISION;
  DECLARE VARIABLE SALDO DOUBLE PRECISION;
--  DECLARE VARIABLE MONTO_IMPUTADO DOUBLE PRECISION;
  DECLARE VARIABLE MIN_FECHA_CUOTA DATE;
  DECLARE VARIABLE MAX_FECHA_HASTA DATE;
  DECLARE VARIABLE TXT_PERIODO VARCHAR(50);
BEGIN
    IF (COALESCE(:AGRUPAR_CUOTAS,0) =0) THEN
    BEGIN --caso q estubo siempre
        FOR
            SELECT   CODIGO  , CUOTA  , PAGO,  S.CANCELA + S.DESCUENTO
            ,S.PUNITORIO  , S.GASTOS,      S.DESCUENTO
                   ,COTIZACION  , S.TABLA
            FROM SEMI_PAGOS_MOSTRADOR S
            WHERE S.SELECCION = 1
            AND S.COD_TRANSACCION = :COD_TRANSACCION
            AND S.NRO_COMPROBANTE_FACTURACION IS NULL
            INTO :CODIGO  , :CUOTA  , :PAGO,  :MONTO_PAGO_CAP,
            :PUNITORIO, :GASTOS,   :DESCUENTO  ,
            :COTIZACION, :TABLA
        DO
        BEGIN

            IF (:GASTOS > :PGASTOS_AUX) THEN
            BEGIN
              GASTOS = :PGASTOS_AUX;
              GASTOS_AUX_SAL= 0;
            END
            ELSE
            BEGIN
              GASTOS_AUX_SAL=:PGASTOS_AUX - :GASTOS;
            END

            IF (:PUNITORIO > :PPUNITORIO_AUX) THEN
            BEGIN
              PUNITORIO = :PPUNITORIO_AUX;
              PUNITORIO_AUX_SAL= 0;
            END
            ELSE
            BEGIN
              PUNITORIO_AUX_SAL=:PPUNITORIO_AUX - :PUNITORIO;
            END


            MONTO_PAGO_CAP= :MONTO_PAGO_CAP - :PUNITORIO - :GASTOS;

            IF (:TABLA = 'CUOTAS_PERIODICAS' ) THEN
            BEGIN
              FOR
                SELECT COD_ARTICULO, IMPORTE_ART, DESCRIPCION
                FROM PROC_GENERAR_DETALLES_CONFIG(:CODIGO, :MONTO_PAGO_CAP)
                INTO :COD_ARTICULO , :IMPORTE_DET, :DESCRIPCION_DET
              DO
              BEGIN
                EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (
                 :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                 :COD_ARTICULO ,  :IMPORTE_DET,
                 :COD_PROPUESTA, 1, :COD_CAT_IVA );
              END
            END
            ELSE
            BEGIN
             if (:MONTO_PAGO_CAP >0) then
             begin
              SELECT C.TOTAL
              FROM CUOTAS C
              WHERE C.COD_CREDITO = :CODIGO
              AND C.CUOTA = :CUOTA
              AND C.PAGO = :PAGO
              INTO :TOTAL_IMPUTA_CUOTA;

              IF (:MONTO_PAGO_CAP< :TOTAL_IMPUTA_CUOTA) THEN
              BEGIN
                COEFICI = CAST(CAST( :MONTO_PAGO_CAP AS DOUBLE PRECISION) / CAST( :TOTAL_IMPUTA_CUOTA AS DOUBLE PRECISION) AS DOUBLE PRECISION);
              END
              ELSE
              BEGIN
                COEFICI =1;
              END


              FOR
                SELECT COD_ARTICULO, CAST(CAST( TOTAL AS DOUBLE PRECISION)  * CAST(:COTIZACION  AS DOUBLE PRECISION) * CAST(:COEFICI AS DOUBLE PRECISION) AS DOUBLE PRECISION)
                FROM DAR_INTERES_CUOTA(:CODIGO,:CUOTA,:PAGO)
                INTO :COD_ARTICULO, :IMPORTE_DET
              DO
              BEGIN
                EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (
                 :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                 :COD_ARTICULO ,  :IMPORTE_DET,
                 :COD_PROPUESTA, 1, :COD_CAT_IVA );
              END


              FOR
                SELECT  ERROR ,COD_PLAN_VENTA ,COD_DETALLE ,
                     CAST(CAST( MONTO_IMPUTADO   AS DOUBLE PRECISION) *
                     CAST( :COTIZACION  AS DOUBLE PRECISION)*
                     CAST( :COEFICI AS DOUBLE PRECISION) AS DOUBLE PRECISION)
                FROM PROC_IMPUTAR_CUOTAS_PLANES3(:CODIGO,:CUOTA,:PAGO)
                INTO :ERROR ,:COD_PLAN_VENTA ,:COD_DETALLE ,
                      :MONTO_IMPUTADO
              DO
              BEGIN

                IF (:ERROR <> '' AND :ERROR IS NOT NULL) THEN
                BEGIN
                  SUSPEND;
                  EXIT;
                END

                SELECT CASE
                         WHEN D.COD_SERVICIO IS NOT NULL THEN 'ARTICULOS'
                         WHEN D.COD_CAT_RECARGO IS NOT NULL THEN 'RECARGOS'
                         WHEN D.COD_CAT_DESCUENTO IS NOT NULL THEN 'DESCUENTOS'
                         WHEN D.COD_GASTO  IS NOT NULL THEN 'GASTOS'
                         WHEN D.COD_IMPUESTO IS NOT NULL THEN 'IMPUESTOS'
                       END,
                       COALESCE( COD_SERVICIO ,COD_CAT_RECARGO ,
                       COD_CAT_DESCUENTO, D.COD_CAT_GASTO, D.COD_IMPUESTO)

                FROM DET_PLANES_VENTAS D
                WHERE D.COD_PLAN_VENTA = :COD_PLAN_VENTA
                AND D.COD_DETALLE = :COD_DETALLE
                INTO :TIPO_DETALLE , :COD_ARTICULO;

                IF (:TIPO_DETALLE = 'ARTICULOS') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA, 1, :COD_CAT_IVA );
                END

                IF (:TIPO_DETALLE = 'GASTOS') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_GASTO (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA,   :COD_CAT_IVA );
                END

                IF (:TIPO_DETALLE = 'DESCUENTO') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSERT_DET_COMPR_DESC_PLAN (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA,   :COD_CAT_IVA , :COD_PLAN_VENTA);
                END

                IF (:TIPO_DETALLE = 'RECARGOS') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSE_DET_COMPR_RECAR_PLAN (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA,   :COD_CAT_IVA , :COD_PLAN_VENTA);
                END
              END
             end
            END

            IF (:PUNITORIO >0 ) THEN
            BEGIN
                  IF (:COD_GASTO IS NULL) THEN
                  BEGIN
                    ERROR= 'FALTA EL PARAMETRO COD_GASTO ';
                    SUSPEND;
                    EXIT;
                  END

                  EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_GASTO (
                        :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                        :COD_GASTO ,  :PUNITORIO,
                        :COD_PROPUESTA,   :COD_CAT_IVA );

                  IF(:TABLA = 'CUOTAS_PERIODICAS') THEN
                  BEGIN
                    UPDATE CUOTAS_PERIODICAS  C
                    SET C.PUNITORIO =
                    cast(cast(:PUNITORIO as DOUBLE PRECISION)/cast( :COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION)
                    WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                    AND C.PAGO = :PAGO;
                  END
                  ELSE
                  BEGIN
                    UPDATE CUOTAS C
                    SET C.PUNITORIO = cast(cast(:PUNITORIO as DOUBLE PRECISION)/ cast(:COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION)
                    WHERE C.COD_CREDITO  = :CODIGO
                    AND C.CUOTA = :CUOTA
                    AND C.PAGO = :PAGO;
                  END
            END
            -- FALTA LOS PUNITORIOS Y DESCUENTOS QUE NO SE FACTURAN

            -- desde aqui
            IF (:GASTOS >0 ) THEN
            BEGIN
              IF (:COD_GASTO_CUOTA IS NULL) THEN
              BEGIN
                ERROR= 'FALTA EL PARAMETRO DEL ARTICULO GASTO EN EL PERFIL';
                SUSPEND;
                EXIT;
              END

              EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (
                    :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                    :COD_GASTO_CUOTA ,  :GASTOS ,
                    :COD_PROPUESTA,   1,:COD_CAT_IVA );

              IF(:TABLA = 'CUOTAS_PERIODICAS') THEN
              BEGIN
                    UPDATE CUOTAS_PERIODICAS  C
                    SET C.GASTOS = cast(cast(:GASTOS as DOUBLE PRECISION) / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                    WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                    AND C.PAGO = :PAGO;
              END
              ELSE
              BEGIN
                    UPDATE CUOTAS C
                    SET C.GASTOS = cast(cast(:GASTOS as DOUBLE PRECISION) / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                    WHERE C.COD_CREDITO  = :CODIGO
                    AND C.CUOTA = :CUOTA
                    AND C.PAGO = :PAGO;
              END
            END

            IF (:DESCUENTO >0 ) THEN
            BEGIN
              IF (:COD_CATEGORIA_DESCUENTO IS NULL) THEN
              BEGIN
                ERROR= 'FALTA EL PARAMETRO DE CATEGORIA_DESCUENTO ';
                SUSPEND;
                EXIT;
              END

              --Seba reemplazar para q ingrese el descuento en el comporbante NC
              EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_DESCU  (
                    :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC  ,
                     :COD_CATEGORIA_DESCUENTO,  :DESCUENTO,
                    :COD_CAT_IVA,     :COD_ARTICULO );

              IF(:TABLA = 'CUOTAS_PERIODICAS') THEN
              BEGIN
                    UPDATE CUOTAS_PERIODICAS  C
                    SET C.DESCUENTO = cast(cast(:DESCUENTO as DOUBLE PRECISION)
                    / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                    WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                    AND C.PAGO = :PAGO;
              END
              ELSE
              BEGIN
                    UPDATE CUOTAS C
                    SET C.DESCUENTO = cast(cast(:DESCUENTO as DOUBLE PRECISION)
                    / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                    WHERE C.COD_CREDITO  = :CODIGO
                    AND C.CUOTA = :CUOTA
                    AND C.PAGO = :PAGO;
              END

            END

        END
    END
    else
    begin
      --- Agrupado
        FOR
            SELECT S.CODIGO, SUM(S.CANCELA + S.DESCUENTO)
                , SUM(S.PUNITORIO), SUM(S.GASTOS), SUM(S.DESCUENTO)
                , S.COTIZACION, S.TABLA, MIN(S.FECHA_CUOTA), MAX(S.FECHA_HASTA)
            FROM SEMI_PAGOS_MOSTRADOR S
            WHERE S.SELECCION = 1
                AND S.COD_TRANSACCION = :COD_TRANSACCION
                AND S.NRO_COMPROBANTE_FACTURACION IS NULL
                AND S.TABLA='CUOTAS_PERIODICAS'
            GROUP BY S.CODIGO, S.COTIZACION, S.TABLA
            INTO :CODIGO, :MONTO_PAGO_CAP,
                :PUNITORIO, :GASTOS, :DESCUENTO
                , :COTIZACION, :TABLA, :MIN_FECHA_CUOTA, :MAX_FECHA_HASTA
        DO
        BEGIN

            TXT_PERIODO= (SELECT FECHA_SALIDA FROM FORMATO_FECHA_NUEVO(:MIN_FECHA_CUOTA,'DDMMAAAA'))
                        ||'-'||(SELECT FECHA_SALIDA FROM FORMATO_FECHA_NUEVO(:MAX_FECHA_HASTA,'DDMMAAAA'));
            TXT_PERIODO= 'Priodo: '||:TXT_PERIODO;
/*
--No se para q sirve esto
            IF (:GASTOS > :GASTOS_AUX_SAL) THEN
            BEGIN
              GASTOS = :GASTOS_AUX_SAL;
              GASTOS_AUX_SAL= 0;
            END
            ELSE
            BEGIN
              GASTOS_AUX_SAL=:GASTOS_AUX_SAL - :GASTOS;
            END

            IF (:PUNITORIO > :PUNITORIO_AUX_SAL) THEN
            BEGIN
              PUNITORIO = :PUNITORIO_AUX_SAL;
              PUNITORIO_AUX_SAL= 0;
            END
            ELSE
            BEGIN
              PUNITORIO_AUX_SAL=:PUNITORIO_AUX_SAL - :PUNITORIO;
            END
--fin no se pa q sirve esto
*/
            MONTO_PAGO_CAP= :MONTO_PAGO_CAP - :PUNITORIO - :GASTOS;

            FOR
            SELECT COD_ARTICULO, IMPORTE_ART, DESCRIPCION
            FROM PROC_GENERAR_DETALLES_CONFIG(:CODIGO, :MONTO_PAGO_CAP)
            INTO :COD_ARTICULO , :IMPORTE_DET, :DESCRIPCION_DET
            DO
            BEGIN
                EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE(:COD_TALONARIO_FC, :NRO_COMPROBANTE_FAC
                    , :COD_ARTICULO, :IMPORTE_DET, :COD_PROPUESTA, 1, :COD_CAT_IVA );
            END

            IF (:GASTOS >0 ) THEN
            BEGIN
                IF (:COD_GASTO_CUOTA IS NULL) THEN
                BEGIN
                    ERROR= 'FALTA EL PARAMETRO DEL ARTICULO GASTO EN EL PERFIL';
                    SUSPEND;
                    EXIT;
                END

                EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (:COD_TALONARIO_FC, :NRO_COMPROBANTE_FAC,
                    :COD_GASTO_CUOTA,  :GASTOS, :COD_PROPUESTA, 1, :COD_CAT_IVA );
            END

            IF (:PUNITORIO >0 ) THEN
            BEGIN
                IF (:COD_GASTO IS NULL) THEN
                BEGIN
                    ERROR= 'FALTA EL PARAMETRO COD_GASTO ';
                    SUSPEND;
                    EXIT;
                END
                EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_GASTO (:COD_TALONARIO_FC, :NRO_COMPROBANTE_FAC,
                    :COD_GASTO ,  :PUNITORIO, :COD_PROPUESTA,   :COD_CAT_IVA );
            END

            IF (:DESCUENTO >0 ) THEN
            BEGIN
              IF (:COD_CATEGORIA_DESCUENTO IS NULL) THEN
              BEGIN
                ERROR= 'FALTA EL PARAMETRO DE CATEGORIA_DESCUENTO ';
                SUSPEND;
                EXIT;
              END
              EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_DESCU  (:COD_TALONARIO_FC, :NRO_COMPROBANTE_FAC  ,
                     :COD_CATEGORIA_DESCUENTO, :DESCUENTO, :COD_CAT_IVA,     :COD_ARTICULO );
            END

        --Modifico su detalle e indico su periodo
            UPDATE DET_COMPROBANTES D SET D.DETALLE=:TXT_PERIODO||' '||D.DETALLE
                WHERE D.COD_TALONARIO=:COD_TALONARIO_FC AND D.NRO_COMPROBANTE=:NRO_COMPROBANTE_FAC;
            UPDATE DET_COMPROBANTES_GASTOS G SET G.DETALLE=SUBSTRING((:TXT_PERIODO||' '||G.DETALLE) FROM 1 FOR 50)
                WHERE G.COD_TALONARIO=:COD_TALONARIO_FC AND G.NRO_COMPROBANTE=:NRO_COMPROBANTE_FAC;
            UPDATE DET_COMPROBANTES_DESCUENTOS E SET E.DETALLE=SUBSTRING((:TXT_PERIODO||' '||E.DETALLE) FROM 1 FOR 50)
                WHERE E.COD_TALONARIO=:COD_TALONARIO_FC AND E.NRO_COMPROBANTE=:NRO_COMPROBANTE_FAC;
        END --Fin Sumrizar Agrupado

     --recorro las cuotas actualizo algunos valores y en caso de ser Creditos inserto su detalle a la factura
        FOR
            SELECT   CODIGO  , CUOTA  , PAGO,  S.CANCELA + S.DESCUENTO
                ,S.PUNITORIO  , S.GASTOS,      S.DESCUENTO
                   ,COTIZACION  , S.TABLA
            FROM SEMI_PAGOS_MOSTRADOR S
            WHERE S.SELECCION = 1
            AND S.COD_TRANSACCION = :COD_TRANSACCION
            AND S.NRO_COMPROBANTE_FACTURACION IS NULL
            INTO :CODIGO  , :CUOTA  , :PAGO,  :MONTO_PAGO_CAP,
            :PUNITORIO, :GASTOS,   :DESCUENTO  ,
            :COTIZACION, :TABLA
        DO
        BEGIN
            IF (:GASTOS > :PGASTOS_AUX) THEN
            BEGIN
              GASTOS = :PGASTOS_AUX;
              GASTOS_AUX_SAL= 0;
            END
            ELSE
            BEGIN
              GASTOS_AUX_SAL=:PGASTOS_AUX - :GASTOS;
            END

            IF (:PUNITORIO > :PPUNITORIO_AUX) THEN
            BEGIN
              PUNITORIO = :PPUNITORIO_AUX;
              PUNITORIO_AUX_SAL= 0;
            END
            ELSE
            BEGIN
              PUNITORIO_AUX_SAL=:PPUNITORIO_AUX - :PUNITORIO;
            END

            MONTO_PAGO_CAP= :MONTO_PAGO_CAP - :PUNITORIO - :GASTOS;

            IF (:TABLA = 'CUOTAS_PERIODICAS' ) THEN
            BEGIN
                IF (:PUNITORIO >0 ) THEN
                      UPDATE CUOTAS_PERIODICAS C SET C.PUNITORIO = cast(cast(:PUNITORIO as DOUBLE PRECISION)
                            /cast( :COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION)
                      WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                            AND C.PAGO = :PAGO;

                IF (:GASTOS >0 ) THEN
                      UPDATE CUOTAS_PERIODICAS C SET C.GASTOS = cast(cast(:GASTOS as DOUBLE PRECISION)
                            / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                      WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                            AND C.PAGO = :PAGO;

                IF (:DESCUENTO >0 ) THEN
                      UPDATE CUOTAS_PERIODICAS C SET C.DESCUENTO = cast(cast(:DESCUENTO as DOUBLE PRECISION)
                            / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                      WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                            AND C.PAGO = :PAGO;
            END
            ELSE
            BEGIN
              FOR
                SELECT COD_ARTICULO, TOTAL   * :COTIZACION
                FROM DAR_INTERES_CUOTA(:CODIGO,:CUOTA,:PAGO)
                INTO :COD_ARTICULO, :IMPORTE_DET
              DO
              BEGIN
                EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (
                 :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                 :COD_ARTICULO ,  :IMPORTE_DET,
                 :COD_PROPUESTA, 1, :COD_CAT_IVA );
              END

              FOR
                SELECT  --ERROR ,
                  COD_PLAN_VENTA ,COD_DETALLE ,
                      TOTAL  * :COTIZACION
                FROM PROC_IMPORTE_CUOTAS_CRED(:CODIGO,:CUOTA,:PAGO)
                INTO --:ERROR ,
                  :COD_PLAN_VENTA ,:COD_DETALLE ,
                      :MONTO_IMPUTADO
              DO
              BEGIN
                IF (:ERROR <> '' AND :ERROR IS NOT NULL) THEN
                BEGIN
                  SUSPEND;
                  EXIT;
                END

                SELECT CASE
                         WHEN D.COD_SERVICIO IS NOT NULL THEN 'ARTICULOS'
                         WHEN D.COD_CAT_RECARGO IS NOT NULL THEN 'RECARGOS'
                         WHEN D.COD_CAT_DESCUENTO IS NOT NULL THEN 'DESCUENTOS'
                         WHEN D.COD_GASTO  IS NOT NULL THEN 'GASTOS'
                         WHEN D.COD_IMPUESTO IS NOT NULL THEN 'IMPUESTOS'
                       END,
                       COALESCE( COD_SERVICIO ,COD_CAT_RECARGO ,
                       COD_CAT_DESCUENTO, D.COD_CAT_GASTO, D.COD_IMPUESTO)

                FROM DET_PLANES_VENTAS D
                WHERE D.COD_PLAN_VENTA = :COD_PLAN_VENTA
                AND D.COD_DETALLE = :COD_DETALLE
                INTO :TIPO_DETALLE , :COD_ARTICULO;

                IF (:TIPO_DETALLE = 'ARTICULOS') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA, 1, :COD_CAT_IVA );
                END

                IF (:TIPO_DETALLE = 'GASTOS') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_GASTO (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA,   :COD_CAT_IVA );
                END

                IF (:TIPO_DETALLE = 'DESCUENTO') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSERT_DET_COMPR_DESC_PLAN (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA,   :COD_CAT_IVA , :COD_PLAN_VENTA);
                END

                IF (:TIPO_DETALLE = 'RECARGOS') THEN
                BEGIN
                  EXECUTE PROCEDURE PROC_INSE_DET_COMPR_RECAR_PLAN (
                  :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                  :COD_ARTICULO ,  :MONTO_IMPUTADO,
                  :COD_PROPUESTA,   :COD_CAT_IVA , :COD_PLAN_VENTA);
                END
              END

              IF (:PUNITORIO >0 ) THEN
              BEGIN
                      IF (:COD_GASTO IS NULL) THEN
                      BEGIN
                        ERROR= 'FALTA EL PARAMETRO COD_GASTO ';
                        SUSPEND;
                        EXIT;
                      END

                      EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_GASTO (
                            :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                            :COD_GASTO ,  :PUNITORIO,
                            :COD_PROPUESTA,   :COD_CAT_IVA );

                        UPDATE CUOTAS C
                        SET C.PUNITORIO = cast(cast(:PUNITORIO as DOUBLE PRECISION)/ cast(:COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION)
                        WHERE C.COD_CREDITO  = :CODIGO
                        AND C.CUOTA = :CUOTA
                        AND C.PAGO = :PAGO;
              END

              IF (:GASTOS >0 ) THEN
              BEGIN
                  IF (:COD_GASTO_CUOTA IS NULL) THEN
                  BEGIN
                    ERROR= 'FALTA EL PARAMETRO DEL ARTICULO GASTO EN EL PERFIL';
                    SUSPEND;
                    EXIT;
                  END

                  EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE (
                        :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC ,
                        :COD_GASTO_CUOTA ,  :GASTOS ,
                        :COD_PROPUESTA,   1,:COD_CAT_IVA );

                        UPDATE CUOTAS C
                        SET C.GASTOS = cast(cast(:GASTOS as DOUBLE PRECISION) / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                        WHERE C.COD_CREDITO  = :CODIGO
                        AND C.CUOTA = :CUOTA
                        AND C.PAGO = :PAGO;
              END

              IF (:DESCUENTO >0 ) THEN
              BEGIN
                  IF (:COD_CATEGORIA_DESCUENTO IS NULL) THEN
                  BEGIN
                    ERROR= 'FALTA EL PARAMETRO DE CATEGORIA_DESCUENTO ';
                    SUSPEND;
                    EXIT;
                  END

                  --Seba reemplazar para q ingrese el descuento en el comporbante NC
                  EXECUTE PROCEDURE PROC_INSERT_DET_COMPRO_DESCU  (
                        :COD_TALONARIO_FC  ,     :NRO_COMPROBANTE_FAC  ,
                         :COD_CATEGORIA_DESCUENTO,  :DESCUENTO,
                        :COD_CAT_IVA,     :COD_ARTICULO );

                  UPDATE CUOTAS C SET C.DESCUENTO = cast(cast(:DESCUENTO as DOUBLE PRECISION)
                        / cast(:COTIZACION as DOUBLE PRECISION)as DOUBLE PRECISION)
                  WHERE C.COD_CREDITO  = :CODIGO
                        AND C.CUOTA = :CUOTA
                        AND C.PAGO = :PAGO;
              END
            END --Fin Tabla Cuotas Periodicas
        END --For detalle cuota pago

    end

    SELECT RESULTADO
    FROM PROC_ACT_TOTAL_COMPRO_DE_DET(:COD_TALONARIO_FC ,   :NRO_COMPROBANTE_FAC)
    INTO :RESULTADO;

    SUSPEND;
END^

SET TERM ; ^
