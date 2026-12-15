-- Revierte un efecto colateral de correr playwright/specs/manuales.spec.js contra la instancia
-- real (fl-manuales-onboarding, task 9.2): el intento de "vincular un modulo ya vinculado" no
-- fue rechazado por la grilla nativa (bug ya reportado, aceptado como comportamiento actual) y
-- en cambio piso el ORDEN real del vinculo (COD_MANUAL=1 "Funeraria", COD_MODULO=12
-- "Configuracion Inicial") de 1 a 99.

UPDATE MANUALES_MODULOS SET ORDEN = 1 WHERE COD_MANUAL = 1 AND COD_MODULO = 12;

-- Limpieza adicional: quita el vinculo de prueba (COD_MODULO=8 "UNICA", sin ayudas asociadas)
-- que el mismo spec dejo en el manual real "Funeraria" con ORDEN=99 (el beforeEach del spec lo
-- limpia solo, pero recien la PROXIMA vez que corra la suite -- lo saco ahora para no dejar el
-- manual piloto real con un vinculo de prueba en el medio).
DELETE FROM MANUALES_MODULOS WHERE COD_MANUAL = 1 AND COD_MODULO = 8;
