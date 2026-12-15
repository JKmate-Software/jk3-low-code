-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes | Task: 2.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-13
-- Resuelve y valida cada fila sin procesar de SEMI_REACTIVACION_MASIVA de un FILTRO (spec: "Validacion de cada fila").
-- Lo llaman PROC_IMP_CSV_SEMI_REACT_MASIVA (analisis) y PROC_SET_REACTIVACION_MASIVA (revalidacion antes de procesar).
-- Requiere 02 y 03 aplicados.
-- Inverso: DROP PROCEDURE PRV_VAL_SEMI_REACT_MASIVA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_VAL_SEMI_REACT_MASIVA (
    P_FILTRO INTEGER,
    P_COD_CONTRATO_SS INTEGER,
    P_TIPO_IDENTIFICACION VARCHAR(10),
    P_ESTADOS_ORIGEN VARCHAR(200)
)
AS
/*
  Nombre: PRV_VAL_SEMI_REACT_MASIVA
  Descripcion: para cada fila sin procesar del filtro, busca la solicitud (por cedula del titular o por
    COD_CONFIGURACION, dentro del contrato), completa sus datos y deja en ERRORES todos los motivos por los que
    no se puede reactivar (vacio = reactivable).
  Ultima modificacion: 2026-11-13 - ticket 75335.
  Precondiciones: P_COD_CONTRATO_SS existe; P_TIPO_IDENTIFICACION es 'CEDULA' o 'SOLICITUD';
    P_ESTADOS_ORIGEN es la macro ESTREACORI normalizada como ',cod1,cod2,' (sin espacios).
  Postcondiciones: cada fila con PROCESADO = 0 del filtro queda con COD_CONFIGURACION (si se pudo resolver una
    unica solicitud), datos de la solicitud, CANT_INTEGRANTES y ERRORES recalculados.
*/
DECLARE VARIABLE V_NRO_FILA INTEGER;
DECLARE VARIABLE V_VALOR VARCHAR(50);
DECLARE VARIABLE V_ERRORES VARCHAR(1000);
DECLARE VARIABLE V_COD_CONFIGURACION INTEGER;
DECLARE VARIABLE V_COD_CONTRATO_SS INTEGER;
DECLARE VARIABLE V_CANT_TOTAL INTEGER;
DECLARE VARIABLE V_CANT_BAJAS INTEGER;
DECLARE VARIABLE V_CANT_ACTIVAS INTEGER;
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
DECLARE VARIABLE V_NRO_DOCUMENTO VARCHAR(30);
DECLARE VARIABLE V_TITULAR VARCHAR(100);
DECLARE VARIABLE V_COD_ESTADO_DEUDA INTEGER;
DECLARE VARIABLE V_ESTADO VARCHAR(50);
DECLARE VARIABLE V_FECHA_BAJA DATE;
DECLARE VARIABLE V_CANT_INTEGRANTES INTEGER;
DECLARE VARIABLE V_FILA_REPETIDA INTEGER;
BEGIN
  FOR
    SELECT S.NRO_FILA, TRIM(S.VALOR)
    FROM SEMI_REACTIVACION_MASIVA S
    WHERE S.FILTRO = :P_FILTRO
      AND S.PROCESADO = 0
    ORDER BY S.NRO_FILA
    INTO :V_NRO_FILA, :V_VALOR
  DO
  BEGIN
    V_ERRORES = '';
    V_COD_CONFIGURACION = NULL;
    V_COD_CLIENTE = NULL;
    V_NRO_DOCUMENTO = NULL;
    V_TITULAR = NULL;
    V_COD_ESTADO_DEUDA = NULL;
    V_ESTADO = NULL;
    V_FECHA_BAJA = NULL;
    V_CANT_INTEGRANTES = NULL;

    IF (COALESCE(:V_VALOR, '') = '') THEN
      V_ERRORES = 'Fila sin valor.';
    ELSE IF (:P_TIPO_IDENTIFICACION = 'SOLICITUD') THEN
    BEGIN
      -- Por numero de solicitud (COD_CONFIGURACION)
      IF (:V_VALOR NOT SIMILAR TO '[0-9]{1,9}') THEN
        V_ERRORES = 'El número de solicitud no es válido.';
      ELSE
      BEGIN
        V_COD_CONTRATO_SS = NULL;
        SELECT C.COD_CONFIGURACION, C.COD_CONTRATO_SS
        FROM CONFIG_CUOTAS_PERIODICAS C
        WHERE C.COD_CONFIGURACION = CAST(:V_VALOR AS INTEGER)
        INTO :V_COD_CONFIGURACION, :V_COD_CONTRATO_SS;

        IF (:V_COD_CONFIGURACION IS NULL) THEN
          V_ERRORES = 'La solicitud no existe.';
        ELSE IF (:V_COD_CONTRATO_SS IS DISTINCT FROM :P_COD_CONTRATO_SS) THEN
          V_ERRORES = 'La solicitud no pertenece al contrato elegido.';
      END
    END
    ELSE
    BEGIN
      -- Por cedula del titular, dentro del contrato
      SELECT COUNT(*),
             COALESCE(SUM(IIF(:P_ESTADOS_ORIGEN CONTAINING (',' || C.COD_ESTADO_DEUDA || ','), 1, 0)), 0),
             COALESCE(SUM(IIF(E.ACTIVA = 1, 1, 0)), 0),
             MAX(IIF(:P_ESTADOS_ORIGEN CONTAINING (',' || C.COD_ESTADO_DEUDA || ','), C.COD_CONFIGURACION, NULL))
      FROM CLIENTES CL
      INNER JOIN CONFIG_CUOTAS_PERIODICAS C ON C.COD_CLIENTE = CL.COD_CLIENTE
      INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = C.COD_ESTADO_DEUDA
      WHERE CL.NRO_DOCUMENTO = :V_VALOR
        AND C.COD_CONTRATO_SS = :P_COD_CONTRATO_SS
      INTO :V_CANT_TOTAL, :V_CANT_BAJAS, :V_CANT_ACTIVAS, :V_COD_CONFIGURACION;

      IF (:V_CANT_TOTAL = 0) THEN
      BEGIN
        V_COD_CONFIGURACION = NULL;
        V_ERRORES = 'No hay solicitudes de esta cédula en el contrato elegido.';
      END
      ELSE
      BEGIN
        IF (:V_CANT_ACTIVAS > 0) THEN
          V_ERRORES = 'La cédula ya tiene una solicitud activa en el contrato. ';

        IF (:V_CANT_BAJAS > 1) THEN
        BEGIN
          V_COD_CONFIGURACION = NULL;
          V_ERRORES = :V_ERRORES || 'Hay ' || :V_CANT_BAJAS
                      || ' solicitudes en baja para esta cédula, cargar por número de solicitud. ';
        END
        ELSE IF (:V_CANT_BAJAS = 0) THEN
          V_ERRORES = :V_ERRORES || 'La cédula no tiene solicitudes en un estado de baja reactivable. ';
      END
    END

    IF (:V_COD_CONFIGURACION IS NOT NULL) THEN
    BEGIN
      SELECT C.COD_CLIENTE, CL.NRO_DOCUMENTO, CL.NOMBRE, C.COD_ESTADO_DEUDA, E.ESTADO, C.FECHA_BAJA
      FROM CONFIG_CUOTAS_PERIODICAS C
      INNER JOIN CLIENTES CL ON CL.COD_CLIENTE = C.COD_CLIENTE
      LEFT JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = C.COD_ESTADO_DEUDA
      WHERE C.COD_CONFIGURACION = :V_COD_CONFIGURACION
      INTO :V_COD_CLIENTE, :V_NRO_DOCUMENTO, :V_TITULAR, :V_COD_ESTADO_DEUDA, :V_ESTADO, :V_FECHA_BAJA;

      IF (:V_COD_ESTADO_DEUDA IS NULL
          OR NOT (:P_ESTADOS_ORIGEN CONTAINING (',' || :V_COD_ESTADO_DEUDA || ','))) THEN
        V_ERRORES = :V_ERRORES || 'La solicitud no está en un estado de baja reactivable ('
                    || COALESCE(TRIM(:V_ESTADO), 'sin estado') || '). ';

      SELECT COUNT(*)
      FROM CONFIG_CUOTA_PER_CLIENTES I
      WHERE I.COD_CONFIGURACION = :V_COD_CONFIGURACION
        AND CAST(I.FECHA_SALIDA AS DATE) = :V_FECHA_BAJA
      INTO :V_CANT_INTEGRANTES;

      IF (:V_CANT_INTEGRANTES = 0) THEN
        V_ERRORES = :V_ERRORES || 'La solicitud no tiene integrantes que hayan salido junto con ella. ';

      V_FILA_REPETIDA = NULL;
      SELECT MIN(S.NRO_FILA)
      FROM SEMI_REACTIVACION_MASIVA S
      WHERE S.FILTRO = :P_FILTRO
        AND S.NRO_FILA < :V_NRO_FILA
        AND S.COD_CONFIGURACION = :V_COD_CONFIGURACION
      INTO :V_FILA_REPETIDA;

      IF (:V_FILA_REPETIDA IS NOT NULL) THEN
        V_ERRORES = :V_ERRORES || 'Solicitud repetida en el archivo (fila ' || :V_FILA_REPETIDA || '). ';
    END

    UPDATE SEMI_REACTIVACION_MASIVA S
    SET S.COD_CONFIGURACION = :V_COD_CONFIGURACION,
        S.COD_CLIENTE = :V_COD_CLIENTE,
        S.NRO_DOCUMENTO = :V_NRO_DOCUMENTO,
        S.TITULAR = :V_TITULAR,
        S.COD_ESTADO_DEUDA = :V_COD_ESTADO_DEUDA,
        S.ESTADO = :V_ESTADO,
        S.FECHA_BAJA = :V_FECHA_BAJA,
        S.CANT_INTEGRANTES = :V_CANT_INTEGRANTES,
        S.ERRORES = TRIM(:V_ERRORES)
    WHERE S.FILTRO = :P_FILTRO
      AND S.NRO_FILA = :V_NRO_FILA;
  END
END^

SET TERM ; ^
