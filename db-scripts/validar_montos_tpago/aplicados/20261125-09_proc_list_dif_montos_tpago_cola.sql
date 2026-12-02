-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.8 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.8 | Destino: DESARROLLO
   Script 09: PROC_LIST_DIF_MONTOS_TPAGO (MODIFICA, misma firma). Si el link tiene una
   actualizacion en curso (ultimo intento PENDIENTE o EN_PROCESO), la fila sale con
   PERMITE_ACTUALIZAR = 0 y el motivo, para no volver a encolarla (design.md D9).
   Requiere el script 08.
   Estado previo: rollback/09_proc_list_dif_montos_tpago_cola-rollback.sql
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_DIF_MONTOS_TPAGO (
    P_DIAS INTEGER
)
RETURNS (
    COD_CONFIGURACION INTEGER,
    COD_CLIENTE INTEGER,
    NOMBRE VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    IMPORTE_CONTRATO DECIMAL(18, 3),
    COD_LINK_TPAGO INTEGER,
    LINK_ALIAS VARCHAR(20),
    MONTO_LINK DECIMAL(18, 3),
    DIFERENCIA DECIMAL(18, 3),
    CANT_LINKS_VIG INTEGER,
    CANT_CONTRATOS_ACT INTEGER,
    PERMITE_ACTUALIZAR SMALLINT,
    MOTIVO_BLOQUEO VARCHAR(200),
    ULT_FECHA_ACT TIMESTAMP,
    ULT_ESTADO_ACT VARCHAR(30)
)
AS
DECLARE VARIABLE V_DIAS INTEGER;
DECLARE VARIABLE V_CONTRATO_ACTIVO SMALLINT;
DECLARE VARIABLE V_ULT_LOTE INTEGER;
BEGIN
  /* Nombre: PROC_LIST_DIF_MONTOS_TPAGO
     Descripcion: contratos cobrados por TPago en los ultimos P_DIAS dias (cuota imputada con un
       comprobante de tipo CODIGO = 'TPAGO', design.md D2) cuyo IMPORTE difiere del MONTO de la
       suscripcion TPago vigente del cliente. Una fila por contrato, con PERMITE_ACTUALIZAR /
       MOTIVO_BLOQUEO (regla de PRV_GET_CTX_MONTO_TPAGO) y el ultimo intento de actualizacion
       registrado en ACT_MONTOS_TPAGOS. Listado: sin contrato RESULTADO/MENSAJE_ERROR.
       P_DIAS nulo o <= 0 se toma como 30 (el formulario ya lo valida).
     Ultima modificacion: 2026-11-25 - una actualizacion en curso (PENDIENTE / EN_PROCESO) bloquea
       la fila (design.md D9). Antes: 2026-11-24 - change dencinaodo-tpagos-validar-montos-contrato */
  V_DIAS = IIF(COALESCE(:P_DIAS, 0) <= 0, 30, :P_DIAS);

  FOR
    SELECT DISTINCT S.COD_CONFIGURACION
    FROM CONFIG_CUOTAS_PERIODICAS S
    INNER JOIN CUOTAS_PERIODICAS CC ON CC.COD_CONFIGURACION = S.COD_CONFIGURACION
    INNER JOIN COMPROBANTES CP ON CP.COD_TALONARIO = CC.COD_TALONARIO_IMPUTACION
                              AND CP.NRO_COMPROBANTE = CC.NRO_COMPROBANTE_IMPUTACION
    INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE
    WHERE CC.FECHA_CUOTA > CURRENT_DATE - :V_DIAS
      AND TC.CODIGO = 'TPAGO'
    ORDER BY 1
    INTO :COD_CONFIGURACION
  DO
  BEGIN
    SELECT X.COD_CLIENTE, X.NOMBRE, X.NRO_DOCUMENTO, X.IMPORTE_CONTRATO, X.CONTRATO_ACTIVO,
           X.COD_LINK_TPAGO, X.LINK_ALIAS, X.MONTO_LINK, X.CANT_LINKS_VIG, X.CANT_CONTRATOS_ACT,
           X.PERMITE_ACTUALIZAR, X.MOTIVO_BLOQUEO
    FROM PRV_GET_CTX_MONTO_TPAGO(:COD_CONFIGURACION) X
    INTO :COD_CLIENTE, :NOMBRE, :NRO_DOCUMENTO, :IMPORTE_CONTRATO, :V_CONTRATO_ACTIVO,
         :COD_LINK_TPAGO, :LINK_ALIAS, :MONTO_LINK, :CANT_LINKS_VIG, :CANT_CONTRATOS_ACT,
         :PERMITE_ACTUALIZAR, :MOTIVO_BLOQUEO;

    /* Solo contratos con suscripcion vigente y monto distinto */
    IF ((:COD_LINK_TPAGO IS NOT NULL) AND (:MONTO_LINK IS DISTINCT FROM :IMPORTE_CONTRATO)) THEN
    BEGIN
      DIFERENCIA = COALESCE(:IMPORTE_CONTRATO, 0) - COALESCE(:MONTO_LINK, 0);

      ULT_FECHA_ACT = NULL;
      ULT_ESTADO_ACT = NULL;
      V_ULT_LOTE = NULL;
      SELECT FIRST 1 COALESCE(A.FECHA_HORA_PROCESO, A.FECHA_HORA), A.ESTADO, A.COD_LOTE
      FROM ACT_MONTOS_TPAGOS A
      WHERE A.COD_LINK_TPAGO = :COD_LINK_TPAGO
      ORDER BY A.COD_ACT_MONTO_TPAGO DESC
      INTO :ULT_FECHA_ACT, :ULT_ESTADO_ACT, :V_ULT_LOTE;

      /* [2026-11-25] Actualizacion en curso: no se vuelve a encolar (design.md D9) */
      IF (:ULT_ESTADO_ACT IN ('PENDIENTE', 'EN_PROCESO')) THEN
      BEGIN
        PERMITE_ACTUALIZAR = 0;
        MOTIVO_BLOQUEO = 'Actualizacion en curso (lote ' || COALESCE(:V_ULT_LOTE, 0) || ')';
      END

      SUSPEND;
    END
  END
END^

SET TERM ; ^
