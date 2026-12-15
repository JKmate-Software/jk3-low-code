-- Ajusta GEN_PROYECTOS a un valor mayor al COD_PROYECTO maximo ya existente en
-- PROYECTOS, para evitar que la primera alta desde abm/proyectos choque con
-- la PK de un proyecto ya cargado (ver proposal.md / design.md - PLENITEST
-- tiene el generador en 0 con el proyecto 1 ya creado).
-- Calcula el valor dinamicamente (no hardcodea un numero) para que sea
-- seguro de correr tal cual en cualquier instancia, sea cual sea su estado
-- actual de PROYECTOS.

SET TERM ^ ;

EXECUTE BLOCK
AS
    DECLARE VARIABLE MAX_COD_PROYECTO INTEGER;
BEGIN
    SELECT COALESCE(MAX(COD_PROYECTO), 0) FROM PROYECTOS INTO :MAX_COD_PROYECTO;
    EXECUTE STATEMENT 'SET GENERATOR GEN_PROYECTOS TO ' || :MAX_COD_PROYECTO;
END^

SET TERM ; ^
