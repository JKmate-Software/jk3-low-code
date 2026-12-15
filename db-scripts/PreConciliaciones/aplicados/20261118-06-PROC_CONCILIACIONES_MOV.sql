-- Change: sync-futuro64-conciliacion (sin change de OpenSpec) | Task: 06 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 06 - PROC_CONCILIACIONES_MOV
-- Motivo: Une cupones por ITEM ademas de movimiento.
-- Origen: sincronizacion de FUTURO64 (192.168.101.85:C:\JAKEMATE\BASE\FUTURO64.FDB) a pedido del desarrollador, 2026-11-18. Sin change de OpenSpec.
-- Base destino: DESARROLLO (firebird-desarrollo). Ver docs/auditorias/conciliacion-bancaria/auditoria-conciliacion-bancaria.md.
-- Respaldo de la version actual de DESARROLLO: db-scripts/PreConciliaciones/rollback/06-PROC_CONCILIACIONES_MOV-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_CONCILIACIONES_MOV (
    COD_USUARIO_CONCILIA INTEGER,
    COD_CUENTA_CONCILIA INTEGER,
    FECHA_DESDE DATE,
    FECHA_HASTA DATE
)
RETURNS (
    CODIGO INTEGER,
    COD_CUENTA INTEGER,
    FECHA DATE,
    COMPROBANTE VARCHAR(60),
    LEYENDA VARCHAR(100),
    DETALLE VARCHAR(100),
    IMPORTE NUMERIC(13, 2),
    TIPO_SALDO VARCHAR(10),
    CONCILIA VARCHAR(1),
    FECHAEXTRACTO DATE,
    COD_MOVIMIENTO_FONDO INTEGER,
    TIPO_CUENTA VARCHAR(50),
    NUMERO_CUPON VARCHAR(25),
    NUMERO_TARJETA VARCHAR(25),
    COD_CHEQUE INTEGER,
    FECHA_COBRO DATE,
    COD_USUARIO INTEGER,
    CUOTA INTEGER,
    DETERCERO INTEGER,
    NRO_CUENTA VARCHAR(50),
    NRO_CHEQUE VARCHAR(50),
    ITEM INTEGER,
    COD_CUPON_TARJETA INTEGER,
    NRO_DOCUMENTO VARCHAR(30),
    COD_CLIENTE INTEGER,
    COD_PROVEEDOR INTEGER,
    COD_EMPLEADO INTEGER,
    TIPO_COMPROBANTE VARCHAR(100)
)
AS
DECLARE VARIABLE MOV_COD_CLIENTE INTEGER;
    DECLARE VARIABLE MOV_COD_PROVEEDOR INTEGER;
