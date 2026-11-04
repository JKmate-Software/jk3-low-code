-- Change: pg-cierre-comprobantes-proveedores-filtros-cierre-multiple | Task: 1.1 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-02
-- Change: pg-cierre-comprobantes-proveedores-filtros-cierre-multiple | Task: 1.1 | Base: desarrollo
/*
  Nombre: PROC_CERRAR_COMP_PROV_FILTRO
  Descripción: Cierra en lote los comprobantes de proveedores cuyos COD_COMPROBANTE_PROVEEDOR se
    cargaron en TABLA_TEMPORAL_FILTRO (CLAVE_UNICA) con PROC_LLENAR_TABLA_TEMP_FILTRO bajo P_FILTRO.
    Lo invoca el formulario Cierre de comprobantes de Proveedores (100841196) desde el botón
    "Cerrar comprobante". Aplica por comprobante la misma lógica que PROC_CERRAR_COMPROBANTE_PROV:
    cabecera a 'Cerrado' con usuario y fecha/hora, y en cada renglón con pendiente,
    CANTIDAD_CERRO = pendiente y CANTIDAD_RECHAZADO += pendiente.
    Solo cierra los que siguen Abierto, no anulados y con algún renglón con CANTIDAD_PENDIENTE > 0;
    el resto se cuenta en CANT_OMITIDOS. Siempre borra las filas de P_FILTRO de la temporal.
    Contrato RESULTADO/MENSAJE_ERROR: RESULTADO = 0 si falta un parámetro o el filtro no tiene claves.
  Última modificación: 2026-11-02 - change OpenSpec pg-cierre-comprobantes-proveedores-filtros-cierre-multiple (tarea JKmate #6570)
  Rollback: DROP PROCEDURE PROC_CERRAR_COMP_PROV_FILTRO;
    (antes, quitar el link del webservice PROC_CERRAR_COMP_PROV_FILTRO de 100841196)
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_CERRAR_COMP_PROV_FILTRO (
    P_FILTRO INTEGER,
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    CANT_CERRADOS INTEGER,
    CANT_OMITIDOS INTEGER
)
AS
DECLARE VARIABLE V_CANT_CLAVES INTEGER;
DECLARE VARIABLE V_COD_COMPROBANTE INTEGER;
BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = NULL;
    CANT_CERRADOS = 0;
    CANT_OMITIDOS = 0;

    IF (:P_FILTRO IS NULL) THEN
    BEGIN
        MENSAJE_ERROR = 'No se recibió el filtro de comprobantes a cerrar.';
        SUSPEND;
        EXIT;
    END

    IF (:P_COD_USUARIO IS NULL) THEN
    BEGIN
        DELETE FROM TABLA_TEMPORAL_FILTRO WHERE FILTRO = :P_FILTRO;
        MENSAJE_ERROR = 'No se recibió el usuario que realiza el cierre.';
        SUSPEND;
        EXIT;
    END

    SELECT COUNT(DISTINCT T.CLAVE_UNICA)
    FROM TABLA_TEMPORAL_FILTRO T
    WHERE T.FILTRO = :P_FILTRO
    INTO :V_CANT_CLAVES;

    IF (:V_CANT_CLAVES = 0) THEN
    BEGIN
        MENSAJE_ERROR = 'No se recibieron comprobantes para cerrar.';
        SUSPEND;
        EXIT;
    END

    FOR
        SELECT CP.COD_COMPROBANTE_PROVEEDOR
        FROM COMPROBANTES_PROVEEDORES CP
        WHERE CP.COD_COMPROBANTE_PROVEEDOR IN (
                SELECT T.CLAVE_UNICA FROM TABLA_TEMPORAL_FILTRO T WHERE T.FILTRO = :P_FILTRO)
          AND CP.ESTADO_COMPROBANTE = 'Abierto'
          AND CP.ANULADO = 0
          AND EXISTS (
                SELECT 1 FROM DET_COMPROBANTES_PROVEEDORES D
                WHERE D.COD_COMPROBANTE_PROVEEDOR = CP.COD_COMPROBANTE_PROVEEDOR
                  AND D.CANTIDAD_PENDIENTE > 0)
        INTO :V_COD_COMPROBANTE
    DO
    BEGIN
        UPDATE COMPROBANTES_PROVEEDORES CP
        SET CP.ESTADO_COMPROBANTE = 'Cerrado',
            CP.COD_USUARIO_CERRO = :P_COD_USUARIO,
            CP.FECHA_HORA_CERRO = CURRENT_TIMESTAMP
        WHERE CP.COD_COMPROBANTE_PROVEEDOR = :V_COD_COMPROBANTE;

        -- CANTIDAD_PENDIENTE es calculada: en un UPDATE se evalúa con los valores previos del renglón.
        UPDATE DET_COMPROBANTES_PROVEEDORES D
        SET D.CANTIDAD_CERRO = D.CANTIDAD_PENDIENTE,
            D.CANTIDAD_RECHAZADO = D.CANTIDAD_RECHAZADO + D.CANTIDAD_PENDIENTE
        WHERE D.COD_COMPROBANTE_PROVEEDOR = :V_COD_COMPROBANTE
          AND D.CANTIDAD_PENDIENTE > 0;

        CANT_CERRADOS = CANT_CERRADOS + 1;
    END

    CANT_OMITIDOS = V_CANT_CLAVES - CANT_CERRADOS;

    DELETE FROM TABLA_TEMPORAL_FILTRO WHERE FILTRO = :P_FILTRO;

    RESULTADO = 1;
    SUSPEND;
END^

SET TERM ; ^
