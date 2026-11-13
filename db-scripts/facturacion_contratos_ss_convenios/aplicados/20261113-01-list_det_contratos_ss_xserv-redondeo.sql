-- Change: ap-fact-contratos-ss-redondeo-reparto-servicios | Task: 2.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
/*
  Change:   ap-fact-contratos-ss-redondeo-reparto-servicios
  Objeto:   LIST_DET_CONTRATOS_SS_XSERV (CREATE OR ALTER, misma firma)
  Destino:  DESARROLLO
  Rollback: db-scripts/facturacion_contratos_ss_convenios/rollback/01-list_det_contratos_ss_xserv-rollback.sql

  Nombre:      LIST_DET_CONTRATOS_SS_XSERV
  Descripción: Reparte el importe y el descuento de cada cuota periódica seleccionada en
               SEMI_FILTRO_FACT_CONVENIOS entre los servicios de su configuración
               (CUOTAS_PERIODICAS_SERVICIOS), en proporción al importe de cada servicio.
               Lo usa LIST_DET_TOTAL_CONTRATOS_SS (facturación de contratos SS).
  Última modificación: 2026-11-13 - Importes y descuentos por servicio redondeados a 2 decimales,
               sin coeficiente intermedio truncado (producto en DOUBLE PRECISION); la diferencia de redondeo la absorbe el
               servicio de mayor importe (a igualdad, el de mayor COD_SERVICIO), para que la
               suma por configuración cuadre con la cuota.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE LIST_DET_CONTRATOS_SS_XSERV (
    GENERADOR INTEGER,
    COD_CONTRATO INTEGER
)
RETURNS (
    COD_SERVICIO VARCHAR(50),
    IMPORTE NUMERIC(18, 3),
    DESCUENTO_APLICADO NUMERIC(18, 3)
)
AS
  DECLARE VARIABLE COD_CONFIGURACION INTEGER;
  DECLARE VARIABLE IMPORTE_CONFIG NUMERIC(18,3);
  DECLARE VARIABLE DESCUENTO_CONFIG NUMERIC(18,3);
  DECLARE VARIABLE TOTAL_SERV NUMERIC(18,3);
  DECLARE VARIABLE IMPORTE_SERV NUMERIC(18,3);
  DECLARE VARIABLE CANT_SERV INTEGER;
  DECLARE VARIABLE NRO_SERV INTEGER;
  DECLARE VARIABLE ACUM_IMPORTE NUMERIC(18,3);
  DECLARE VARIABLE ACUM_DESCUENTO NUMERIC(18,3);
BEGIN
    FOR
    SELECT S.COD_CONFIGURACION, SUM(S.MONTO), SUM(S.DESCUENTO_APLICADO)
    , (SELECT SUM(C.IMPORTE)
        FROM CUOTAS_PERIODICAS_SERVICIOS C
        WHERE C.COD_CONFIGURACION = S.COD_CONFIGURACION)
    FROM SEMI_FILTRO_FACT_CONVENIOS S
    WHERE S.GENERADOR = :GENERADOR AND S.SELECCION = 1 AND S.COD_CONTRATO_SS = :COD_CONTRATO
    GROUP BY S.COD_CONFIGURACION
    INTO :COD_CONFIGURACION, :IMPORTE_CONFIG, :DESCUENTO_CONFIG, :TOTAL_SERV
    DO
    BEGIN
        IMPORTE_CONFIG = ROUND(:IMPORTE_CONFIG, 2);
        DESCUENTO_CONFIG = ROUND(COALESCE(:DESCUENTO_CONFIG, 0), 2);

        IF (:IMPORTE_CONFIG > 0) THEN
        BEGIN
            IF (:TOTAL_SERV = 0) THEN
            BEGIN
                SELECT FIRST 1 C.COD_SERVICIO
                FROM CUOTAS_PERIODICAS_SERVICIOS C
                WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
                INTO :COD_SERVICIO;
                IMPORTE = :IMPORTE_CONFIG;
                DESCUENTO_APLICADO = :DESCUENTO_CONFIG;

                SUSPEND;
            END
            ELSE
            BEGIN
                SELECT COUNT(*)
                FROM CUOTAS_PERIODICAS_SERVICIOS C
                WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
                INTO :CANT_SERV;

                NRO_SERV = 0;
                ACUM_IMPORTE = 0;
                ACUM_DESCUENTO = 0;

                -- El último servicio del recorrido (mayor importe; a igualdad, mayor
                -- COD_SERVICIO) absorbe la diferencia de redondeo.
                FOR
                  SELECT C.COD_SERVICIO, C.IMPORTE
                  FROM CUOTAS_PERIODICAS_SERVICIOS C
                  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
                  ORDER BY C.IMPORTE, C.COD_SERVICIO
                  INTO :COD_SERVICIO, :IMPORTE_SERV
                DO
                BEGIN
                  NRO_SERV = :NRO_SERV + 1;

                  IF (:NRO_SERV = :CANT_SERV) THEN
                  BEGIN
                    IMPORTE = :IMPORTE_CONFIG - :ACUM_IMPORTE;
                    DESCUENTO_APLICADO = :DESCUENTO_CONFIG - :ACUM_DESCUENTO;
                  END
                  ELSE
                  BEGIN
                    -- Producto en DOUBLE PRECISION: NUMERIC(18,3) * NUMERIC(18,3) desborda
                    -- (Integer overflow) con montos de ~10^7.
                    IMPORTE = ROUND(CAST(:IMPORTE_CONFIG AS DOUBLE PRECISION) * :IMPORTE_SERV / :TOTAL_SERV, 2);
                    DESCUENTO_APLICADO = ROUND(CAST(:DESCUENTO_CONFIG AS DOUBLE PRECISION) * :IMPORTE_SERV / :TOTAL_SERV, 2);
                  END

                  ACUM_IMPORTE = :ACUM_IMPORTE + :IMPORTE;
                  ACUM_DESCUENTO = :ACUM_DESCUENTO + :DESCUENTO_APLICADO;

                  SUSPEND;
                END
            END
        END
    END
END^

SET TERM ; ^
