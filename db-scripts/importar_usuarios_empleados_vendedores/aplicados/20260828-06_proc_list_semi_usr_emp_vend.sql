/* ============================================================
   Nombre: PROC_LIST_SEMI_USR_EMP_VEND
   Descripcion: Listado de solo lectura de SEMI_USR_EMP_VEND con
   las columnas representativas de grillaDatosImportacion, para
   refrescar esa grilla despues de Cargar archivo y despues de
   Validar (MENSAJE_ERROR se escribe server-side en la validacion
   y el cliente no lo tiene hasta volver a consultar la tabla).
   Ultima modificacion: 2026-08-28 - Tarea 4.x (surgio durante el
   apply), change add-importacion-usuarios-empleados-vendedores.
   No estaba contemplado en tasks.md 2.1-2.4 (gap detectado al
   implementar BTNVALIDAR_CLICK).
   ============================================================ */

CREATE OR ALTER PROCEDURE PROC_LIST_SEMI_USR_EMP_VEND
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
        INTO :ALIAS, :APELLIDO_PATERNO, :NOMBRE_SOLO, :TIPO_DOCUMENTO, :NRO_DOCUMENTO,
             :COD_PERFIL_SEG, :FECHA_INGRESO, :CALLE, :NRO, :COD_BARRIO, :MENSAJE_ERROR
    DO
        SUSPEND;
END
