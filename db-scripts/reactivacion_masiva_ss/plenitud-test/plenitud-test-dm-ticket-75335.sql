-- =====================================================================================================
-- Change: dm-ticket-75335-reactivacion-masiva-solicitudes  (Ticket #75335)
-- Destino: plenitud-test (PROTECCION PLENITUD INC). Generado 2026-11-13 desde lo aplicado en DESARROLLO.
-- Lo ejecuta el desarrollador a mano: NO forma parte del flujo db-scripts/pendientes (que es solo DESARROLLO).
--
-- Que hace: crea todo lo de la base de la reactivacion masiva de solicitudes (formulario abm/reactivacion_masiva_ss):
-- 2 macros, 5 tablas, 1 generador, 1 excepcion y 5 SPs nuevos, y configura las macros con los valores de Plenitud.
-- Los SPs van en su version FINAL (la que incluye la anulacion de cuotas del periodo de baja).
--
-- NO se incluyen (verificado en plenitud-test el 2026-11-13):
--   - 01 (COD_USUARIO_BAJA / FECHA_HORA_BAJA en CONFIG_CUOTA_PER_CLIENTES): las columnas ya existen.
--   - 05, 07 y 08: versiones intermedias de PRV_VAL / PROC_GET / PROC_SET, reemplazadas por 11, 12 y 13.
--   - 09 (PROC_ANULAR_CUOTA_PER): ya existe en Plenitud y es el original del que se copio.
-- Requisitos que ya estan en plenitud-test: SPLIT_STRING2, PROC_GENERAR_FILTRO, PROC_GET_CONTRATOS_MASIVO_IMP,
-- PROC_ANULAR_CUOTA_PER, dominios T_TEXTO/T_CLAVE_UNICA/T_FECHA/T_FECHA_HORA, estados 1 (ACTIVO), 2008 y 5000 (BAJA).
-- No existe todavia ninguno de los objetos que se crean (no es reejecutable: los CREATE TABLE fallan si ya existen).
--
-- Orden obligatorio: 1 a 9 tal cual (los SPs dependen de las tablas y entre si; PROC_SET llama a PRV_VAL).
-- Encoding: archivo UTF-8 con acentos en los mensajes; la base es ISO8859_1: conectar con el charset que
-- corresponda a la herramienta para que los acentos se transliteren bien.
-- Rollback: plenitud-test-dm-ticket-75335-rollback.sql (misma carpeta).
-- NO van en este script: el formulario 111741719 y sus 3 webservices (PROC_IMP_CSV_SEMI_REACT_MASIVA,
-- PROC_GET_SEMI_REACT_MASIVA, PROC_SET_REACTIVACION_MASIVA): se llevan con el formulario desde el IDE.
-- =====================================================================================================


-- ---------------------------------------------------------------------------------------------------
-- 1. Macros ESTREACORI y ESTREACDES (sin valor; se configuran en el paso 9)
--    (origen: aplicados/20261113-02-macros-reactivacion.sql)
-- ---------------------------------------------------------------------------------------------------
-- Macros de la reactivacion masiva de solicitudes (formulario abm/reactivacion_masiva_ss).
--   ESTREACORI: estados de baja que se pueden reactivar, lista de COD_ESTADO_DEUDA separada por comas
--               (en Plenitud: 2008,5000). Sin valor, el analisis no se ejecuta.
--   ESTREACDES: estado al que pasa la solicitud reactivada (en Plenitud: 1). Debe ser un estado con ACTIVA = 1.
-- Se insertan sin valor: cada base las configura. Idempotente: no inserta si la macro ya existe.
-- Inverso: DELETE FROM CONFIGURACION_GENERAL WHERE MACRO IN ('ESTREACORI', 'ESTREACDES');

INSERT INTO CONFIGURACION_GENERAL (
  MODULO, ETIQUETA, TIPO_DATO, VALOR_BOOLEANO, VALOR_CARACTER, MACRO
)
SELECT
  'MOD_VENTAS', 'Estados de baja reactivables (separados por coma)', 'Caracter', 0, NULL, 'ESTREACORI'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'ESTREACORI');

INSERT INTO CONFIGURACION_GENERAL (
  MODULO, ETIQUETA, TIPO_DATO, VALOR_BOOLEANO, VALOR_NUMERICO,
  TABLA_REFERENCIA, CAMPO_REFERENCIA, CAMPO_MUESTRA, MACRO
)
SELECT
  'MOD_VENTAS', 'Estado de la solicitud reactivada', 'Numérico', 0, NULL,
  'ESTADOS_DEUDAS', 'COD_ESTADO_DEUDA', 'ESTADO', 'ESTREACDES'
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM CONFIGURACION_GENERAL C WHERE C.MACRO = 'ESTREACDES');


