/* ============================================================
   Tarea 7.5 - PROC_LIST_RES_USR_EMP_VEND: filtra por TRANSACCION
   Change: add-importacion-usuarios-empleados-vendedores
   ============================================================
   TRANSACCION_ENTRA pasa a ser obligatorio: la grilla de
   resultados ahora solo lista el lote vigente en el formulario,
   en vez del contenido completo de SEMI_USR_EMP_VEND (resuelve la
   limitacion ya documentada en el script de la tarea 1.4).
   ============================================================ */

CREATE OR ALTER PROCEDURE PROC_LIST_RES_USR_EMP_VEND (
    TRANSACCION_ENTRA T_CLAVE_UNICA
)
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
        WHERE S.TRANSACCION = :TRANSACCION_ENTRA
        INTO :ALIAS, :NOMBRE_COMPLETO, :LEGAJO_EMPLEADO, :LEGAJO_VENDEDOR, :RESULTADO
    DO
        SUSPEND;
END
