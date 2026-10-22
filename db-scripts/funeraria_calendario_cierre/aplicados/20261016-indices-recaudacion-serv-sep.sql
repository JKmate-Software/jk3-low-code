-- Soporte de índices para PROC_GET_RECAUDACION_SERV_SEP.
-- SERVICIO_SEPELIO_ENTIDADES solo tenía PK por (COD_SERVICIO_SEPELIO, ORDEN); las 6 subconsultas
-- EXISTS del procedure correlacionan por (COD_TALONARIO, NRO_COMPROBANTE) y sin este índice
-- fuerzan un full scan de la tabla por cada fila evaluada de COMPROBANTES/CUOTAS.
CREATE INDEX IDX_SSE_TAL_NRO_COMP ON SERVICIO_SEPELIO_ENTIDADES (COD_TALONARIO, NRO_COMPROBANTE);

-- COMPROBANTES.COD_CREDITO se usa en el JOIN con CUOTAS y en filtros IS NULL/IS NOT NULL
-- pero no tenía índice propio.
CREATE INDEX IDX_COMPROBANTES_CODCRED ON COMPROBANTES (COD_CREDITO);
