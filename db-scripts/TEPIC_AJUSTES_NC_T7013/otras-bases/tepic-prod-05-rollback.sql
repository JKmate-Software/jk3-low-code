-- Tarea 7013 | Change: apt-tarea-7013-asientos-ajuste-nc (design D5)
-- Base: tepic-prod. SOLO si hay que revertir, con ok explicito del desarrollador; cada sentencia con `change`.
-- Borra los asientos de ajuste cargados por TMP_T7013_CARGAR_AJUSTE. DET_ASIENTOS e
-- IMPUTACIONES_DET_ASIENTOS se borran en cascada (FK_DET_ASIENTOS1 / FK_IMPUTACIONES_DET_ASIENTOS2).
-- ATENCION: si la contadora ya edito un asiento, su edicion se pierde. Avisarle antes.
--
-- Variante A: un asiento puntual (reemplazar :ORIGEN y :PERIODO, ej. 'NCD' y 202601).
DELETE FROM ASIENTOS A
WHERE A.COD_ASIENTO = (SELECT T.COD_ASIENTO FROM TEPIC_AJUSTES_NC_T7013 T
                       WHERE T.ORIGEN = :ORIGEN AND T.PERIODO = :PERIODO);
DELETE FROM TEPIC_AJUSTES_NC_T7013 T WHERE T.ORIGEN = :ORIGEN AND T.PERIODO = :PERIODO;

-- Variante B: los 19.
-- DELETE FROM ASIENTOS A WHERE A.COD_ASIENTO IN (SELECT T.COD_ASIENTO FROM TEPIC_AJUSTES_NC_T7013 T);
-- DELETE FROM TEPIC_AJUSTES_NC_T7013;

-- Verificacion (esperado: 0 filas):
-- SELECT A.COD_ASIENTO FROM ASIENTOS A WHERE A.DESCRIPCION STARTING WITH 'AJUSTE T7013';
