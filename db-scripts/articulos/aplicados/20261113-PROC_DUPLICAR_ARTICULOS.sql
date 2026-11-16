-- Change: rg-tarea-6804-duplicar-articulo | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Change: rg-tarea-6804-duplicar-articulo | Task: 1.2 | Tarea D-6804
-- SP nuevo en DESARROLLO (no existe al proponer): CREATE OR ALTER no pisa nada existente.
-- En Tepic reemplaza una version previa sin consumidores (otra firma de salida, sin RESULTADO/MENSAJE_ERROR).
-- Requiere 1.1 (PRV_DUPLICAR_ARTICULO_TABLA).
-- Inverso: DROP PROCEDURE PROC_DUPLICAR_ARTICULOS;  (antes, dar de baja el webservice homonimo)

SET TERM ^ ;

/*
  Nombre: PROC_DUPLICAR_ARTICULOS
  Descripcion: Duplica un articulo con codigo y descripcion nuevos, copiando sus tablas satelite.
               Lo llama el boton "Duplicar Articulo" de abm/articulos via webservice homonimo.
               Valida origen, codigo y descripcion nuevos; copia ARTICULOS (FECHA_BAJA, CODIGO_BARRA,
               ULTIMA_COMPRA y ULTIMO_MOVIMIENTO en NULL) y la lista de tablas satelite (las que no
               existen en la base se saltean; las de clave propia reciben clave nueva). Todo o nada.
               No copia stock, historicos ni movimientos.
               Devuelve una fila: RESULTADO (1 ok / 0 error), MENSAJE_ERROR, COD_ARTICULO (nuevo) y
               CANTIDAD (filas satelite copiadas).
  Ultima modificacion: 2026-11-13 - Tarea D-6804
*/
CREATE OR ALTER PROCEDURE PROC_DUPLICAR_ARTICULOS (
    COD_ARTICULO_ORIG VARCHAR(50),
    COD_ARTICULO_NUEVO VARCHAR(100),
    PDESC_ARTICULO_NUEVO VARCHAR(250)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_ARTICULO VARCHAR(50),
    CANTIDAD INTEGER
)
AS
DECLARE VARIABLE V_COD VARCHAR(100);
DECLARE VARIABLE V_DESC VARCHAR(250);
DECLARE VARIABLE V_TABLA VARCHAR(31);
DECLARE VARIABLE V_CAMPO_CLAVE VARCHAR(31);
DECLARE VARIABLE V_EXPR_CLAVE VARCHAR(100);
DECLARE VARIABLE V_CANT INTEGER;
BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = '';
    COD_ARTICULO = NULL;
    CANTIDAD = 0;

    V_COD = TRIM(COALESCE(:COD_ARTICULO_NUEVO, ''));
    V_DESC = TRIM(COALESCE(:PDESC_ARTICULO_NUEVO, ''));

    -- Validaciones (cortan sin insertar nada)
    IF (NOT EXISTS (SELECT 1 FROM ARTICULOS A WHERE A.COD_ARTICULO = :COD_ARTICULO_ORIG)) THEN
        MENSAJE_ERROR = 'No existe el articulo origen ' || COALESCE(:COD_ARTICULO_ORIG, '') || '.';
    ELSE IF (V_COD = '') THEN
        MENSAJE_ERROR = 'Debe ingresar el nuevo codigo.';
    ELSE IF (CHAR_LENGTH(V_COD) > 50) THEN
        MENSAJE_ERROR = 'El nuevo codigo no puede superar los 50 caracteres.';
    ELSE IF (EXISTS (SELECT 1 FROM ARTICULOS A WHERE A.COD_ARTICULO = :V_COD)) THEN
        MENSAJE_ERROR = 'Ya existe un articulo con el codigo ' || V_COD || '.';
    ELSE IF (V_DESC = '') THEN
        MENSAJE_ERROR = 'Debe ingresar la nueva descripcion.';
    ELSE IF (CHAR_LENGTH(V_DESC) > 100) THEN
        MENSAJE_ERROR = 'La nueva descripcion no puede superar los 100 caracteres.';

    IF (MENSAJE_ERROR <> '') THEN
    BEGIN
        SUSPEND;
        EXIT;
    END

    -- Copia atomica: si algo falla, el WHEN deshace todo lo hecho en este bloque
    BEGIN
        V_TABLA = 'ARTICULOS';
        EXECUTE PROCEDURE PRV_DUPLICAR_ARTICULO_TABLA ('ARTICULOS', :COD_ARTICULO_ORIG, :V_COD, NULL, NULL,
            :V_DESC, 'FECHA_BAJA;CODIGO_BARRA;ULTIMA_COMPRA;ULTIMO_MOVIMIENTO')
            RETURNING_VALUES :V_CANT;

        -- Lista de tablas satelite activa en PROC_DUPLICAR_ARTICULOS de Tepic (sin cambios de alcance)
        FOR SELECT T.TABLA, T.CAMPO_CLAVE, T.EXPR_CLAVE
            FROM (
                SELECT CAST('ARTICULOS_TIPOS_ALICUOTAS' AS VARCHAR(31)) AS TABLA,
                       CAST(NULL AS VARCHAR(31)) AS CAMPO_CLAVE,
                       CAST(NULL AS VARCHAR(100)) AS EXPR_CLAVE
                FROM RDB$DATABASE
                UNION ALL SELECT 'CONFIG_COMISIONES_TEPIC_OT_ART', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'CONFIG_COMISIONES_TEPIC_UI_ART', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_ATRIBUTOS_COMPRAS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'DET_DATOS_COMISIONES_UI_ART', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_CONDICIONALES', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_RET_FUENTES', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_REGLAS_CONDICIONALES', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'PROVEEDORES_ARTICULOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'TIPOS_UNIDADES_ARTICULOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'TAMANIOS_ARTICULOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'PROVEEDORES_ALTERNATIVOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ORDEN_IMPRESION', 'COD_ORDEN_IMPRESION', 'NULL' FROM RDB$DATABASE
                UNION ALL SELECT 'NIVEL_IMPUTACION', 'COD_NIVEL_IMPUTACION', 'NULL' FROM RDB$DATABASE
                UNION ALL SELECT 'FORMAS_FARMAC_ARTICULOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'DROGAS_ARTICULOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'DET_LISTAS_PRECIOS_ARTICULOS', 'COD_DET_LISTA_PRECIO_ARTICULO',
                                 'GEN_ID(GEN_DET_LISTA_PRECIO_ART, 1)' FROM RDB$DATABASE
                UNION ALL SELECT 'CLASIF_MERCADOS_ARTICULOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'CLASIFICACION_NO_EXCLUYENTE', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'CLASIFICACION_EXCLUYENTE', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_TIPOS_COMPROBANTES', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_RET_IVA', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_RET_IB', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_RET_GAN', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_LISTAS_PRECIOS', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_DEPOSITOS_STOCK_MIN', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ARTICULOS_ACCIONES', NULL, NULL FROM RDB$DATABASE
                UNION ALL SELECT 'ACCIONES_FARMAC_ARTICULOS', NULL, NULL FROM RDB$DATABASE
            ) T
            INTO :V_TABLA, :V_CAMPO_CLAVE, :V_EXPR_CLAVE
        DO
        BEGIN
            EXECUTE PROCEDURE PRV_DUPLICAR_ARTICULO_TABLA (:V_TABLA, :COD_ARTICULO_ORIG, :V_COD,
                :V_CAMPO_CLAVE, :V_EXPR_CLAVE, NULL, NULL)
                RETURNING_VALUES :V_CANT;
            CANTIDAD = CANTIDAD + COALESCE(:V_CANT, 0);
        END

        RESULTADO = 1;
        COD_ARTICULO = V_COD;

        WHEN ANY DO
        BEGIN
            RESULTADO = 0;
            COD_ARTICULO = NULL;
            CANTIDAD = 0;
            MENSAJE_ERROR = 'No se pudo duplicar el articulo (tabla ' || COALESCE(:V_TABLA, '')
                         || ', SQLCODE ' || SQLCODE || ', GDSCODE ' || GDSCODE || ').';
        END
    END

    SUSPEND;
END^

SET TERM ; ^
