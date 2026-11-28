-- Tarea 7013 | Change: apt-tarea-7013-asientos-ajuste-nc (task 4.1, correccion)
-- Base: tepic-prod. Con ok del desarrollador; cada sentencia con parametro `change`.
-- Corrige la DESCRIPCION de los 11 asientos NCP cargados el 2026-11-27: el IIF del SP devolvio CHAR con
-- relleno ("AJUSTE T7013 NC DESC   2026-01", "... 2026- 10"). Solo texto; no toca importes.
-- Afecta solo los COD_ASIENTO de TEPIC_AJUSTES_NC_T7013 con ORIGEN = 'NCP' (795977 a 795987).
-- Inverso: no hace falta (es una correccion de texto); el estado previo queda en este encabezado.

MERGE INTO ASIENTOS A
USING (SELECT T.COD_ASIENTO FROM TEPIC_AJUSTES_NC_T7013 T WHERE T.ORIGEN = 'NCP') S
ON A.COD_ASIENTO = S.COD_ASIENTO
WHEN MATCHED THEN UPDATE SET A.DESCRIPCION = REPLACE(REPLACE(A.DESCRIPCION, 'NC DESC   ', 'NC DESC '), '- ', '-');

UPDATE TEPIC_AJUSTES_NC_T7013 T
SET T.DESCRIPCION = REPLACE(REPLACE(T.DESCRIPCION, 'NC DESC   ', 'NC DESC '), '- ', '-')
WHERE T.ORIGEN = 'NCP';
