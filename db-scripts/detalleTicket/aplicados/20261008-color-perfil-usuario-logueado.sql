-- ba-fix-adjuntos-chat-comentarios-detalle-ticket
-- Nuevo procedure liviano para que la Plantilla "Portal de Tickets" (JK3-ADA/Plantillas/Portal de
-- Tickets/plantilla.js) pueda mostrar el avatar de iniciales del header con el color de perfil real
-- del usuario logueado. No existe hoy ningún webservice que devuelva el COLOR_PERFIL_JK de un
-- usuario puntual por su COD_USUARIO (confirmado: PROC_GET_USUARIO_X_COD no lo expone en su
-- SELECT/RETURNS, y el resto de los usos de COLOR_PERFIL_JK en el repo vienen de datasets de otra
-- cosa -- mensajes, listas de desarrolladores -- nunca de una consulta dedicada al usuario propio).
-- La plataforma prohíbe SQL crudo en un webservice (solo invocación a procedures), de ahí el
-- procedure dedicado en vez de un webservice de tipo DATASET_SQL.
CREATE OR ALTER PROCEDURE PROC_GET_COLOR_PERFIL_USUARIO (
    COD_USUARIO_ENTRADA INTEGER
)
RETURNS (
    COLOR_PERFIL_JK VARCHAR(7)
)
AS
BEGIN
    FOR
        SELECT
            U.COLOR_PERFIL_JK
        FROM USUARIOS U
        WHERE U.COD_USUARIO = :COD_USUARIO_ENTRADA
        INTO
            :COLOR_PERFIL_JK
    DO
    BEGIN
        SUSPEND;
    END
END
