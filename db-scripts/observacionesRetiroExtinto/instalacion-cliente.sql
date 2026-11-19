-- Script de instalación para CLIENTE — formulario observacionesRetiroExtinto
-- Consolida el estado final (ya aplicado y verificado en DESARROLLO) en un solo script,
-- sin los pasos intermedios del historial de cambios (incluye un bug ya corregido: las
-- columnas de imagen se crearon primero como BLOB SUB_TYPE 0 y se recrearon como SUB_TYPE 1
-- — ver aplicados/20261116-fix-imagenes-retiro-blob-subtype-texto.sql — este script instala
-- directamente el tipo final, correcto).
--
-- Alcance: solo objetos de base de datos. No incluye el formulario ni los
-- webservices/browsers de JK3 que lo exponen. IMPORTANTE: en el JK3 del cliente, el
-- webservice que lee/graba IMAGEN_MARCAS_CUERPO/IMAGEN_FIRMA_RETIRA debe configurarse como
-- "SQL directo" (SELECT/UPDATE), NO como stored procedure — el motor de webservices
-- dinámicos de JK3 no castea un string base64 a byte[] al pasar por un procedure (ver
-- aplicados/20261116-fix-imagenes-retiro-blob-subtype-texto.sql para el detalle del bug).
--
-- ADVERTENCIA: los ALTER TABLE ADD no son idempotentes (fallan si la columna ya existe).
-- Antes de ejecutar, confirmar que SERVICIO_SEPELIO en la base del cliente NO tiene ya
-- IMAGEN_MARCAS_CUERPO, IMAGEN_FIRMA_RETIRA, ACLARACION_RETIRA u OBSERV_CUERPO_RETIRO.
-- Sin atomicidad multi-sentencia (cada sentencia hace su propio commit): ejecutar en orden
-- y detenerse ante el primer error.
--
-- Nota de charset: el literal 'ACOMPAÑANTE' (comparado contra FUNCIONES_OPERACIONES_SERV_SEP
-- .TIPO_FUNCION) tiene una Ñ. Si la base del cliente usa un charset distinto a la de origen,
-- verificar que el archivo se ejecute con el charset correcto para que el literal matchee.
--
-- Fuente (DESARROLLO, aplicados):
--   db-scripts/observacionesRetiroExtinto/aplicados/20261116-alter-servicio-sepelio-imagenes-retiro.sql
--   db-scripts/observacionesRetiroExtinto/aplicados/20261116-fix-imagenes-retiro-blob-subtype-texto.sql
--   db-scripts/observacionesRetiroExtinto/aplicados/20261116-add-observ-cuerpo-retiro.sql
-- Verificado contra el estado real de DESARROLLO (firebird-desarrollo) el 2026-11-17.

-- ---------------------------------------------------------------------
-- 1) Columnas nuevas en SERVICIO_SEPELIO
-- ---------------------------------------------------------------------

ALTER TABLE SERVICIO_SEPELIO ADD IMAGEN_MARCAS_CUERPO BLOB SUB_TYPE 1;
ALTER TABLE SERVICIO_SEPELIO ADD IMAGEN_FIRMA_RETIRA BLOB SUB_TYPE 1;
ALTER TABLE SERVICIO_SEPELIO ADD ACLARACION_RETIRA VARCHAR(100);
ALTER TABLE SERVICIO_SEPELIO ADD OBSERV_CUERPO_RETIRO BLOB SUB_TYPE 1;

-- ---------------------------------------------------------------------
-- 2) Procedures
-- ---------------------------------------------------------------------

SET TERM ^ ;

