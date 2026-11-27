-- Change: apt-tarea-7006-integracion-saldo-clientes-contado | Task: 3.1 | Base: tepic-prod | Modo: firebird-clientes (execute-query) | Aplicado: 2026-11-27, con ok del desarrollador
-- Change: apt-tarea-7006-integracion-saldo-clientes-contado | Tarea JKmate #7006 | Ticket JKmate #72183
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Excepcion acordada hasta ~2026-12-01 (ver 01-prv-get-cartera-credito.sql).
-- Alta del webservice PROC_LIST_INTEG_CLI_CONTADO (DATASET_SQL, categoria 1000) con sus parametros
--   P_FECHA_DESDE / P_FECHA_HASTA (Date), via PROC_INS_METODOS_WEBSERVICES y PROC_INS_PARAMS_METODOS_WEBSERV,
--   con el usuario 1522 (USUARIOPRO). jk3-TEPIC apunta a desarrollo, por eso no se usa
--   crear_webservice_desde_procedure (design.md D7). Idempotente: no hace nada si el nombre ya existe.
-- Requiere PROC_LIST_INTEG_CLI_CONTADO (script 03).
-- Inverso (despues de borrar el panel del script 05):
--   DELETE FROM PARAMS_METODOS_WEBSERV WHERE COD_METODO_WEBSERVICE IN
--     (SELECT COD_METODO_WEBSERVICE FROM METODOS_WEBSERVICES WHERE NOMBRE = 'PROC_LIST_INTEG_CLI_CONTADO');
--   DELETE FROM METODOS_WEBSERVICES WHERE NOMBRE = 'PROC_LIST_INTEG_CLI_CONTADO';

SET TERM ^ ;

EXECUTE BLOCK
AS
DECLARE VARIABLE V_COD_METODO_WEBSERVICE INTEGER;
DECLARE VARIABLE V_COD_PARAM INTEGER;
BEGIN
  IF (NOT EXISTS (SELECT 1 FROM METODOS_WEBSERVICES W WHERE W.NOMBRE = 'PROC_LIST_INTEG_CLI_CONTADO')) THEN
  BEGIN
    SELECT P.COD_METODO_WEBSERVICE
    FROM PROC_INS_METODOS_WEBSERVICES(1522, 1000, 'PROC_LIST_INTEG_CLI_CONTADO', 'DATASET_SQL',
      'SELECT * FROM PROC_LIST_INTEG_CLI_CONTADO(@P_FECHA_DESDE, @P_FECHA_HASTA)',
      'Integracion del saldo de la cuenta 1.1.06.004.001 CLIENTES CONTADO por credito, con datos de cartera', 0) P
    INTO :V_COD_METODO_WEBSERVICE;

    SELECT P.COD_PARAM_METODO_WEBSERV
    FROM PROC_INS_PARAMS_METODOS_WEBSERV(:V_COD_METODO_WEBSERVICE, 'P_FECHA_DESDE', 'Date', 0, NULL, 1522) P
    INTO :V_COD_PARAM;

    SELECT P.COD_PARAM_METODO_WEBSERV
    FROM PROC_INS_PARAMS_METODOS_WEBSERV(:V_COD_METODO_WEBSERVICE, 'P_FECHA_HASTA', 'Date', 0, NULL, 1522) P
    INTO :V_COD_PARAM;
  END
END^

SET TERM ; ^
