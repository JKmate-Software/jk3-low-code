/*
  Change: rg-ticket-75594-cta-cte-prov-imputacion-fecha-pago | Task 4.5 | Ticket 75594
  Bases: flores-test primero, despues Flores produccion. Lo aplica el desarrollador a mano.
  Lleva DET_CTA_CTE_PROV_IMPUTACION a la version de DESARROLLO (= Plenitud), extract_ddl 2026-12-11:
  suma la salida COD_MOVIMIENTO_FONDO_CUOTA (movimiento que pago la cuota). Unico dependiente en
  Flores: CTA_CTE_PROVEEDOR_IMPUTACION (stub de flores-03).
  Destructivo: rollback en otras-bases/rollback/flores-det-cta-cte-prov-imputacion-rollback.sql (task 4.1).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE DET_CTA_CTE_PROV_IMPUTACION (
    FECHA_DESDE DATE,
    FECHA_HASTA DATE,
    COD_CREDITO_PROVEEDOR INTEGER,
    COD_MOVIMIENTO_FONDO INTEGER,
    COD_USUARIO INTEGER,
    FILTRO_EMPRESA INTEGER
)
RETURNS (
    TIPO_IMPUTACION VARCHAR(12),
    DEBE_HABER VARCHAR(5),
    CODIGO VARCHAR(10),
    FECHA DATE,
    NRO_COMPROBANTE VARCHAR(15),
    DEBE NUMERIC(18, 3),
    HABER NUMERIC(18, 3),
    MODALIDAD_PAGO VARCHAR(5),
    CONCEPTO VARCHAR(100),
    COD_MOVIMIENTO_FONDO_CUOTA INTEGER
)
AS
DECLARE VARIABLE COD_TALONARIO_CUOTA INTEGER;
DECLARE VARIABLE NRO_COMPROBANTE_CUOTA VARCHAR (15);
DECLARE VARIABLE COD_COMPROBANTE_PROVEEDOR VARCHAR (15);
DECLARE VARIABLE CUOTA INTEGER;
DECLARE VARIABLE PAGO INTEGER;
BEGIN
  if (:FILTRO_EMPRESA is null) then
  begin
    FILTRO_EMPRESA = -1;
  end
    IF (:COD_MOVIMIENTO_FONDO IS NULL) THEN
    BEGIN
       /* Es cuenta corriente*/
        FOR
            SELECT COD_CREDITO_PROVEEDOR, COD_MOVIMIENTO_FONDO, COD_TALONARIO, NRO_COMPROBANTE,
            COD_COMPROBANTE_PROVEEDOR, MONTO_PAGADO, CUOTA, PAGO
            FROM CUOTAS_PROVEEDORES
            WHERE COD_CREDITO_PROVEEDOR = :COD_CREDITO_PROVEEDOR
            AND FECHA_PAGO IS NOT NULL
            INTO :COD_CREDITO_PROVEEDOR, :COD_MOVIMIENTO_FONDO_CUOTA, :COD_TALONARIO_CUOTA,
            :NRO_COMPROBANTE_CUOTA, :COD_COMPROBANTE_PROVEEDOR, :HABER , :CUOTA, :PAGO
        DO
        BEGIN
            /*
            Aqui busco las cuotas imputadas
            por cada cuota muestro el comprobante que la imputa que pueden ser
            un movimiento de fondo (OP), o un comprobante de proveedor (NC) o
            un comprobante de saldo inicial
            */


            FECHA = NULL;

            IF (:COD_MOVIMIENTO_FONDO_CUOTA IS NOT NULL) THEN
            BEGIN
                SELECT M.FECHA, COALESCE(M.NRO_COMPROBANTE, M.NRO_COMPROBANTE_FONDO),
                0, T.CODIGO, 'Haber', 'Imputados', M.CONCEPTO
                FROM MOVIMIENTOS_FONDOS M
                INNER JOIN TIPOS_COMPRO_USU_ASIG T ON T.COD_TIPO_COMPROBANTE = M.COD_TIPO_COMPROBANTE  AND T.COD_USUARIO = :COD_USUARIO
                WHERE M.FECHA >= :FECHA_DESDE AND M.FECHA <= :FECHA_HASTA
                AND M.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO_CUOTA
                AND M.COD_MOVIMIENTO_REVERTIDO IS NULL
                and ((:FILTRO_EMPRESA = -1) OR (T.COD_EMPRESA = :FILTRO_EMPRESA))
                INTO :FECHA, :NRO_COMPROBANTE, :DEBE, :CODIGO, :DEBE_HABER,
                :TIPO_IMPUTACION, :CONCEPTO;
            END
            ELSE
            IF (:COD_COMPROBANTE_PROVEEDOR IS NOT NULL) THEN
            BEGIN
               for
                SELECT CP.FECHA, CP.NRO_COMPROBANTE, 0, T.CODIGO, 'Haber', 'Imputados', CP.CONCEPTO
                FROM COMPROBANTES_PROVEEDORES CP
                INNER JOIN TIPOS_COMPRO_USU_ASIG T ON T.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE  AND T.COD_USUARIO = :COD_USUARIO