-- Encabezado de solo lectura para el formulario (número de servicio, fecha/hora de
-- retiro, fallecido, ciudad de retiro, chofer y acompañante) más los datos ya guardados
-- del control de retiro, para precargarlo al reabrirlo.
CREATE OR ALTER PROCEDURE PROC_GET_ENCAB_RETIRO_SEPELIO (
    P_COD_SERVICIO_SEPELIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    NRO_SERVICIO INTEGER,
    FECHA_HORA_RETIRO TIMESTAMP,
    FALLECIDO VARCHAR(300),
    CIUDAD VARCHAR(200),
    CHOFER VARCHAR(500),
    ACOMPANANTE VARCHAR(500),
    OBSERV_CUERPO_RETIRO BLOB SUB_TYPE TEXT,
    IMAGEN_MARCAS_CUERPO BLOB SUB_TYPE TEXT,
    IMAGEN_FIRMA_RETIRA BLOB SUB_TYPE TEXT,
    ACLARACION_RETIRA VARCHAR(100)
)
AS
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = '';
  NRO_SERVICIO = NULL;
  FECHA_HORA_RETIRO = NULL;
  FALLECIDO = NULL;
  CIUDAD = NULL;
  CHOFER = NULL;
  ACOMPANANTE = NULL;
  OBSERV_CUERPO_RETIRO = NULL;
  IMAGEN_MARCAS_CUERPO = NULL;
  IMAGEN_FIRMA_RETIRA = NULL;
  ACLARACION_RETIRA = NULL;

  SELECT
    S.COD_SERVICIO_SEPELIO,
    S.FECHA_HORA_RETIRO,
    EXX.APELLIDO_NOMBRE,
    S.TRASLADA_DESDE,
    S.OBSERV_CUERPO_RETIRO,
    S.IMAGEN_MARCAS_CUERPO,
    S.IMAGEN_FIRMA_RETIRA,
    S.ACLARACION_RETIRA
  FROM SERVICIO_SEPELIO S
  LEFT JOIN SERVICIOS_SEPELIOS_EXTINTOS SE ON SE.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
  LEFT JOIN EXTINTOS EXX ON EXX.COD_EXTINTO = SE.COD_EXTINTO
  WHERE S.COD_SERVICIO_SEPELIO = :P_COD_SERVICIO_SEPELIO
  INTO :NRO_SERVICIO, :FECHA_HORA_RETIRO, :FALLECIDO, :CIUDAD, :OBSERV_CUERPO_RETIRO, :IMAGEN_MARCAS_CUERPO, :IMAGEN_FIRMA_RETIRA, :ACLARACION_RETIRA;

  IF (NRO_SERVICIO IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe el servicio de sepelio indicado.';
    SUSPEND;
    EXIT;
  END

  SELECT LIST(TRIM(EMP.APELLIDO) || ' ' || TRIM(EMP.NOMBRE), ' ; ')
  FROM SERVICIOS_SEPELIOS_OPERADORES SSO
  LEFT JOIN EMPLEADOS EMP ON EMP.COD_EMPLEADO = SSO.COD_EMPLEADO
  LEFT JOIN FUNCIONES_OPERACIONES_SERV_SEP FOP ON FOP.COD_FUNCION_OPERACION_SERV_SEP = SSO.COD_FUNCION_OPERACION_SERV_SEP
  WHERE SSO.COD_SERVICIO_SEPELIO = :P_COD_SERVICIO_SEPELIO
    AND SSO.OPERACION = 'Retiro Extinto'
    AND FOP.TIPO_FUNCION = 'CONDUCTOR'
  INTO :CHOFER;

  SELECT LIST(TRIM(EMP.APELLIDO) || ' ' || TRIM(EMP.NOMBRE), ' ; ')
  FROM SERVICIOS_SEPELIOS_OPERADORES SSO
  LEFT JOIN EMPLEADOS EMP ON EMP.COD_EMPLEADO = SSO.COD_EMPLEADO
  LEFT JOIN FUNCIONES_OPERACIONES_SERV_SEP FOP ON FOP.COD_FUNCION_OPERACION_SERV_SEP = SSO.COD_FUNCION_OPERACION_SERV_SEP
  WHERE SSO.COD_SERVICIO_SEPELIO = :P_COD_SERVICIO_SEPELIO
    AND SSO.OPERACION = 'Retiro Extinto'
    AND FOP.TIPO_FUNCION = 'ACOMPAÑANTE'
  INTO :ACOMPANANTE;

  SUSPEND;
END^

-- Guardado final del control de retiro de óbito: observaciones del cuerpo, imagen del
-- cuerpo marcado, imagen de la firma y aclaración del familiar responsable.
CREATE OR ALTER PROCEDURE PROC_UPD_RETIRO_SEPELIO (
    P_COD_SERVICIO_SEPELIO INTEGER,
    P_OBSERV_CUERPO_RETIRO BLOB SUB_TYPE TEXT,
    P_IMAGEN_MARCAS_CUERPO BLOB SUB_TYPE TEXT,
    P_IMAGEN_FIRMA_RETIRA BLOB SUB_TYPE TEXT,
    P_ACLARACION_RETIRA VARCHAR(100)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 1;
  MENSAJE_ERROR = '';

  UPDATE SERVICIO_SEPELIO
  SET OBSERV_CUERPO_RETIRO = :P_OBSERV_CUERPO_RETIRO,
      IMAGEN_MARCAS_CUERPO = :P_IMAGEN_MARCAS_CUERPO,
      IMAGEN_FIRMA_RETIRA = :P_IMAGEN_FIRMA_RETIRA,
      ACLARACION_RETIRA = :P_ACLARACION_RETIRA
  WHERE COD_SERVICIO_SEPELIO = :P_COD_SERVICIO_SEPELIO;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'No existe el servicio de sepelio indicado.';
  END

  SUSPEND;
END^

SET TERM ; ^
