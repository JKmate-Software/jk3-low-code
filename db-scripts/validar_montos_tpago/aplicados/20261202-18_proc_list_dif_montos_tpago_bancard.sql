-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 8.4 | Base: desarrollo | Modo: manual | Aplicado: 2026-12-02 (verificado contra la base el 2026-12-08)
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 8.4 | Destino: DESARROLLO
   Script 18: PROC_LIST_DIF_MONTOS_TPAGO (MODIFICA). Cruza el contrato contra el monto REAL de
   Bancard (design.md D10). Salen 3 columnas nuevas AL FINAL (MONTO_BANCARD, FECHA_CONSULTA_BANCARD,
   ESTADO_CONSULTA_BANCARD); las anteriores no cambian de lugar. Requiere el script 16.
   - DIFERENCIA = IMPORTE_CONTRATO - MONTO_BANCARD (si Bancard no se consulto, contra el sistema,
     y la fila sale bloqueada con el motivo).
   - Se listan las filas con monto de Bancard distinto del contrato y, mientras Bancard no se haya
     consultado, las que difieren contra el sistema.
   Estado previo: rollback/18_proc_list_dif_montos_tpago-rollback.sql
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
    ULT_ESTADO_ACT VARCHAR(30),
    MONTO_BANCARD DECIMAL(18, 3),
    FECHA_CONSULTA_BANCARD TIMESTAMP,
    ESTADO_CONSULTA_BANCARD VARCHAR(30)
)
AS
DECLARE VARIABLE V_DIAS INTEGER;
DECLARE VARIABLE V_CONTRATO_ACTIVO SMALLINT;
DECLARE VARIABLE V_ULT_LOTE INTEGER;
DECLARE VARIABLE V_REFERENCIA DECIMAL(18, 3);
BEGIN
  /* Nombre: PROC_LIST_DIF_MONTOS_TPAGO
     Descripcion: contratos cobrados por TPago en los ultimos P_DIAS dias (cuota imputada con un
       comprobante de tipo CODIGO = 'TPAGO', design.md D2) cuyo IMPORTE difiere del monto que
       BANCARD debita por la suscripcion vigente del cliente (design.md D10). Una fila por contrato,
       con el monto del sistema (MONTO_LINK), el de Bancard (MONTO_BANCARD), PERMITE_ACTUALIZAR /
       MOTIVO_BLOQUEO (regla de PRV_GET_CTX_MONTO_TPAGO) y el ultimo intento de actualizacion
       registrado en ACT_MONTOS_TPAGOS. Listado: sin contrato RESULTADO/MENSAJE_ERROR.
       P_DIAS nulo o <= 0 se toma como 30 (el formulario ya lo valida).
     Ultima modificacion: 2026-12-02 - cruce contra el monto real de Bancard (design.md D10).
       Antes: 2026-11-25 - una actualizacion en curso bloquea la fila (design.md D9) */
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
           X.PERMITE_ACTUALIZAR, X.MOTIVO_BLOQUEO,
           X.MONTO_BANCARD, X.FECHA_CONSULTA_BANCARD, X.ESTADO_CONSULTA_BANCARD
    FROM PRV_GET_CTX_MONTO_TPAGO(:COD_CONFIGURACION) X
    INTO :COD_CLIENTE, :NOMBRE, :NRO_DOCUMENTO, :IMPORTE_CONTRATO, :V_CONTRATO_ACTIVO,
         :COD_LINK_TPAGO, :LINK_ALIAS, :MONTO_LINK, :CANT_LINKS_VIG, :CANT_CONTRATOS_ACT,
         :PERMITE_ACTUALIZAR, :MOTIVO_BLOQUEO,
         :MONTO_BANCARD, :FECHA_CONSULTA_BANCARD, :ESTADO_CONSULTA_BANCARD;

    /* Referencia: lo que debita Bancard; si todavia no se consulto, el sistema (solo informativo) */
    V_REFERENCIA = COALESCE(:MONTO_BANCARD, :MONTO_LINK);

    IF ((:COD_LINK_TPAGO IS NOT NULL) AND (:V_REFERENCIA IS DISTINCT FROM :IMPORTE_CONTRATO)) THEN
    BEGIN
      DIFERENCIA = COALESCE(:IMPORTE_CONTRATO, 0) - COALESCE(:V_REFERENCIA, 0);

      ULT_FECHA_ACT = NULL;
      ULT_ESTADO_ACT = NULL;
      V_ULT_LOTE = NULL;
      SELECT FIRST 1 COALESCE(A.FECHA_HORA_PROCESO, A.FECHA_HORA), A.ESTADO, A.COD_LOTE
      FROM ACT_MONTOS_TPAGOS A
      WHERE A.COD_LINK_TPAGO = :COD_LINK_TPAGO
      ORDER BY A.COD_ACT_MONTO_TPAGO DESC
      INTO :ULT_FECHA_ACT, :ULT_ESTADO_ACT, :V_ULT_LOTE;

      /* Actualizacion en curso: no se vuelve a encolar (design.md D9) */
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
