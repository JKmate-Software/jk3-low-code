-- ba-tooltip-datos-perfil-avatar
-- Nuevo SP de solo lectura para el tooltip de datos de perfil del avatar (top bar de la plantilla
-- "Portal de Tickets"). Trae nombre/teléfono/email del cliente logueado por COD_CLIENTE (el alias
-- no viaja acá: se toma de _usuario.ALIAS, ya disponible en sesión -- ver design.md).

SET TERM ^ ;

CREATE PROCEDURE PROC_GET_DATOS_PERFIL_CLIENTE (
    P_COD_CLIENTE INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    NOMBRE VARCHAR(100),
    TELEFONO VARCHAR(50),
    EMAIL VARCHAR(100)
)
AS
BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    NOMBRE = NULL;
    TELEFONO = NULL;
    EMAIL = NULL;

    IF (NOT EXISTS (
        SELECT 1 FROM CLIENTES C
        WHERE C.COD_CLIENTE = :P_COD_CLIENTE
    )) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'El cliente indicado no existe.';
        SUSPEND;
        EXIT;
    END

    SELECT
        C.NOMBRE,
        C.TELEFONO,
        C.EMAIL
    FROM CLIENTES C
    WHERE C.COD_CLIENTE = :P_COD_CLIENTE
    INTO :NOMBRE, :TELEFONO, :EMAIL;

    SUSPEND;
END
^

SET TERM ; ^
