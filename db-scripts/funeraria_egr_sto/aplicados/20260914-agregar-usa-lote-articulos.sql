-- Tarea JKmate #5996 -- agrega ARTICULOS.USA_LOTE para omitir el browser de lotes en
-- Egreso de Stock (Funeraria) cuando el articulo no maneja control de lote
-- (openspec change: fl-usa-lote-egreso-stock-funeraria)

ALTER TABLE ARTICULOS ADD USA_LOTE SMALLINT;

-- Migra los articulos existentes: los que ya pueden aparecer en GRIDDETALLE de este
-- formulario (mismo filtro que usa PROC_GET_ART_SERV_SEP_EG_ST) mantienen el comportamiento
-- actual (abrir el browser de lotes) tras el alta del flag.
UPDATE ARTICULOS
SET USA_LOTE = 1
WHERE COD_SUBGRUPO IN (SELECT COD_SUBGRUPO FROM SUBGRUPOS WHERE ACTUALIZA_STOCK = 1);
