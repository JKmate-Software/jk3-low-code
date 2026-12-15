/* ============================================================
   Tarea 7.6 - PROC_LIST_SEMI_USR_EMP_VEND: filtra por TRANSACCION
   Change: add-importacion-usuarios-empleados-vendedores
   ============================================================
   TRANSACCION_ENTRA pasa a ser obligatorio: el refresco de
   grillaDatosImportacion (tras Cargar archivo y tras Validar)
   ahora solo trae las filas del lote vigente en el formulario.
   ============================================================ */

CREATE OR ALTER PROCEDURE PROC_LIST_SEMI_USR_EMP_VEND (
    TRANSACCION_ENTRA T_CLAVE_UNICA
)
RETURNS (
    ALIAS               VARCHAR(50),
    APELLIDO_PATERNO    VARCHAR(50),
    NOMBRE_SOLO         VARCHAR(50),
    TIPO_DOCUMENTO      VARCHAR(6),
    NRO_DOCUMENTO       VARCHAR(30),
    COD_PERFIL_SEG      INTEGER,
    FECHA_INGRESO       DATE,
    CALLE               VARCHAR(40),
    NRO                 VARCHAR(10),
    COD_BARRIO          INTEGER,
    MENSAJE_ERROR       VARCHAR(200)
)
AS
BEGIN
    FOR SELECT
            ALIAS, APELLIDO_PATERNO, NOMBRE_SOLO, TIPO_DOCUMENTO, NRO_DOCUMENTO,
            COD_PERFIL_SEG, FECHA_INGRESO, CALLE, NRO, COD_BARRIO, MENSAJE_ERROR
        FROM SEMI_USR_EMP_VEND
        WHERE TRANSACCION = :TRANSACCION_ENTRA
        INTO :ALIAS, :APELLIDO_PATERNO, :NOMBRE_SOLO, :TIPO_DOCUMENTO, :NRO_DOCUMENTO,
             :COD_PERFIL_SEG, :FECHA_INGRESO, :CALLE, :NRO, :COD_BARRIO, :MENSAJE_ERROR
    DO
        SUSPEND;
END
