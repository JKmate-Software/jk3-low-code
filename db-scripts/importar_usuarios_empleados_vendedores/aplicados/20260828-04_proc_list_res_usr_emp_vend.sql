/* ============================================================
   Nombre: PROC_LIST_RES_USR_EMP_VEND
   Descripcion: Lista el contenido de SEMI_USR_EMP_VEND (fila a
   fila, via SUSPEND) para llenar la grilla de resultados de la
   importacion de usuarios/empleados/vendedores.
   Ultima modificacion: 2026-08-28 - Tarea 1.4, change
   add-importacion-usuarios-empleados-vendedores.
   ============================================================
   Nombre abreviado (spec.md/tasks.md decian
   PROC_LISTAR_RESULT_IMPORT_USR_EMP_VEND, 38 caracteres, supera
   el limite de 31 de Firebird 3.0 -- ver nota en el script de la
   tarea 1.1).

   SUSPEND de solo lectura sobre SEMI_USR_EMP_VEND para llenar
   grillaResultados. No existe un identificador de "lote/ejecucion"
   en el diseño (design.md no lo define y non-goals descarta
   deteccion de duplicados): esta version devuelve el contenido
   COMPLETO de SEMI_USR_EMP_VEND, que en la practica coincide con
   "lo procesado en la ultima ejecucion" porque
   PROC_IMPORTAR_USR_EMP_VEND siempre recorre toda la tabla. Si en
   el futuro se agrega un campo de lote/timestamp para poder
   filtrar ejecuciones especificas, este procedure deberia
   actualizarse para filtrar por ese campo.
   ============================================================ */

CREATE OR ALTER PROCEDURE PROC_LIST_RES_USR_EMP_VEND
RETURNS (
    ALIAS               VARCHAR(50),
    NOMBRE_COMPLETO      VARCHAR(150),
    LEGAJO_EMPLEADO      INTEGER,
    LEGAJO_VENDEDOR      INTEGER,
    RESULTADO            VARCHAR(200)
)
AS
BEGIN
    FOR SELECT
            S.ALIAS,
            TRIM(COALESCE(S.APELLIDO_PATERNO, '') ||
                 (CASE WHEN S.APELLIDO_MATERNO IS NOT NULL AND S.APELLIDO_MATERNO <> ''
                       THEN ' ' || S.APELLIDO_MATERNO ELSE '' END) ||
                 ' ' || COALESCE(S.NOMBRE_SOLO, '')),
            E.LEGAJO,
            V.LEGAJO,
            CASE WHEN S.MENSAJE_ERROR = '' THEN 'Alta exitosa' ELSE S.MENSAJE_ERROR END
        FROM SEMI_USR_EMP_VEND S
        LEFT JOIN EMPLEADOS E ON E.COD_EMPLEADO = S.COD_EMPLEADO_GENERADO
        LEFT JOIN VENDEDOR V ON V.COD_VENDEDOR = S.COD_VENDEDOR_GENERADO
        INTO :ALIAS, :NOMBRE_COMPLETO, :LEGAJO_EMPLEADO, :LEGAJO_VENDEDOR, :RESULTADO
    DO
        SUSPEND;
END