BEGIN
  FOR
     SELECT
         cF.CODIGO, CF.COD_CUENTA,M.FECHA,
           case
               when m.serie is not null then  cast(RTRIM(M.NRO_COMPROBANTE_fondo) || ' / ' ||  RTRIM(M.SERIE) as varchar(52))
               when m.serie is null then  cast(RTRIM(M.NRO_COMPROBANTE) as varchar(18))
           end AS COMPROBANTE,
          DM.LEYENDA,  cast (' ' as varchar(100)) AS Detalle,
           (case
               when (dm.haber = 0)  then cast(dm.debe as decimal(15,2))
               when (dm.debe = 0)   then cast(dm.haber as decimal(15,2))
           end) -
            COALESCE( (select sum(L.IMPORTE)
                       from LIST_CHEQUES_X_DET_MOVF(DM.COD_MOVIMIENTO_FONDO, DM.COD_CUENTA, DM.COD_USUARIO, DM.ITEM) L
                       where ((L.TIPO_CUENTA = 'Bancos' and  tipo_entrada = 'PROPIOS') or
                       ((L.TIPO_CUENTA <> 'Bancos' ) and tc.TIPO_COMPROBANTE<>'Pago' and tc.TIPO_COMPROBANTE<>'Acreditación de tarjeta'))
                       ),0) -
               COALESCE(  (select sum(CUU.IMPORTE)
                  from cupones_tarjetas CUU
                  inner join PLANES_TARJETAS pl on pl.COD_PLAN_TARJETA=cuu.COD_PLAN_TARJETA
                  WHERE CUU.COD_MOVIMIENTO = DM.COD_MOVIMIENTO_FONDO and pl.COD_CUENTA=cf.COD_CUENTA AND CUU.ITEM=DM.ITEM),0)
           as importe
           ,
           case
               when dm.haber = 0 then 'Debe'
               when dm.debe  = 0 then 'Haber'
           end as TIPO_SALDO
           , cast('N' as varchar(1)) as concilia
           , cast(null as date) AS FECHAEXTRACTO
          , DM.COD_MOVIMIENTO_FONDO ,
           cf.tipo_cuenta ,   cast(null as varchar(18)) as numero_cupon ,
           cast(null as varchar(18)) as numero_tarjeta
           , cast(null as varchar(15)) as cod_cheque
           , cast(null as date) as FECHA_COBRO, dm.cod_usuario, cast(0 as smallint) as cuota,
           0 as deTercero , cf.nro_cuenta, NULL , DM.ITEM, cast(NULL as INTEGER) as COD_CUPON_TARJETA
           , DM.COD_CLIENTE, DM.COD_PROVEEDOR, DM.COD_EMPLEADO, M.COD_CLIENTE, M.COD_PROVEEDOR
           ,
           (SELECT T.TIPO_COMPROBANTE FROM TIPOS_COMPROBANTES T WHERE T.COD_TIPO_COMPROBANTE= M.COD_TIPO_COMPROBANTE)
           FROM DET_MOVIMIENTOS_FONDOS DM
        inner join MOVIMIENTOS_FONDOS M on M.COD_MOVIMIENTO_FONDO=DM.COD_MOVIMIENTO_FONDO
        inner join TIPOS_COMP_USUARIOS_ASIG(:COD_USUARIO_CONCILIA) TC on TC.COD_TIPO_COMPROBANTE=M.COD_TIPO_COMPROBANTE
        inner join  CUENTAS_FONDOS CF on CF.COD_CUENTA = DM.COD_CUENTA
        WHERE
         M.FECHA BETWEEN :FECHA_DESDE AND :FECHA_HASTA
         AND CF.COD_CUENTA = :COD_CUENTA_CONCILIA
           and
          ( (case
               when (dm.haber = 0)  then cast(dm.debe as decimal(15,2))
               when (dm.debe = 0)   then cast(dm.haber as decimal(15,2))
           end)  -
            COALESCE((select sum(L.IMPORTE)
                       from LIST_CHEQUES_X_DET_MOVF(DM.COD_MOVIMIENTO_FONDO, DM.COD_CUENTA, DM.COD_USUARIO, DM.ITEM) L
                       where ((L.TIPO_CUENTA = 'Bancos' and  tipo_entrada = 'PROPIOS'
                       ) or
                       ((L.TIPO_CUENTA <> 'Bancos' ) and tc.TIPO_COMPROBANTE<>'Pago' and tc.TIPO_COMPROBANTE<>'Acreditación de tarjeta') )
                       ),0)  -
               COALESCE(  (select sum(CUU.IMPORTE)
                  from cupones_tarjetas CUU
                  inner join PLANES_TARJETAS pl on pl.COD_PLAN_TARJETA=cuu.COD_PLAN_TARJETA
                  WHERE CUU.COD_MOVIMIENTO = DM.COD_MOVIMIENTO_FONDO and pl.COD_CUENTA=cf.COD_CUENTA AND CUU.ITEM=DM.ITEM),0)) > 0
                        and tc.TIPO_COMPROBANTE <> 'Transferencia de fondos'
             AND M.COD_MOVIMIENTO_REVERTIDO IS NULL
             AND NOT EXISTS(SELECT 1 FROM MOVIMIENTOS_FONDOS F WHERE F.COD_MOVIMIENTO_REVERTIDO=M.COD_MOVIMIENTO_FONDO)

       INTO :CODIGO , :COD_CUENTA ,:FECHA ,:COMPROBANTE ,:LEYENDA ,:DETALLE ,:IMPORTE ,:TIPO_SALDO ,
            :CONCILIA ,:FECHAEXTRACTO ,:COD_MOVIMIENTO_FONDO ,:tipo_cuenta ,:NUMERO_CUPON ,:NUMERO_TARJETA ,
            :COD_CHEQUE ,:FECHA_COBRO ,:COD_USUARIO ,:CUOTA ,:DETERCERO ,:NRO_CUENTA ,:NRO_CHEQUE, :ITEM,
            :COD_CUPON_TARJETA
            , :COD_CLIENTE, :COD_PROVEEDOR, :COD_EMPLEADO, :MOV_COD_CLIENTE, :MOV_COD_PROVEEDOR, :TIPO_COMPROBANTE
  DO
  BEGIN
        NRO_DOCUMENTO=NULL;
        IF (:COD_CLIENTE IS NOT NULL) THEN
            SELECT CL.NRO_DOCUMENTO FROM CLIENTES CL WHERE CL.COD_CLIENTE=:COD_CLIENTE
            INTO :NRO_DOCUMENTO;
        ELSE IF (:COD_PROVEEDOR IS NOT NULL) THEN
            SELECT P.CUIT FROM PROVEEDORES P WHERE P.COD_PROVEEDOR=:COD_PROVEEDOR
            INTO :NRO_DOCUMENTO;
        ELSE IF (:COD_EMPLEADO IS NOT NULL) THEN
            SELECT EMP.NRO_DOCUMENTO FROM EMPLEADOS EMP WHERE EMP.COD_EMPLEADO=:COD_EMPLEADO
            INTO :NRO_DOCUMENTO;
        ELSE IF (:MOV_COD_CLIENTE IS NOT NULL) THEN
        BEGIN
            SELECT CL.NRO_DOCUMENTO FROM CLIENTES CL WHERE CL.COD_CLIENTE=:MOV_COD_CLIENTE
            INTO :NRO_DOCUMENTO;
            COD_CLIENTE=:MOV_COD_CLIENTE;
        END
        ELSE IF (:MOV_COD_PROVEEDOR IS NOT NULL) THEN
        BEGIN
            SELECT P.CUIT FROM PROVEEDORES P WHERE P.COD_PROVEEDOR=:MOV_COD_PROVEEDOR
            INTO :NRO_DOCUMENTO;
            COD_PROVEEDOR=:MOV_COD_PROVEEDOR;
        END
    SUSPEND;
  END
END^

SET TERM ; ^
