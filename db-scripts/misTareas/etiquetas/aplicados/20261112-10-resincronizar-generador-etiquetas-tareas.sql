-- ba-etiquetas-mistareas-catalogo-global
-- Detectado al correr los tests de Playwright: GEN_ETIQUETAS_TAREAS quedo desincronizado del
-- maximo real de ETIQUETAS_TAREAS (generador en 20, tabla con filas hasta el codigo 38), causando
-- "violation of PRIMARY or UNIQUE KEY constraint" en PROC_INS_ETIQUETA_TAREAS al reusar codigos ya
-- ocupados.
--
-- Se resincroniza con un valor LITERAL (confirmado por query_database al momento de escribir
-- este script: MAX(COD_ETIQUETAS_PERSONALES) = 38) -- SET GENERATOR exige un entero literal, no
-- acepta un subquery como sentencia suelta (el patrón "TO (SELECT ...)" del script 01 solo
-- funcionó corriendo encadenado con el resto del lote). Si entre que se escribió este script y
-- que se corre se crearon más etiquetas, verificar antes con:
--   SELECT MAX(COD_ETIQUETAS_PERSONALES) FROM ETIQUETAS_TAREAS;
-- y ajustar el valor de abajo en consecuencia (siempre >= ese máximo real).

SET GENERATOR GEN_ETIQUETAS_TAREAS TO 38;
