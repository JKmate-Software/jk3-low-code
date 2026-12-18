-- Ticket 75757 | Change: ap-ticket-75757-devolucion-saldos-favor-xls-dic
-- Base: plenitud-prod (nunca DESARROLLO). Excepcion vigente hasta el 31/12/2026. Con ok del desarrollador;
-- una sentencia por vez, con parametro change en execute-query (los SELECT sin change). Base ISO8859_1: sin acentos.
-- Tabla temporal de respaldo del estado previo de los saldos (prefijo TMP_75757_, autorizado el 16/12/2026).
-- Se borra al cerrar la conciliacion: agregarla a docs/explorations/75757-objetos-temporales-plenitud-prod.md.
-- Inverso: DROP TABLE TMP_75757_DEV_RESP;
CREATE TABLE TMP_75757_DEV_RESP (
    FILTRO INTEGER NOT NULL,
    COD_SALDO_A_FAVOR INTEGER NOT NULL,
    COD_MOVIMIENTO_FONDO INTEGER,
    COD_CLIENTE INTEGER,
    SALDO DECIMAL(18, 3),
    CONSTRAINT PK_TMP_75757_DEV_RESP PRIMARY KEY (COD_SALDO_A_FAVOR)
);
