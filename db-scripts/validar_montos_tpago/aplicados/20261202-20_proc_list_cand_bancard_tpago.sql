-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 8.6 | Base: desarrollo | Modo: manual | Aplicado: 2026-12-02 (verificado contra la base el 2026-12-08)
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 8.6 | Destino: DESARROLLO
   Script 20: PROC_LIST_CAND_BANCARD_TPAGO (NUEVO, publico, lo invoca la funcion externa
   LINKS_TPAGOS con ACCION = "CONSULTAR_BANCARD"). Links de suscripcion cuyo monto hay que
   (re)consultar a Bancard (design.md D10). Requiere los scripts 15 y 16.

   Inverso:
     DROP PROCEDURE PROC_LIST_CAND_BANCARD_TPAGO;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_CAND_BANCARD_TPAGO (
    P_DIAS INTEGER,
    P_MINUTOS_CACHE INTEGER
)
RETURNS (
    COD_LINK_TPAGO INTEGER,
    LINK_ALIAS VARCHAR(20)
)
AS
DECLARE VARIABLE V_DIAS INTEGER;
DECLARE VARIABLE V_MINUTOS INTEGER;
DECLARE VARIABLE V_COD_CONFIGURACION INTEGER;
BEGIN
  /* Nombre: PROC_LIST_CAND_BANCARD_TPAGO
     Descripcion: suscripciones TPago vigentes de los contratos cobrados por TPago en los ultimos
       P_DIAS dias (mismo universo que PROC_LIST_DIF_MONTOS_TPAGO, design.md D2) cuyo monto en
       Bancard hay que consultar: las que nunca se consultaron, las que dieron error en la ultima
       consulta y las consultadas hace mas de P_MINUTOS_CACHE minutos (default 15). Las consultadas
       hace menos quedan afuera, asi buscar varias veces seguidas no repite las llamadas a Bancard.
       El mismo link puede salir mas de una vez (un cliente con varios contratos): quien llama lo
       deduplica. Listado: sin contrato RESULTADO/MENSAJE_ERROR. No modifica datos.
     Ultima modificacion: 2026-12-02 - change dencinaodo-tpagos-validar-montos-contrato (design.md D10) */
  V_DIAS = IIF(COALESCE(:P_DIAS, 0) <= 0, 30, :P_DIAS);
  V_MINUTOS = IIF(COALESCE(:P_MINUTOS_CACHE, 0) <= 0, 15, :P_MINUTOS_CACHE);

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
    INTO :V_COD_CONFIGURACION
  DO
  BEGIN
    COD_LINK_TPAGO = NULL;
    LINK_ALIAS = NULL;
    SELECT X.COD_LINK_TPAGO, X.LINK_ALIAS
    FROM PRV_GET_CTX_MONTO_TPAGO(:V_COD_CONFIGURACION) X
    INTO :COD_LINK_TPAGO, :LINK_ALIAS;

    IF ((:COD_LINK_TPAGO IS NOT NULL) AND (COALESCE(:LINK_ALIAS, '') <> '')) THEN
    BEGIN
      IF (NOT EXISTS(SELECT 1 FROM BANCARD_MONTOS_TPAGOS B
                     WHERE B.COD_LINK_TPAGO = :COD_LINK_TPAGO
                       AND B.ESTADO_CONSULTA = 'OK'
                       AND B.FECHA_HORA_CONSULTA > DATEADD(-:V_MINUTOS MINUTE TO CURRENT_TIMESTAMP))) THEN
        SUSPEND;
    END
  END
END^

SET TERM ; ^
