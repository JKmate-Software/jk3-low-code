-- Change: fl-consultageneralcliente-aviso-titular-fallecido (Tarea JKmate #5883 -- Ticket JKmate #71306)
-- Fixture descartable para DESARROLLO (PLENITEST). No pasa por pendientes/ ni aplicados/.
-- Carga FECHA_FALLECIMIENTO al titular 6637573 (COD_CARACTER_TITULAR 23), que tiene dos contratos con
-- beneficiario:
--   contrato 14954 / propuesta 14933 -> beneficiario 7438198
--   contrato 14957 / propuesta 14934 -> beneficiario 7438411
-- Ademas figura como Beneficiario (caracter 1) en otros 11 contratos (propuestas 9272, 11287-11290,
-- 11299, 12614-12618).
-- Casos que habilita:
--   - buscar cliente 6637573 -> aviso con 2 propuestas (14933 y 14934), y NO las 11 donde el
--     fallecido es beneficiario (fallecido que no es titular)
--   - buscar cliente 7438411 -> aviso con la propuesta 14934 (cliente buscado no es el titular)
-- Solo toca el cliente si no tenia fecha cargada.
-- Inverso (deja el cliente como estaba):
--   UPDATE CLIENTES SET FECHA_FALLECIMIENTO = NULL WHERE COD_CLIENTE = 6637573 AND FECHA_FALLECIMIENTO = '2026-11-15';

UPDATE CLIENTES SET FECHA_FALLECIMIENTO = '2026-11-15' WHERE COD_CLIENTE = 6637573 AND FECHA_FALLECIMIENTO IS NULL;