--                INNER JOIN CUOTAS_PROVEEDORES CU ON CP.COD_COMPROBANTE_PROVEEDOR=CU.COD_COMPROBANTE_PROVEEDOR
                WHERE CP.COD_COMPROBANTE_PROVEEDOR = :COD_COMPROBANTE_PROVEEDOR
--                AND CU.COD_CREDITO_PROVEEDOR=:COD_CREDITO_PROVEEDOR
                AND CP.FECHA >= :FECHA_DESDE AND CP.FECHA <= :FECHA_HASTA
  --                AND CU.CUOTA =:CUOTA AND CU.PAGO =:PAGO
                and ((:FILTRO_EMPRESA = -1) OR (T.COD_EMPRESA = :FILTRO_EMPRESA))

                INTO :FECHA, :NRO_COMPROBANTE, :DEBE,  :CODIGO, :DEBE_HABER, :TIPO_IMPUTACION, :CONCEPTO
               do
               begin

               end
            END
            ELSE
            IF (:COD_TALONARIO_CUOTA IS NOT NULL AND :NRO_COMPROBANTE_CUOTA IS NOT NULL) THEN
            BEGIN
                SELECT C.FECHA, C.NRO_COMPROBANTE, 0, CU.MONTO_PAGADO, T.CODIGO, 'Haber', 'Imputados', C.CONCEPTO
                FROM CUOTAS_PROVEEDORES CU INNER JOIN COMPROBANTES C ON C.COD_TALONARIO = CU.COD_TALONARIO  AND C.NRO_COMPROBANTE = CU.NRO_COMPROBANTE
                INNER JOIN TIPOS_COMPRO_USU_ASIG T ON T.COD_TIPO_COMPROBANTE = C.COD_TIPO_COMPROBANTE  AND T.COD_USUARIO = :COD_USUARIO
                WHERE C.COD_TALONARIO = :COD_TALONARIO_CUOTA  AND C.NRO_COMPROBANTE = :NRO_COMPROBANTE_CUOTA
                AND C.FECHA >= :FECHA_DESDE AND C.FECHA <= :FECHA_HASTA AND CU.COD_CREDITO_PROVEEDOR=:COD_CREDITO_PROVEEDOR
                AND CU.CUOTA =:CUOTA AND CU.PAGO =:PAGO
                and ((:FILTRO_EMPRESA = -1) OR (T.COD_EMPRESA = :FILTRO_EMPRESA))

                INTO :FECHA, :NRO_COMPROBANTE, :DEBE, :HABER, :CODIGO, :DEBE_HABER, :TIPO_IMPUTACION, :CONCEPTO;
            END
            IF (FECHA IS NOT NULL) THEN
                SUSPEND; /*Se hace un suspend por cada comprobante que imputa*/
        END
    END
    ELSE
    BEGIN
        /* Es contado
        Aqui busco los comprobantes de pago de contado
        que deberian estar en movimientos de fondos.
        Importante: estos movimientos pueden tener o no un comprobante asociado
        */
        FOR
            SELECT M.FECHA, COALESCE(M.NRO_COMPROBANTE, M.NRO_COMPROBANTE_FONDO),
            0, M.TOTAL, T.CODIGO, 'Haber', 'Imputados', M.CONCEPTO
            FROM MOVIMIENTOS_FONDOS M
            INNER JOIN TIPOS_COMPRO_USU_ASIG T ON T.COD_TIPO_COMPROBANTE = M.COD_TIPO_COMPROBANTE AND T.COD_USUARIO = :COD_USUARIO
            WHERE M.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
            AND M.FECHA >= :FECHA_DESDE AND M.FECHA <= :FECHA_HASTA
            AND M.COD_MOVIMIENTO_REVERTIDO IS NULL
            and ((:FILTRO_EMPRESA = -1) OR (T.COD_EMPRESA = :FILTRO_EMPRESA))
            INTO :FECHA, :NRO_COMPROBANTE, :DEBE, :HABER, :CODIGO, :DEBE_HABER, :TIPO_IMPUTACION, :CONCEPTO
        DO
        BEGIN
            SUSPEND; /*Este suspend es para devolver el comprobante de pago*/
        END
    END
END^

SET TERM ; ^
