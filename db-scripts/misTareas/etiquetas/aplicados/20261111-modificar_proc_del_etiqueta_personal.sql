/* Tarea JKmate #6760 -- abm/misTareas: confirmación al eliminar etiqueta + filtro por etiquetas
   openspec/changes/ba-mistareas-confirmar-eliminar-filtro-etiquetas

   Agrega un UPDATE explícito que deja COD_ETIQUETAS_PERSONALES en NULL (tabla ASIGNACION_JK3) en
   todas las tareas que tenían asignada la etiqueta que se está eliminando, antes del DELETE.

   Nota: el FK FK_ASIGNACION_JK3_ETIQUETA (ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES ->
   ETIQUETAS_PERSONALES.COD_ETIQUETAS_PERSONALES) YA tiene ON DELETE SET NULL definido (confirmado
   con get_constraints), así que este UPDATE es, en los hechos, un no-op seguro -- el motor ya
   limpia el FK solo. Se agrega de todos modos por alineación con la decisión de diseño documentada
   en design.md ("si al inspeccionar el DDL real ya existe esa acción, el UPDATE explícito queda
   igual como no-op seguro"): deja la intención explícita en el código del SP en vez de depender
   únicamente de un comportamiento de constraint que no es evidente leyendo el procedure. */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_DEL_ETIQUETA_PERSONAL (
    P_COD_USUARIO INTEGER,
    P_COD_ETIQUETAS_PERSONALES INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_COD_USUARIO_DUENO INTEGER;
BEGIN
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;

    SELECT EP.COD_USUARIO
    FROM ETIQUETAS_PERSONALES EP
    WHERE EP.COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETAS_PERSONALES
    INTO :V_COD_USUARIO_DUENO;

    IF (V_COD_USUARIO_DUENO IS NULL) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'La etiqueta indicada no existe.';
        SUSPEND;
        EXIT;
    END

    IF (V_COD_USUARIO_DUENO <> P_COD_USUARIO) THEN
    BEGIN
        RESULTADO = 0;
        MENSAJE_ERROR = 'La etiqueta indicada no pertenece al usuario.';
        SUSPEND;
        EXIT;
    END

    UPDATE ASIGNACION_JK3
    SET COD_ETIQUETAS_PERSONALES = NULL
    WHERE COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETAS_PERSONALES;

    DELETE FROM ETIQUETAS_PERSONALES
    WHERE COD_ETIQUETAS_PERSONALES = :P_COD_ETIQUETAS_PERSONALES;

    SUSPEND;
END
^

SET TERM ; ^

COMMIT;
