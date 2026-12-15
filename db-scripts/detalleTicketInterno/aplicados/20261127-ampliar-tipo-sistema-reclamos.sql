-- Fix de bug preexistente, NO relacionado al change ba-notificaciones-campana-portal-tickets --
-- encontrado al probar ese change en vivo: RECLAMOS.TIPO_SISTEMA es VARCHAR(6), pero
-- PROC_INS_MEN_TICKET_PORTAL ya declara su parámetro P_NUEVO_TIPO_SISTEMA como VARCHAR(7) --
-- "string right truncation expected length 6, actual 7" al guardar un ticket con un tipo de
-- sistema de 7 caracteres (ej. "TELEMED", específico de esta instancia). Se amplía la columna al
-- mismo largo que ya espera el procedure, sin tocar su firma.

ALTER TABLE RECLAMOS ALTER COLUMN TIPO_SISTEMA TYPE VARCHAR(7);
