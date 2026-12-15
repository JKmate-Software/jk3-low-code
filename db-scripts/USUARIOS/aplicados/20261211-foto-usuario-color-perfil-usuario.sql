-- Tarea JKmate #7181 -- Unificar avatar de usuario (imagen + color + iniciales) en procs con COLOR_PERFIL_JK
-- Agrega FOTO_USUARIO al final de RETURNS, proyectando U.FOTO_USUARIO (mismo join directo a USUARIOS
-- ya usado para COLOR_PERFIL_JK). Sin consumidor JS detectado -- se agrega por consistencia de
-- contrato. No reordena columnas existentes.

CREATE OR ALTER PROCEDURE PROC_GET_COLOR_PERFIL_USUARIO (
    COD_USUARIO_ENTRADA INTEGER
)
RETURNS (
    COLOR_PERFIL_JK VARCHAR(7),
    FOTO_USUARIO VARCHAR(500)
)
AS
BEGIN
    FOR
        SELECT
            U.COLOR_PERFIL_JK,
            U.FOTO_USUARIO
        FROM USUARIOS U
        WHERE U.COD_USUARIO = :COD_USUARIO_ENTRADA
        INTO
            :COLOR_PERFIL_JK,
            :FOTO_USUARIO
    DO
    BEGIN
        SUSPEND;
    END
END
