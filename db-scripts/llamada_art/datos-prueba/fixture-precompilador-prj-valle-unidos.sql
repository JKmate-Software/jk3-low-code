-- Fixture de prueba (fl-redondeo-montos-pesificados-uf) — NO es parte del change, solo para poder
-- ejercitar la verificacion manual (tasks.md seccion 5) en PLENITEST, que no tiene ninguno de los dos
-- precompiladores reales del cliente. Descartable: borrar con el DELETE comentado abajo al terminar
-- de probar.

INSERT INTO TABLA_PRECOMPILADORES (PRECOMPILADOR, PRECOMPILADOR2, PRECOMPILADOR_AUX)
VALUES ('PRJ_VALLE_UNIDOS', 'PRJ_VALLE_UNIDOS', NULL);

-- Reverso (correr a mano cuando termines de probar):
-- DELETE FROM TABLA_PRECOMPILADORES WHERE PRECOMPILADOR = 'PRJ_VALLE_UNIDOS';
