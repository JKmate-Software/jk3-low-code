-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 3.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-24
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 3.3 | Destino: DESARROLLO
   Script 07: alta del webservice PROC_LIST_DIF_MONTOS_TPAGO (dataset de GRILLA_DIF_MONTOS).

   La tool crear_webservice_desde_procedure no anda en esta base: falta el procedure de la
   plataforma PROC_AUTOGENERAR_WS_FROM_PROC. Se usa el alta manual con los procedures de la
   plataforma PROC_INS_METODOS_WEBSERVICES + PROC_INS_PARAMS_METODOS_WEBSERV, con el mismo
   formato que GET_LINKS_TPAGOS_DET (COD_METODO_WEBSERVICE 11198185): TIPO DATASET_SQL,
   categoria 100, SSQL "select * from <proc>(@PARAM)".
   - Parametro P_DIAS: Integer, longitud 10 (formato de los Integer existentes).
   - COD_USUARIO_CREA 1073744556 (desarrollador 11188111, el mismo que creo los controles).
   Idempotente: no hace nada si ya existe un webservice con ese nombre.
   El link al formulario 1119813980 se hace despues con linkear_webservice_formulario (MCP).

   Inverso (borrar primero los parametros):
     DELETE FROM PARAMS_METODOS_WEBSERV WHERE COD_METODO_WEBSERVICE IN
       (SELECT M.COD_METODO_WEBSERVICE FROM METODOS_WEBSERVICES M WHERE M.NOMBRE = 'PROC_LIST_DIF_MONTOS_TPAGO');
     DELETE FROM METODOS_WEBSERVICES WHERE NOMBRE = 'PROC_LIST_DIF_MONTOS_TPAGO';
   ===================================================================================== */

SET TERM ^ ;

EXECUTE BLOCK
AS
DECLARE VARIABLE V_COD_METODO INTEGER;
DECLARE VARIABLE V_COD_PARAM INTEGER;
BEGIN
  IF (NOT EXISTS(SELECT 1 FROM METODOS_WEBSERVICES M WHERE M.NOMBRE = 'PROC_LIST_DIF_MONTOS_TPAGO')) THEN
  BEGIN
    SELECT W.COD_METODO_WEBSERVICE
    FROM PROC_INS_METODOS_WEBSERVICES(1073744556, 100, 'PROC_LIST_DIF_MONTOS_TPAGO', 'DATASET_SQL',
         'select * from PROC_LIST_DIF_MONTOS_TPAGO(' || ASCII_CHAR(10) || '@P_DIAS' || ASCII_CHAR(10) || ')',
         'Contratos cobrados por TPago con monto distinto a la suscripcion (solapa Diferencias de monto de abm/LINKS_TPAGOS)',
         0) W
    INTO :V_COD_METODO;

    SELECT P.COD_PARAM_METODO_WEBSERV
    FROM PROC_INS_PARAMS_METODOS_WEBSERV(:V_COD_METODO, 'P_DIAS', 'Integer', 10, NULL, 1073744556) P
    INTO :V_COD_PARAM;
  END
END^

SET TERM ; ^
