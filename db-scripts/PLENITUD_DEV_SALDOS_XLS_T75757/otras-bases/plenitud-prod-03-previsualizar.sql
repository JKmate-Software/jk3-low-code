-- Ticket 75757 | Change: ap-ticket-75757-devolucion-saldos-favor-xls-dic
-- Base: plenitud-prod (nunca DESARROLLO). Excepcion vigente hasta el 31/12/2026. Con ok del desarrollador;
-- una sentencia por vez, con parametro change en execute-query (los SELECT sin change). Base ISO8859_1: sin acentos.
-- Previsualiza sin grabar (PROC_GET_SEMI_DEV_SAL_PREVIEW), con los mismos parametros que el script 04.
-- Reemplazar <FILTRO> por el que devolvio el script 02.
-- Esperado: 1102 devoluciones por 2495331.66 en total; fecha 15/12/2026 salvo los saldos del 16 y 17/12, con su fecha.
SELECT * FROM PROC_GET_SEMI_DEV_SAL_PREVIEW(<FILTRO>, 'S', '2026-12-15', 10368, 10307, 13797);
