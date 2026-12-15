-- Change OpenSpec: amo-consulta-mostrador-ss-historial-contactos-titulares
-- Índice nuevo sobre HIST_CONFIG_CUOTA_PER_CLI (COD_CONFIGURACION). Hoy la tabla solo tiene la PK
-- (PK_HIST_CONFIG_CUOTA_PER_CLI), así que cualquier búsqueda por solicitud la recorre completa.
-- Lo usa PROC_GET_MENSAJES_SOLICITUD_EXT para resolver los titulares históricos de una solicitud.
--
-- Índice no único, de solo lectura: no cambia el comportamiento de ningún consumidor existente.
-- Crearlo bloquea brevemente las escrituras sobre la tabla: aplicar fuera del horario pico.

CREATE INDEX IDX_HIST_CFG_CUO_PER_CLI_CONFIG ON HIST_CONFIG_CUOTA_PER_CLI (COD_CONFIGURACION);
