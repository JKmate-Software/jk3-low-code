/* ============================================================
   Tarea 7.7 - Registrar SEMI_USR_EMP_VEND en TABLAS_A_BORRAR
   Change: add-importacion-usuarios-empleados-vendedores
   ============================================================
   Para que el proceso nocturno existente que vacia tablas de
   staging la incluya (design.md, Decision 9). ORDEN=10000
   confirmado con el desarrollador: los 228 registros existentes
   van de 1 a 233 (casi secuenciales), y solo las 10 filas mas
   recientes usan 10000 -- no "todas en 10000" como se asumia en
   design.md. Se agrupa con ese ultimo lote.
   ============================================================ */

INSERT INTO TABLAS_A_BORRAR (TABLA, ORDEN)
VALUES ('SEMI_USR_EMP_VEND', 10000);
COMMIT;