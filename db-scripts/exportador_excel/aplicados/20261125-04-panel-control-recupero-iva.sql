-- Change: apt-tarea-5963-cruce-recupero-iva-mayor | Task: 2.2 | Base: tepic-prod | Modo: firebird-clientes (execute-query) | Aplicado: 2026-11-25, con ok del desarrollador
-- Verificado: PANELES 929 -> ws 1702012, PARAMETROS_PANELES P_FECHA_DESDE (Desde) y P_FECHA_HASTA (Hasta) tipo Fecha; PROC_GET_WS_PANEL(929) = 1, PROC_LIST_CRUCE_RECUPERO_IVA.
-- Change: apt-tarea-5963-cruce-recupero-iva-mayor | Tarea JKmate #5963
-- Base destino: tepic-prod (firebird-clientes, base "tepic-prod"), con ok puntual del desarrollador.
--   Excepcion acordada hasta ~2026-12-01 (ver 01-tmp-cruces-recupero-iva.sql).
-- Alta del panel "Control Recupero de IVA vs Mayor" del exportador (abm/exportador_excel),
--   apuntando al webservice PROC_LIST_CRUCE_RECUPERO_IVA, con parametros Desde / Hasta (Fecha), igual que
--   el panel 914 "Recupero de Iva". COD_PANEL lo asigna el trigger CRE_PANELES (GEN_PANELES) y
--   COD_PARAMETRO el trigger TR_PARAMETROS_PANELES_BI. Idempotente: no hace nada si el panel ya existe
--   o si el webservice todavia no existe.
-- Requiere el webservice del script 03.
-- Inverso (PARAMETROS_PANELES cae por FK ON DELETE CASCADE):
--   DELETE FROM PANELES WHERE NOMBRE = 'Control Recupero de IVA vs Mayor';

SET TERM ^ ;

EXECUTE BLOCK
AS
DECLARE VARIABLE V_COD_METODO_WEBSERVICE INTEGER;
DECLARE VARIABLE V_COD_PANEL INTEGER;
BEGIN
  V_COD_METODO_WEBSERVICE = NULL;

  SELECT FIRST 1 W.COD_METODO_WEBSERVICE
  FROM METODOS_WEBSERVICES W
  WHERE W.NOMBRE = 'PROC_LIST_CRUCE_RECUPERO_IVA'
  INTO :V_COD_METODO_WEBSERVICE;

  IF (V_COD_METODO_WEBSERVICE IS NOT NULL
    AND NOT EXISTS (SELECT 1 FROM PANELES P WHERE P.NOMBRE = 'Control Recupero de IVA vs Mayor')) THEN
  BEGIN
    INSERT INTO PANELES (NOMBRE, COD_METODO_WEBSERVICE)
    VALUES ('Control Recupero de IVA vs Mayor', :V_COD_METODO_WEBSERVICE)
    RETURNING COD_PANEL INTO :V_COD_PANEL;

    INSERT INTO PARAMETROS_PANELES (COD_PANEL, COD_PARAMETRO, NOMBRE, TIPO_DATO, ORDEN, ETIQUETA)
    VALUES (:V_COD_PANEL, 1, 'P_FECHA_DESDE', 'Fecha', 1, 'Desde');

    INSERT INTO PARAMETROS_PANELES (COD_PANEL, COD_PARAMETRO, NOMBRE, TIPO_DATO, ORDEN, ETIQUETA)
    VALUES (:V_COD_PANEL, 2, 'P_FECHA_HASTA', 'Fecha', 2, 'Hasta');
  END
END^

SET TERM ; ^
