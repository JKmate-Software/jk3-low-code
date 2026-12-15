-- ba-agregar-tipo-ticket-detalle
-- Agrega RECLAMOS.COD_TIPO_TICKET (FK a TIPOS_TICKET), siguiendo el mismo patron que
-- TIPO_SISTEMA pero contra el catalogo real TIPOS_TICKET en vez de texto libre.
-- Tipo SMALLINT (no INTEGER) porque TIPOS_TICKET.COD_TIPO_TICKET es SMALLINT (verificado con
-- extract_ddl) -- debe coincidir con el tipo de la columna referenciada.
-- DEFAULT 9 ("OTRO / SIN DETERMINAR") a nivel de columna para que cualquier INSERT futuro que no
-- especifique el campo (por ejemplo, un alta de ticket que no pase por el combo obligatorio de
-- detalleTicketInterno) nunca quede en NULL.
ALTER TABLE RECLAMOS ADD COD_TIPO_TICKET SMALLINT DEFAULT 9;

ALTER TABLE RECLAMOS ADD CONSTRAINT FK_RECLAMOS_TIPO_TICKET
    FOREIGN KEY (COD_TIPO_TICKET) REFERENCES TIPOS_TICKET (COD_TIPO_TICKET);

-- Completa el historico de tickets ya existentes que hoy quedarian en NULL (el DEFAULT de la
-- columna solo aplica a INSERTs nuevos, no retroactivamente a las filas ya existentes).
UPDATE RECLAMOS SET COD_TIPO_TICKET = 9 WHERE COD_TIPO_TICKET IS NULL;
