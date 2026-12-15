/* ============================================================
   Tarea 7.1 - Columna TRANSACCION en SEMI_USR_EMP_VEND
   Change: add-importacion-usuarios-empleados-vendedores
   ============================================================
   Agrupa en un mismo lote todas las filas que entraron desde una
   misma carga de Excel (dominio T_CLAVE_UNICA ya existente en la
   base, mismo tipo que usan otras tablas SEMI_* para este fin).

   La tabla ya tiene filas (datos de prueba de las tareas 5.x/6.1,
   sin TRANSACCION todavia) -- Firebird no permite agregar una
   columna NOT NULL directo sobre una tabla con filas existentes,
   asi que se agrega nullable, se completa con un valor generado
   distinto por fila (no se puede asumir que compartan lote), y
   recien despues se aplica el NOT NULL.
   ============================================================ */

ALTER TABLE SEMI_USR_EMP_VEND ADD TRANSACCION T_CLAVE_UNICA;

UPDATE SEMI_USR_EMP_VEND
SET TRANSACCION = GEN_ID(GEN_TRANSACCION_SEMI, 1)
WHERE TRANSACCION IS NULL;

COMMIT;

ALTER TABLE SEMI_USR_EMP_VEND ALTER COLUMN TRANSACCION NOT NULL;
