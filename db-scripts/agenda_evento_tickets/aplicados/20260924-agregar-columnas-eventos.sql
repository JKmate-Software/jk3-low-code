-- Change: flc-agendaeventotickets
-- Columnas nuevas en EVENTOS, ambas nullable/aditivas (no rompen ningun INSERT/UPDATE existente
-- de otros modulos que ya usan esta tabla compartida):
--   - INTERNO: flag de evento interno (no notifica al cliente del ticket). Default 0 para que
--     cualquier fila/insert existente que no lo mande quede en "no interno" (comportamiento actual).
--   - COD_EVENTO_PRINCIPAL: autoreferencia a EVENTOS.COD_EVENTO. NULL en la fila principal de un
--     evento; en una fila-copia de un asistente, apunta a la fila principal. FK propia para
--     integridad referencial (nullable, no exige nada a las filas existentes).

ALTER TABLE EVENTOS ADD INTERNO SMALLINT DEFAULT 0;
ALTER TABLE EVENTOS ADD COD_EVENTO_PRINCIPAL INTEGER;

ALTER TABLE EVENTOS ADD CONSTRAINT FK_EVENTOS_COD_EVENTO_PPAL
  FOREIGN KEY (COD_EVENTO_PRINCIPAL) REFERENCES EVENTOS (COD_EVENTO);
