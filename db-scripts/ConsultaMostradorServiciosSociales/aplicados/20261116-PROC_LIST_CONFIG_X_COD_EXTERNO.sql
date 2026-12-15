-- Change: dm-ticket-75388-busqueda-codigo-externo-2 | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-16
-- SP nuevo (no existe en DESARROLLO). Inverso: DROP PROCEDURE PROC_LIST_CONFIG_X_COD_EXTERNO;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_CONFIG_X_COD_EXTERNO (
  P_CODIGO VARCHAR(50),
  P_SOLO_ACTIVO INTEGER)
RETURNS (
  COD_CONFIGURACION INTEGER,
  CODIGO VARCHAR(20),
  CODIGO_EXTERNO_2 VARCHAR(50),
  COD_CLIENTE INTEGER,
  NOMBRE VARCHAR(100),
  NRO_DOCUMENTO VARCHAR(30),
  FECHA_BAJA DATE,
  RESULTADO SMALLINT,
  MENSAJE_ERROR VARCHAR(500))
AS
/*
  Nombre: PROC_LIST_CONFIG_X_COD_EXTERNO
  Descripción: Busca configuraciones (contratos) de CONFIG_CUOTAS_PERIODICAS cuyo CODIGO_EXTERNO_2
    o CODIGO sea exactamente igual al valor recibido (sin espacios al inicio ni al final). Lo usa el
    buscador SEARCH_COD_EXT de la Consulta Mostrador Servicios Sociales (webservice y browser
    BROW_PROC_LIST_CONFIG_X_COD_EXTERNO).
    - P_SOLO_ACTIVO = 1: solo contratos con FECHA_BAJA IS NULL (mismo criterio que
      CONSULTA_CO_TITULAR_FILTRO_JK3).
    - Valores de relleno (vacío, solo ceros, NA, N/A, S/N): una fila con RESULTADO = 0.
    - Sin coincidencias: una fila con RESULTADO = 0.
    - Con coincidencias: hasta 100 filas con RESULTADO = 1.
    La comparación es con "=" sobre la columna (sin TRIM) para que use los índices: en Firebird los
    espacios finales no cuentan al comparar VARCHAR.
  Última modificación: 2026-11-16 - ticket 75388
*/
DECLARE VARIABLE V_CODIGO VARCHAR(50);
DECLARE VARIABLE V_CANTIDAD INTEGER;
BEGIN
  V_CODIGO = TRIM(COALESCE(:P_CODIGO, ''));
  V_CANTIDAD = 0;

  IF (V_CODIGO = ''
      OR UPPER(V_CODIGO) IN ('NA', 'N/A', 'S/N')
      OR TRIM(LEADING '0' FROM V_CODIGO) = '') THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Código no válido para búsqueda';
    SUSPEND;
    EXIT;
  END

  FOR
    SELECT C.COD_CONFIGURACION, C.CODIGO, C.CODIGO_EXTERNO_2, C.COD_CLIENTE,
           CL.NOMBRE, CL.NRO_DOCUMENTO, C.FECHA_BAJA
    FROM CONFIG_CUOTAS_PERIODICAS C
    INNER JOIN CLIENTES CL ON CL.COD_CLIENTE = C.COD_CLIENTE
    WHERE (C.CODIGO_EXTERNO_2 = :V_CODIGO OR C.CODIGO = :V_CODIGO)
      AND (C.FECHA_BAJA IS NULL OR COALESCE(:P_SOLO_ACTIVO, 0) = 0)
    ORDER BY C.COD_CONFIGURACION
    ROWS 100
    INTO :COD_CONFIGURACION, :CODIGO, :CODIGO_EXTERNO_2, :COD_CLIENTE,
         :NOMBRE, :NRO_DOCUMENTO, :FECHA_BAJA
  DO
  BEGIN
    CODIGO = TRIM(:CODIGO);
    CODIGO_EXTERNO_2 = TRIM(:CODIGO_EXTERNO_2);
    RESULTADO = 1;
    MENSAJE_ERROR = NULL;
    V_CANTIDAD = V_CANTIDAD + 1;
    SUSPEND;
  END

  IF (V_CANTIDAD = 0) THEN
  BEGIN
    COD_CONFIGURACION = NULL;
    CODIGO = NULL;
    CODIGO_EXTERNO_2 = NULL;
    COD_CLIENTE = NULL;
    NOMBRE = NULL;
    NRO_DOCUMENTO = NULL;
    FECHA_BAJA = NULL;
    RESULTADO = 0;
    MENSAJE_ERROR = 'No se encontraron contratos con ese código';
    SUSPEND;
  END
END^

SET TERM ; ^
