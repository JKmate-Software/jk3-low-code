-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 3.10 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 3.3b | Destino: DESARROLLO
   Script 14: alta del webservice PROC_INS_LOTE_ACT_MONTO_TPAGO (encolar la actualizacion
   desde la solapa "Diferencias de monto"). Mismo procedimiento manual que el script 07, porque
   crear_webservice_desde_procedure no anda en esta base (falta PROC_AUTOGENERAR_WS_FROM_PROC).
   - Parametros: P_ITEMS Text(10000) (formato de los Text existentes) y P_COD_USUARIO Integer(10).
   - TIPO DATASET_SQL, categoria 100, como GET_LINKS_TPAGOS_DET.
   - COD_USUARIO_CREA 1073744556 (desarrollador 11188111).
   Idempotente: no hace nada si ya existe un webservice con ese nombre.
   El link al formulario 1119813980 se hace despues con linkear_webservice_formulario (MCP).
   Requiere el script 10.

   Inverso (borrar primero los parametros):
     DELETE FROM PARAMS_METODOS_WEBSERV WHERE COD_METODO_WEBSERVICE IN
       (SELECT M.COD_METODO_WEBSERVICE FROM METODOS_WEBSERVICES M WHERE M.NOMBRE = 'PROC_INS_LOTE_ACT_MONTO_TPAGO');
     DELETE FROM METODOS_WEBSERVICES WHERE NOMBRE = 'PROC_INS_LOTE_ACT_MONTO_TPAGO';
   ===================================================================================== */

SET TERM ^ ;

EXECUTE BLOCK
AS
DECLARE VARIABLE V_COD_METODO INTEGER;
DECLARE VARIABLE V_COD_PARAM INTEGER;
BEGIN
  IF (NOT EXISTS(SELECT 1 FROM METODOS_WEBSERVICES M WHERE M.NOMBRE = 'PROC_INS_LOTE_ACT_MONTO_TPAGO')) THEN
  BEGIN
    SELECT W.COD_METODO_WEBSERVICE
    FROM PROC_INS_METODOS_WEBSERVICES(1073744556, 100, 'PROC_INS_LOTE_ACT_MONTO_TPAGO', 'DATASET_SQL',
         'select * from PROC_INS_LOTE_ACT_MONTO_TPAGO(' || ASCII_CHAR(10) || '@P_ITEMS,' || ASCII_CHAR(10)
         || '@P_COD_USUARIO' || ASCII_CHAR(10) || ')',
         'Encola la actualizacion de montos de suscripciones TPago (solapa Diferencias de monto de abm/LINKS_TPAGOS)',
         0) W
    INTO :V_COD_METODO;

    SELECT P.COD_PARAM_METODO_WEBSERV
    FROM PROC_INS_PARAMS_METODOS_WEBSERV(:V_COD_METODO, 'P_ITEMS', 'Text', 10000, NULL, 1073744556) P
    INTO :V_COD_PARAM;

    SELECT P.COD_PARAM_METODO_WEBSERV
    FROM PROC_INS_PARAMS_METODOS_WEBSERV(:V_COD_METODO, 'P_COD_USUARIO', 'Integer', 10, NULL, 1073744556) P
    INTO :V_COD_PARAM;
  END
END^

SET TERM ; ^