-- ---------------------------------------------------------------------------------------------------
-- 2. Tablas SEMI_REACTIVACION_MASIVA, REACTIVACIONES_SOLICITUDES, _SOL_DETALLES, _SOL_INTEGRANTES y GEN_REACTIVACIONES_SOLICITUDES
--    (origen: aplicados/20261113-03-tablas-reactivacion.sql)
-- ---------------------------------------------------------------------------------------------------
-- Tablas de la reactivacion masiva de solicitudes:
--   SEMI_REACTIVACION_MASIVA: filas del CSV analizadas (por FILTRO), con lo resuelto y los errores.
--   REACTIVACIONES_SOLICITUDES: un lote por cada proceso que reactiva al menos una solicitud.
--   REACTIVACIONES_SOL_DETALLES: valores previos de cada solicitud reactivada.
--   REACTIVACIONES_SOL_INTEGRANTES: valores previos de cada integrante reactivado.
-- Sin FK a CONFIG_CUOTAS_PERIODICAS / CONFIG_CUOTA_PER_CLIENTES a proposito (design.md D6).
-- No es idempotente: falla si las tablas ya existen (en ese caso, no reejecutar).
-- Inverso (en este orden):
--   DROP TABLE REACTIVACIONES_SOL_INTEGRANTES; DROP TABLE REACTIVACIONES_SOL_DETALLES;
--   DROP TABLE REACTIVACIONES_SOLICITUDES; DROP SEQUENCE GEN_REACTIVACIONES_SOLICITUDES;
--   DROP TABLE SEMI_REACTIVACION_MASIVA;

CREATE TABLE SEMI_REACTIVACION_MASIVA (
    FILTRO INTEGER NOT NULL,
    NRO_FILA INTEGER NOT NULL,
    VALOR VARCHAR(50),
    COD_CONFIGURACION INTEGER,
    COD_CLIENTE INTEGER,
    NRO_DOCUMENTO VARCHAR(30),
    TITULAR VARCHAR(100),
    COD_ESTADO_DEUDA INTEGER,
    ESTADO VARCHAR(50),
    FECHA_BAJA DATE,
    CANT_INTEGRANTES INTEGER,
    ERRORES VARCHAR(1000),
    PROCESADO SMALLINT DEFAULT 0 NOT NULL,
    FECHA_HORA_CARGA TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL
);

ALTER TABLE SEMI_REACTIVACION_MASIVA
  ADD CONSTRAINT PK_SEMI_REACTIVACION_MASIVA PRIMARY KEY (FILTRO, NRO_FILA);

CREATE TABLE REACTIVACIONES_SOLICITUDES (
    COD_REACTIVACION_SOLICITUD INTEGER NOT NULL,
    FECHA_HORA TIMESTAMP NOT NULL,
    COD_USUARIO INTEGER NOT NULL,
    COD_CONTRATO_SS INTEGER NOT NULL,
    TIPO_IDENTIFICACION VARCHAR(10) NOT NULL,
    NOMBRE_ARCHIVO VARCHAR(200),
    FILTRO INTEGER,
    CANT_SOLICITUDES INTEGER DEFAULT 0 NOT NULL,
    CANT_INTEGRANTES INTEGER DEFAULT 0 NOT NULL,
    CONSTRAINT CK_REACT_SOL_TIPO_IDENT CHECK (TIPO_IDENTIFICACION IN ('CEDULA', 'SOLICITUD'))
);

ALTER TABLE REACTIVACIONES_SOLICITUDES
  ADD CONSTRAINT PK_REACT_SOLICITUDES PRIMARY KEY (COD_REACTIVACION_SOLICITUD);

CREATE SEQUENCE GEN_REACTIVACIONES_SOLICITUDES;

CREATE INDEX IX_REACT_SOL_FECHA_HORA ON REACTIVACIONES_SOLICITUDES (FECHA_HORA);

CREATE TABLE REACTIVACIONES_SOL_DETALLES (
    COD_REACTIVACION_SOLICITUD INTEGER NOT NULL,
    COD_CONFIGURACION INTEGER NOT NULL,
    NRO_FILA INTEGER,
    FECHA_REACTIVACION DATE NOT NULL,
    COD_ESTADO_DEUDA_ANT INTEGER,
    FECHA_BAJA_ANT DATE,
    COD_USUARIO_BAJA_ANT INTEGER,
    SUSPENDIDO_HASTA_ANT DATE
);

ALTER TABLE REACTIVACIONES_SOL_DETALLES
  ADD CONSTRAINT PK_REACT_SOL_DETALLES PRIMARY KEY (COD_REACTIVACION_SOLICITUD, COD_CONFIGURACION);

ALTER TABLE REACTIVACIONES_SOL_DETALLES
  ADD CONSTRAINT FK_REACT_SOL_DET_LOTE FOREIGN KEY (COD_REACTIVACION_SOLICITUD)
  REFERENCES REACTIVACIONES_SOLICITUDES (COD_REACTIVACION_SOLICITUD);

CREATE INDEX IX_REACT_SOL_DET_CONFIG ON REACTIVACIONES_SOL_DETALLES (COD_CONFIGURACION);

CREATE TABLE REACTIVACIONES_SOL_INTEGRANTES (
    COD_REACTIVACION_SOLICITUD INTEGER NOT NULL,
    COD_CLIENTE INTEGER NOT NULL,
    COD_CONFIGURACION INTEGER NOT NULL,
    ORDEN INTEGER NOT NULL,
    FECHA_SALIDA_ANT DATE,
    COD_MOTIVO_SALIDA_ANT INTEGER,
    COD_USUARIO_BAJA_ANT INTEGER,
    FECHA_HORA_BAJA_ANT TIMESTAMP
);

ALTER TABLE REACTIVACIONES_SOL_INTEGRANTES
  ADD CONSTRAINT PK_REACT_SOL_INTEGRANTES
  PRIMARY KEY (COD_REACTIVACION_SOLICITUD, COD_CLIENTE, COD_CONFIGURACION, ORDEN);

