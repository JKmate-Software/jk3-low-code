-- Change: apt-tarea-7006-integracion-saldo-clientes-contado | Task: 3.2 | Base: tepic-prod | Modo: firebird-clientes (execute-query) | Aplicado: 2026-11-27, con ok del desarrollador
-- Change: apt-tarea-7006-integracion-saldo-clientes-contado | Tarea JKmate #7006 | Ticket JKmate #72183
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Excepcion acordada hasta ~2026-12-01 (ver 01-prv-get-cartera-credito.sql).
-- Alta del panel "Integración Saldo Clientes Contado" del exportador (abm/exportador_excel), apuntando al
--   webservice PROC_LIST_INTEG_CLI_CONTADO, con parametros Desde / Hasta (Fecha), igual que el panel 929
--   "Control Recupero de IVA vs Mayor". COD_PANEL lo asigna el trigger CRE_PANELES (GEN_PANELES).
--   Idempotente: no hace nada si el panel ya existe o si el webservice todavia no existe.
-- Requiere el webservice del script 04.
-- Inverso (PARAMETROS_PANELES cae por FK ON DELETE CASCADE):
--   DELETE FROM PANELES WHERE NOMBRE = 'Integración Saldo Clientes Contado';

SET TERM ^ ;

EXECUTE BLOCK
AS
DECLARE VARIABLE V_COD_METODO_WEBSERVICE INTEGER;
DECLARE VARIABLE V_COD_PANEL INTEGER;
BEGIN
  V_COD_METODO_WEBSERVICE = NULL;

  SELECT FIRST 1 W.COD_METODO_WEBSERVICE
  FROM METODOS_WEBSERVICES W
  WHERE W.NOMBRE = 'PROC_LIST_INTEG_CLI_CONTADO'
  INTO :V_COD_METODO_WEBSERVICE;

  IF (V_COD_METODO_WEBSERVICE IS NOT NULL
    AND NOT EXISTS (SELECT 1 FROM PANELES P WHERE P.NOMBRE = 'Integración Saldo Clientes Contado')) THEN
  BEGIN
    INSERT INTO PANELES (NOMBRE, COD_METODO_WEBSERVICE)
    VALUES ('Integración Saldo Clientes Contado', :V_COD_METODO_WEBSERVICE)
    RETURNING COD_PANEL INTO :V_COD_PANEL;

    INSERT INTO PARAMETROS_PANELES (COD_PANEL, COD_PARAMETRO, NOMBRE, TIPO_DATO, ORDEN, ETIQUETA)
    VALUES (:V_COD_PANEL, 1, 'P_FECHA_DESDE', 'Fecha', 1, 'Desde');

    INSERT INTO PARAMETROS_PANELES (COD_PANEL, COD_PARAMETRO, NOMBRE, TIPO_DATO, ORDEN, ETIQUETA)
    VALUES (:V_COD_PANEL, 2, 'P_FECHA_HASTA', 'Fecha', 2, 'Hasta');
  END
END^

SET TERM ; ^