ALTER TABLE REACTIVACIONES_SOL_INTEGRANTES
  ADD CONSTRAINT FK_REACT_SOL_INT_LOTE FOREIGN KEY (COD_REACTIVACION_SOLICITUD)
  REFERENCES REACTIVACIONES_SOLICITUDES (COD_REACTIVACION_SOLICITUD);


-- ---------------------------------------------------------------------------------------------------
-- 3. Tabla REACTIVACIONES_SOL_CUOTAS, columnas CANT_CUOTAS_ANULAR / CANT_CUOTAS_ANULADAS y excepcion EX_REACT_ANULAR_CUOTA
--    (origen: aplicados/20261113-10-tabla-reactivaciones-sol-cuotas.sql)
-- ---------------------------------------------------------------------------------------------------
-- Anulacion de cuotas del periodo de baja:
--   REACTIVACIONES_SOL_CUOTAS: cuotas anuladas en cada lote (revertir = ANULADO = 0 de esas cuotas).
--   SEMI_REACTIVACION_MASIVA.CANT_CUOTAS_ANULAR: cuotas que se anularian por fila (se muestra en la grilla).
--   REACTIVACIONES_SOLICITUDES.CANT_CUOTAS_ANULADAS: total del lote.
--   EX_REACT_ANULAR_CUOTA: la lanza PROC_SET_REACTIVACION_MASIVA si PROC_ANULAR_CUOTA_PER rechaza una cuota.
-- No es idempotente: falla si la tabla o las columnas ya existen (en ese caso, no reejecutar).
-- Rollback: rollback/10-tabla-reactivaciones-sol-cuotas-rollback.sql

CREATE TABLE REACTIVACIONES_SOL_CUOTAS (
    COD_REACTIVACION_SOLICITUD INTEGER NOT NULL,
    COD_CONFIGURACION INTEGER NOT NULL,
    CUOTA INTEGER NOT NULL,
    PAGO INTEGER NOT NULL,
    FECHA_CUOTA DATE
);

ALTER TABLE REACTIVACIONES_SOL_CUOTAS
  ADD CONSTRAINT PK_REACT_SOL_CUOTAS PRIMARY KEY (COD_REACTIVACION_SOLICITUD, COD_CONFIGURACION, CUOTA, PAGO);

ALTER TABLE REACTIVACIONES_SOL_CUOTAS
  ADD CONSTRAINT FK_REACT_SOL_CUO_LOTE FOREIGN KEY (COD_REACTIVACION_SOLICITUD)
  REFERENCES REACTIVACIONES_SOLICITUDES (COD_REACTIVACION_SOLICITUD);

ALTER TABLE SEMI_REACTIVACION_MASIVA ADD CANT_CUOTAS_ANULAR INTEGER;

ALTER TABLE REACTIVACIONES_SOLICITUDES ADD CANT_CUOTAS_ANULADAS INTEGER DEFAULT 0 NOT NULL;

CREATE OR ALTER EXCEPTION EX_REACT_ANULAR_CUOTA 'No se pudo anular una cuota del periodo de baja.';


-- ---------------------------------------------------------------------------------------------------
-- 4. PRV_DEL_SEMI_REACT_MASIVA
--    (origen: aplicados/20261113-04-prv-del-semi-react-masiva.sql)
-- ---------------------------------------------------------------------------------------------------
-- Limpieza de SEMI_REACTIVACION_MASIVA: borra el FILTRO indicado y los analisis de mas de 2 dias.
-- Requiere 03 aplicado.
-- Inverso: DROP PROCEDURE PRV_DEL_SEMI_REACT_MASIVA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_DEL_SEMI_REACT_MASIVA (
    P_FILTRO INTEGER
)
AS
/*
  Nombre: PRV_DEL_SEMI_REACT_MASIVA
  Descripcion: borra las filas de SEMI_REACTIVACION_MASIVA del filtro indicado y las cargadas hace mas de 2 dias.
  Ultima modificacion: 2026-11-13 - ticket 75335.
  Precondiciones: ninguna (P_FILTRO nulo solo limpia lo viejo).
  Postcondiciones: no quedan filas de P_FILTRO ni filas con FECHA_HORA_CARGA de mas de 2 dias.
*/
BEGIN
  DELETE FROM SEMI_REACTIVACION_MASIVA S
  WHERE S.FILTRO = :P_FILTRO
     OR S.FECHA_HORA_CARGA < DATEADD(-2 DAY TO CURRENT_TIMESTAMP);
END^

SET TERM ; ^


-- ---------------------------------------------------------------------------------------------------
-- 5. PRV_VAL_SEMI_REACT_MASIVA (version final, con cuotas del periodo de baja)
--    (origen: aplicados/20261113-11-prv-val-semi-react-masiva.sql)
-- ---------------------------------------------------------------------------------------------------
-- Nueva version de PRV_VAL_SEMI_REACT_MASIVA (aplicada antes con 05): ademas calcula CANT_CUOTAS_ANULAR (cuotas sin
-- anular, sin pago ni rendicion con FECHA_BAJA <= FECHA_CUOTA < fecha del dia) y marca error si alguna tiene factura,
-- emision, imputacion o movimiento de fondos/traslado (las mismas condiciones que rechaza PROC_ANULAR_CUOTA_PER).
-- Requiere 10 aplicado (columna CANT_CUOTAS_ANULAR).
-- Rollback: rollback/11-prv-val-semi-react-masiva-rollback.sql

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
  Ultima modificacion: 2026-11-13 - ticket 75335 (anulacion de cuotas del periodo de baja).
  Precondiciones: P_COD_CONTRATO_SS existe; P_TIPO_IDENTIFICACION es 'CEDULA' o 'SOLICITUD';
    P_ESTADOS_ORIGEN es la macro ESTREACORI normalizada como ',cod1,cod2,' (sin espacios).
  Postcondiciones: cada fila con PROCESADO = 0 del filtro queda con COD_CONFIGURACION (si se pudo resolver una
    unica solicitud), datos de la solicitud, CANT_INTEGRANTES, CANT_CUOTAS_ANULAR y ERRORES recalculados.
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
DECLARE VARIABLE V_CANT_CUOTAS_ANULAR INTEGER;
DECLARE VARIABLE V_CUOTAS_CON_COMPROBANTE INTEGER;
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
    V_CANT_CUOTAS_ANULAR = NULL;
    V_CUOTAS_CON_COMPROBANTE = 0;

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

      -- Cuotas impagas del periodo de baja (se anulan al procesar con PROC_ANULAR_CUOTA_PER)
      SELECT COUNT(*),
             COALESCE(SUM(IIF(COALESCE(Q.NRO_COMPROBANTE_FACTURACION, '') <> ''
                              OR COALESCE(Q.NRO_COMPROBANTE_EMISION, '') <> ''
                              OR COALESCE(Q.NRO_COMPROBANTE_IMPUTACION, '') <> ''
                              OR Q.COD_MOVIMIENTO_FONDO IS NOT NULL
                              OR Q.COD_MOVIMIENTO_TRAS_ANT IS NOT NULL, 1, 0)), 0)
      FROM CUOTAS_PERIODICAS Q
      WHERE Q.COD_CONFIGURACION = :V_COD_CONFIGURACION
        AND Q.ANULADO = 0
        AND Q.FECHA_PAGO IS NULL
        AND Q.FECHA_RENDICION IS NULL
        AND Q.FECHA_CUOTA >= :V_FECHA_BAJA
        AND Q.FECHA_CUOTA < CURRENT_DATE
      INTO :V_CANT_CUOTAS_ANULAR, :V_CUOTAS_CON_COMPROBANTE;

      IF (:V_CUOTAS_CON_COMPROBANTE > 0) THEN
        V_ERRORES = :V_ERRORES || 'La solicitud tiene ' || :V_CUOTAS_CON_COMPROBANTE
                    || ' cuota(s) del período de baja con comprobantes (factura, emisión, imputación o movimiento); '
                    || 'no se puede reactivar. ';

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
        S.CANT_CUOTAS_ANULAR = :V_CANT_CUOTAS_ANULAR,
        S.ERRORES = TRIM(:V_ERRORES)
    WHERE S.FILTRO = :P_FILTRO
      AND S.NRO_FILA = :V_NRO_FILA;
  END
END^

SET TERM ; ^


-- ---------------------------------------------------------------------------------------------------
-- 6. PROC_IMP_CSV_SEMI_REACT_MASIVA
--    (origen: aplicados/20261113-06-proc-imp-csv-semi-react-masiva.sql)
-- ---------------------------------------------------------------------------------------------------
-- Analisis del CSV de reactivacion masiva: carga cada fila en SEMI_REACTIVACION_MASIVA (nuevo FILTRO) y la valida
-- con PRV_VAL_SEMI_REACT_MASIVA. Lo invoca el formulario abm/reactivacion_masiva_ss (webservice del mismo nombre).
-- CSV: la primera linea es encabezado y se ignora; de cada linea se toma la primera columna (separador ';' o ',').
-- Requiere 02, 03, 04 y 05 aplicados.
-- Inverso: DROP PROCEDURE PROC_IMP_CSV_SEMI_REACT_MASIVA;

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_IMP_CSV_SEMI_REACT_MASIVA (
    P_COD_USUARIO INTEGER,
    P_COD_CONTRATO_SS INTEGER,
    P_TIPO_IDENTIFICACION VARCHAR(10),
    P_CSV BLOB SUB_TYPE 1 SEGMENT SIZE 80
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    FILTRO INTEGER,
    CANT_FILAS INTEGER,
    CANT_ERRORES INTEGER
)
AS
/*
  Nombre: PROC_IMP_CSV_SEMI_REACT_MASIVA
  Descripcion: analiza el CSV de reactivacion masiva de solicitudes de un contrato. Devuelve el FILTRO con el que
    se consultan las filas (PROC_GET_SEMI_REACT_MASIVA) y se procesan (PROC_SET_REACTIVACION_MASIVA).
    Los errores de cada fila quedan en SEMI_REACTIVACION_MASIVA.ERRORES; RESULTADO = 0 solo ante un error
    general (parametros, macros sin configurar, archivo vacio).
  Ultima modificacion: 2026-11-13 - ticket 75335.
*/
DECLARE VARIABLE V_ESTADOS_ORIGEN VARCHAR(200);
DECLARE VARIABLE V_ESTADO_DESTINO INTEGER;
DECLARE VARIABLE V_NRO_LINEA INTEGER;
DECLARE VARIABLE V_LINEA BLOB SUB_TYPE 1 SEGMENT SIZE 80;
DECLARE VARIABLE V_TEXTO VARCHAR(1000);
DECLARE VARIABLE V_POS INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  FILTRO = NULL;
  CANT_FILAS = 0;
  CANT_ERRORES = 0;

  IF (:P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta el usuario.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM CONTRATOS_SS C WHERE C.COD_CONTRATO_SS = :P_COD_CONTRATO_SS)) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe seleccionar un contrato válido.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPO_IDENTIFICACION IS DISTINCT FROM 'CEDULA' AND :P_TIPO_IDENTIFICACION IS DISTINCT FROM 'SOLICITUD') THEN
  BEGIN
    MENSAJE_ERROR = 'El tipo de identificación debe ser CEDULA o SOLICITUD.';
    SUSPEND;
    EXIT;
  END

  SELECT REPLACE(TRIM(G.VALOR_CARACTER), ' ', '')
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACORI'
  INTO :V_ESTADOS_ORIGEN;

  IF (COALESCE(:V_ESTADOS_ORIGEN, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'No están configurados los estados de baja reactivables (macro ESTREACORI).';
    SUSPEND;
    EXIT;
  END
  V_ESTADOS_ORIGEN = ',' || :V_ESTADOS_ORIGEN || ',';

  SELECT CAST(G.VALOR_NUMERICO AS INTEGER)
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACDES'
  INTO :V_ESTADO_DESTINO;

  IF (NOT EXISTS (SELECT 1 FROM ESTADOS_DEUDAS E
                  WHERE E.COD_ESTADO_DEUDA = :V_ESTADO_DESTINO AND E.ACTIVA = 1)) THEN
  BEGIN
    MENSAJE_ERROR = 'No está configurado el estado de la solicitud reactivada (macro ESTREACDES) '
                    || 'o no es un estado activo.';
    SUSPEND;
    EXIT;
  END

  SELECT CODIGO FROM PROC_GENERAR_FILTRO INTO :FILTRO;

  EXECUTE PROCEDURE PRV_DEL_SEMI_REACT_MASIVA(:FILTRO);

  V_NRO_LINEA = 0;
  FOR
    SELECT PART
    FROM SPLIT_STRING2(:P_CSV, ASCII_CHAR(10))
    INTO :V_LINEA
  DO
  BEGIN
    V_NRO_LINEA = :V_NRO_LINEA + 1;

    IF (:V_NRO_LINEA > 1) THEN
    BEGIN
      V_TEXTO = TRIM(REPLACE(SUBSTRING(:V_LINEA FROM 1 FOR 1000), ASCII_CHAR(13), ''));

      V_POS = POSITION(';' IN :V_TEXTO);
      IF (:V_POS = 0) THEN
        V_POS = POSITION(',' IN :V_TEXTO);
      IF (:V_POS > 0) THEN
        V_TEXTO = SUBSTRING(:V_TEXTO FROM 1 FOR :V_POS - 1);

      V_TEXTO = TRIM(REPLACE(REPLACE(:V_TEXTO, '"', ''), '''', ''));

      IF (:V_TEXTO <> '') THEN
      BEGIN
        INSERT INTO SEMI_REACTIVACION_MASIVA (FILTRO, NRO_FILA, VALOR)
        VALUES (:FILTRO, :V_NRO_LINEA, SUBSTRING(:V_TEXTO FROM 1 FOR 50));

        CANT_FILAS = :CANT_FILAS + 1;
      END
    END
  END

  IF (:CANT_FILAS = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El archivo no tiene filas para analizar (la primera línea es el encabezado).';
    FILTRO = NULL;
    SUSPEND;
    EXIT;
  END

  EXECUTE PROCEDURE PRV_VAL_SEMI_REACT_MASIVA(:FILTRO, :P_COD_CONTRATO_SS, :P_TIPO_IDENTIFICACION, :V_ESTADOS_ORIGEN);

  SELECT COUNT(*)
  FROM SEMI_REACTIVACION_MASIVA S
  WHERE S.FILTRO = :FILTRO
    AND COALESCE(S.ERRORES, '') <> ''
  INTO :CANT_ERRORES;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^


-- ---------------------------------------------------------------------------------------------------
-- 7. PROC_GET_SEMI_REACT_MASIVA (version final)
--    (origen: aplicados/20261113-12-proc-get-semi-react-masiva.sql)
-- ---------------------------------------------------------------------------------------------------
-- Nueva version de PROC_GET_SEMI_REACT_MASIVA (aplicada antes con 07): agrega CANT_CUOTAS_ANULAR al final de la salida.
-- Filas analizadas de un FILTRO para la grilla GRILLAREACTIVACION del formulario abm/reactivacion_masiva_ss.
-- Requiere 10 aplicado (columna CANT_CUOTAS_ANULAR).
-- Rollback: rollback/12-proc-get-semi-react-masiva-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_SEMI_REACT_MASIVA (
    P_FILTRO INTEGER
)
RETURNS (
    NRO_FILA INTEGER,
    VALOR VARCHAR(50),
    COD_CONFIGURACION INTEGER,
    NRO_DOCUMENTO VARCHAR(30),
    TITULAR VARCHAR(100),
    ESTADO VARCHAR(50),
    FECHA_BAJA DATE,
    CANT_INTEGRANTES INTEGER,
    ERRORES VARCHAR(1000),
    PROCESADO SMALLINT,
    CANT_CUOTAS_ANULAR INTEGER
)
AS
/*
  Nombre: PROC_GET_SEMI_REACT_MASIVA
  Descripcion: devuelve las filas del CSV analizadas para el filtro indicado, en el orden del archivo.
  Ultima modificacion: 2026-11-13 - ticket 75335 (CANT_CUOTAS_ANULAR).
*/
BEGIN
  FOR
    SELECT S.NRO_FILA, S.VALOR, S.COD_CONFIGURACION, S.NRO_DOCUMENTO, S.TITULAR, S.ESTADO, S.FECHA_BAJA,
           S.CANT_INTEGRANTES, COALESCE(S.ERRORES, ''), S.PROCESADO, S.CANT_CUOTAS_ANULAR
    FROM SEMI_REACTIVACION_MASIVA S
    WHERE S.FILTRO = :P_FILTRO
    ORDER BY S.NRO_FILA
    INTO :NRO_FILA, :VALOR, :COD_CONFIGURACION, :NRO_DOCUMENTO, :TITULAR, :ESTADO, :FECHA_BAJA,
         :CANT_INTEGRANTES, :ERRORES, :PROCESADO, :CANT_CUOTAS_ANULAR
  DO
    SUSPEND;
END^

SET TERM ; ^


-- ---------------------------------------------------------------------------------------------------
-- 8. PROC_SET_REACTIVACION_MASIVA (version final, anula cuotas con PROC_ANULAR_CUOTA_PER)
--    (origen: aplicados/20261113-13-proc-set-reactivacion-masiva.sql)
-- ---------------------------------------------------------------------------------------------------
-- Nueva version de PROC_SET_REACTIVACION_MASIVA (aplicada antes con 08): ademas anula con PROC_ANULAR_CUOTA_PER las
-- cuotas sin anular, sin pago ni rendicion con FECHA_BAJA <= FECHA_CUOTA < fecha de reactivacion, las registra en
-- REACTIVACIONES_SOL_CUOTAS y devuelve CANT_CUOTAS_ANULADAS (al final de la salida).
-- Lo invoca el formulario abm/reactivacion_masiva_ss (webservice del mismo nombre).
-- Requiere 09, 10 y 11 aplicados.
-- Rollback: rollback/13-proc-set-reactivacion-masiva-rollback.sql

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_REACTIVACION_MASIVA (
    P_FILTRO INTEGER,
    P_COD_USUARIO INTEGER,
    P_COD_CONTRATO_SS INTEGER,
    P_TIPO_IDENTIFICACION VARCHAR(10),
    P_NOMBRE_ARCHIVO VARCHAR(200)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_REACTIVACION_SOLICITUD INTEGER,
    CANT_SOLICITUDES INTEGER,
    CANT_INTEGRANTES INTEGER,
    CANT_CUOTAS_ANULADAS INTEGER
)
AS
/*
  Nombre: PROC_SET_REACTIVACION_MASIVA
  Descripcion: reactiva las solicitudes validas del filtro: estado = macro ESTREACDES, FECHA_BAJA y
    COD_USUARIO_BAJA nulos, SUSPENDIDO_HASTA = fecha del dia (o la existente si es posterior) para que no se
    generen cuotas del periodo de baja; y limpia los datos de salida de los integrantes cuya FECHA_SALIDA coincide
    con la FECHA_BAJA de la solicitud. Registra el lote en REACTIVACIONES_SOLICITUDES y los valores anteriores en
    REACTIVACIONES_SOL_DETALLES / REACTIVACIONES_SOL_INTEGRANTES antes de modificar. Anula con
    PROC_ANULAR_CUOTA_PER las cuotas impagas del periodo de baja (FECHA_BAJA <= FECHA_CUOTA < fecha del dia) y las
    registra en REACTIVACIONES_SOL_CUOTAS; si el SP rechaza una cuota, EX_REACT_ANULAR_CUOTA y el lote vuelve atras.
  Ultima modificacion: 2026-11-13 - ticket 75335 (anulacion de cuotas del periodo de baja).
*/
DECLARE VARIABLE V_ESTADOS_ORIGEN VARCHAR(200);
DECLARE VARIABLE V_ESTADO_DESTINO INTEGER;
DECLARE VARIABLE V_HOY DATE;
DECLARE VARIABLE V_COD_CONFIGURACION INTEGER;
DECLARE VARIABLE V_NRO_FILA INTEGER;
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
DECLARE VARIABLE V_ORDEN INTEGER;
DECLARE VARIABLE V_CUOTA INTEGER;
DECLARE VARIABLE V_PAGO INTEGER;
DECLARE VARIABLE V_RES_ANULAR INTEGER;
DECLARE VARIABLE V_MSJ_ANULAR VARCHAR(100);
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  COD_REACTIVACION_SOLICITUD = NULL;
  CANT_SOLICITUDES = 0;
  CANT_INTEGRANTES = 0;
  CANT_CUOTAS_ANULADAS = 0;
  V_HOY = CURRENT_DATE;

  IF (:P_COD_USUARIO IS NULL OR :P_FILTRO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan el usuario o el análisis del archivo.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM CONTRATOS_SS C WHERE C.COD_CONTRATO_SS = :P_COD_CONTRATO_SS)) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe seleccionar un contrato válido.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPO_IDENTIFICACION IS DISTINCT FROM 'CEDULA' AND :P_TIPO_IDENTIFICACION IS DISTINCT FROM 'SOLICITUD') THEN
  BEGIN
    MENSAJE_ERROR = 'El tipo de identificación debe ser CEDULA o SOLICITUD.';
    SUSPEND;
    EXIT;
  END

  SELECT REPLACE(TRIM(G.VALOR_CARACTER), ' ', '')
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACORI'
  INTO :V_ESTADOS_ORIGEN;

  IF (COALESCE(:V_ESTADOS_ORIGEN, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'No están configurados los estados de baja reactivables (macro ESTREACORI).';
    SUSPEND;
    EXIT;
  END
  V_ESTADOS_ORIGEN = ',' || :V_ESTADOS_ORIGEN || ',';

  SELECT CAST(G.VALOR_NUMERICO AS INTEGER)
  FROM CONFIGURACION_GENERAL G
  WHERE G.MACRO = 'ESTREACDES'
  INTO :V_ESTADO_DESTINO;

  IF (NOT EXISTS (SELECT 1 FROM ESTADOS_DEUDAS E
                  WHERE E.COD_ESTADO_DEUDA = :V_ESTADO_DESTINO AND E.ACTIVA = 1)) THEN
  BEGIN
    MENSAJE_ERROR = 'No está configurado el estado de la solicitud reactivada (macro ESTREACDES) '
                    || 'o no es un estado activo.';
    SUSPEND;
    EXIT;
  END

  -- Revalidar: algo pudo cambiar entre el analisis y el proceso
  EXECUTE PROCEDURE PRV_VAL_SEMI_REACT_MASIVA(:P_FILTRO, :P_COD_CONTRATO_SS, :P_TIPO_IDENTIFICACION, :V_ESTADOS_ORIGEN);

  IF (NOT EXISTS (SELECT 1 FROM SEMI_REACTIVACION_MASIVA S
                  WHERE S.FILTRO = :P_FILTRO
                    AND S.PROCESADO = 0
                    AND S.COD_CONFIGURACION IS NOT NULL
                    AND COALESCE(S.ERRORES, '') = '')) THEN
  BEGIN
    MENSAJE_ERROR = 'No hay filas válidas para reactivar.';
    SUSPEND;
    EXIT;
  END

  COD_REACTIVACION_SOLICITUD = NEXT VALUE FOR GEN_REACTIVACIONES_SOLICITUDES;

  INSERT INTO REACTIVACIONES_SOLICITUDES (
    COD_REACTIVACION_SOLICITUD, FECHA_HORA, COD_USUARIO, COD_CONTRATO_SS, TIPO_IDENTIFICACION,
    NOMBRE_ARCHIVO, FILTRO
  )
  VALUES (
    :COD_REACTIVACION_SOLICITUD, CURRENT_TIMESTAMP, :P_COD_USUARIO, :P_COD_CONTRATO_SS, :P_TIPO_IDENTIFICACION,
    :P_NOMBRE_ARCHIVO, :P_FILTRO
  );

  -- 1. Valores anteriores de cada solicitud (antes de modificar)
  INSERT INTO REACTIVACIONES_SOL_DETALLES (
    COD_REACTIVACION_SOLICITUD, COD_CONFIGURACION, NRO_FILA, FECHA_REACTIVACION,
    COD_ESTADO_DEUDA_ANT, FECHA_BAJA_ANT, COD_USUARIO_BAJA_ANT, SUSPENDIDO_HASTA_ANT
  )
  SELECT :COD_REACTIVACION_SOLICITUD, C.COD_CONFIGURACION, S.NRO_FILA, :V_HOY,
         C.COD_ESTADO_DEUDA, C.FECHA_BAJA, C.COD_USUARIO_BAJA, C.SUSPENDIDO_HASTA
  FROM SEMI_REACTIVACION_MASIVA S
  INNER JOIN CONFIG_CUOTAS_PERIODICAS C ON C.COD_CONFIGURACION = S.COD_CONFIGURACION
  WHERE S.FILTRO = :P_FILTRO
    AND S.PROCESADO = 0
    AND COALESCE(S.ERRORES, '') = '';

  -- 2. Valores anteriores de los integrantes que salieron junto con la solicitud
  INSERT INTO REACTIVACIONES_SOL_INTEGRANTES (
    COD_REACTIVACION_SOLICITUD, COD_CLIENTE, COD_CONFIGURACION, ORDEN,
    FECHA_SALIDA_ANT, COD_MOTIVO_SALIDA_ANT, COD_USUARIO_BAJA_ANT, FECHA_HORA_BAJA_ANT
  )
  SELECT :COD_REACTIVACION_SOLICITUD, I.COD_CLIENTE, I.COD_CONFIGURACION, I.ORDEN,
         I.FECHA_SALIDA, I.COD_MOTIVO_SALIDA, I.COD_USUARIO_BAJA, I.FECHA_HORA_BAJA
  FROM REACTIVACIONES_SOL_DETALLES D
  INNER JOIN CONFIG_CUOTA_PER_CLIENTES I ON I.COD_CONFIGURACION = D.COD_CONFIGURACION
  WHERE D.COD_REACTIVACION_SOLICITUD = :COD_REACTIVACION_SOLICITUD
    AND CAST(I.FECHA_SALIDA AS DATE) = D.FECHA_BAJA_ANT;

  -- 3. Reactivar integrantes (por PK, a partir del historial recien grabado)
  FOR
    SELECT R.COD_CLIENTE, R.COD_CONFIGURACION, R.ORDEN
    FROM REACTIVACIONES_SOL_INTEGRANTES R
    WHERE R.COD_REACTIVACION_SOLICITUD = :COD_REACTIVACION_SOLICITUD
    INTO :V_COD_CLIENTE, :V_COD_CONFIGURACION, :V_ORDEN
  DO
  BEGIN
    UPDATE CONFIG_CUOTA_PER_CLIENTES I
    SET I.FECHA_SALIDA = NULL,
        I.COD_MOTIVO_SALIDA = NULL,
        I.COD_USUARIO_BAJA = NULL,
        I.FECHA_HORA_BAJA = NULL
    WHERE I.COD_CLIENTE = :V_COD_CLIENTE
      AND I.COD_CONFIGURACION = :V_COD_CONFIGURACION
      AND I.ORDEN = :V_ORDEN;

    CANT_INTEGRANTES = :CANT_INTEGRANTES + 1;
  END

  -- 3b. Cuotas impagas del periodo de baja: registro previo y anulacion con PROC_ANULAR_CUOTA_PER
  INSERT INTO REACTIVACIONES_SOL_CUOTAS (
    COD_REACTIVACION_SOLICITUD, COD_CONFIGURACION, CUOTA, PAGO, FECHA_CUOTA
  )
  SELECT :COD_REACTIVACION_SOLICITUD, Q.COD_CONFIGURACION, Q.CUOTA, Q.PAGO, Q.FECHA_CUOTA
  FROM REACTIVACIONES_SOL_DETALLES D
  INNER JOIN CUOTAS_PERIODICAS Q ON Q.COD_CONFIGURACION = D.COD_CONFIGURACION
  WHERE D.COD_REACTIVACION_SOLICITUD = :COD_REACTIVACION_SOLICITUD
    AND Q.ANULADO = 0
    AND Q.FECHA_PAGO IS NULL
    AND Q.FECHA_RENDICION IS NULL
    AND Q.FECHA_CUOTA >= D.FECHA_BAJA_ANT
    AND Q.FECHA_CUOTA < :V_HOY;

  FOR
    SELECT R.COD_CONFIGURACION, R.CUOTA, R.PAGO
    FROM REACTIVACIONES_SOL_CUOTAS R
    WHERE R.COD_REACTIVACION_SOLICITUD = :COD_REACTIVACION_SOLICITUD
    INTO :V_COD_CONFIGURACION, :V_CUOTA, :V_PAGO
  DO
  BEGIN
    V_RES_ANULAR = NULL;
    V_MSJ_ANULAR = NULL;

    SELECT A.RESULTADO, A.MENSAJE_ERROR
    FROM PROC_ANULAR_CUOTA_PER(:V_COD_CONFIGURACION, :V_CUOTA, :V_PAGO) A
    INTO :V_RES_ANULAR, :V_MSJ_ANULAR;

    IF (:V_RES_ANULAR IS DISTINCT FROM 1) THEN
      EXCEPTION EX_REACT_ANULAR_CUOTA 'No se pudo anular la cuota ' || :V_CUOTA || '/' || :V_PAGO
        || ' de la solicitud ' || :V_COD_CONFIGURACION || ': ' || COALESCE(:V_MSJ_ANULAR, 'sin detalle');

    CANT_CUOTAS_ANULADAS = :CANT_CUOTAS_ANULADAS + 1;
  END

  -- 4. Reactivar solicitudes y marcar las filas procesadas
  FOR
    SELECT D.COD_CONFIGURACION, D.NRO_FILA
    FROM REACTIVACIONES_SOL_DETALLES D
    WHERE D.COD_REACTIVACION_SOLICITUD = :COD_REACTIVACION_SOLICITUD
    INTO :V_COD_CONFIGURACION, :V_NRO_FILA
  DO
  BEGIN
    UPDATE CONFIG_CUOTAS_PERIODICAS C
    SET C.COD_ESTADO_DEUDA = :V_ESTADO_DESTINO,
        C.FECHA_BAJA = NULL,
        C.COD_USUARIO_BAJA = NULL,
        C.SUSPENDIDO_HASTA = MAXVALUE(COALESCE(C.SUSPENDIDO_HASTA, :V_HOY), :V_HOY)
    WHERE C.COD_CONFIGURACION = :V_COD_CONFIGURACION;

    UPDATE SEMI_REACTIVACION_MASIVA S
    SET S.PROCESADO = 1
    WHERE S.FILTRO = :P_FILTRO
      AND S.NRO_FILA = :V_NRO_FILA;

    CANT_SOLICITUDES = :CANT_SOLICITUDES + 1;
  END

  UPDATE REACTIVACIONES_SOLICITUDES L
  SET L.CANT_SOLICITUDES = :CANT_SOLICITUDES,
      L.CANT_INTEGRANTES = :CANT_INTEGRANTES,
      L.CANT_CUOTAS_ANULADAS = :CANT_CUOTAS_ANULADAS
  WHERE L.COD_REACTIVACION_SOLICITUD = :COD_REACTIVACION_SOLICITUD;

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^


-- ---------------------------------------------------------------------------------------------------
-- 9. Configuracion de Plenitud: estados de baja reactivables y estado destino
-- ---------------------------------------------------------------------------------------------------
UPDATE CONFIGURACION_GENERAL SET VALOR_CARACTER = '2008,5000' WHERE MACRO = 'ESTREACORI';

UPDATE CONFIGURACION_GENERAL SET VALOR_NUMERICO = 1 WHERE MACRO = 'ESTREACDES';

COMMIT;
