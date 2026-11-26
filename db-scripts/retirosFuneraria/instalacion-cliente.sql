-- Script de instalación para CLIENTE — formulario retirosFuneraria
-- Consolida el estado final (ya aplicado y verificado en DESARROLLO) en un solo script
-- idempotente, sin los pasos intermedios del historial de cambios.
-- Alcance: solo objetos de base de datos. No incluye el formulario ni los
-- webservices/browsers de JK3 que lo exponen — eso se instala aparte en el IDE del cliente.
-- Fuente: db-scripts/retirosFuneraria/aplicados/20261119-proc-get-retiros-empleado-solo-acompanante.sql
-- Verificado contra el estado real de DESARROLLO (firebird-desarrollo) el 2026-11-19.

SET TERM ^ ;

-- Grilla de retiros de extinto asignados al empleado logueado como acompañante (TIPO_FUNCION
-- = 'ACOMPAÑANTE' en SERVICIOS_SEPELIOS_OPERADORES, OPERACION = 'Retiro Extinto'), acotada a los retiros
-- coordinados para el día de hoy.
CREATE OR ALTER PROCEDURE PROC_GET_RETIROS_EMPLEADO (
    P_COD_EMPLEADO INTEGER
)
RETURNS (
    COD_SERVICIO_SEPELIO INTEGER,
    FECHA_HORA_RETIRO TIMESTAMP,
    NOMBRE_EXTINTO VARCHAR(300),
    CHOFER_ACOMPANANTE VARCHAR(1000),
    LUGAR_RETIRO VARCHAR(100)
)
AS
BEGIN
  FOR
    SELECT
      S.COD_SERVICIO_SEPELIO,
      S.FECHA_HORA_RETIRO,
      EXX.APELLIDO_NOMBRE,
      (
        SELECT LIST(
                 TRIM(SUBSTRING(EMP.APELLIDO FROM 1 FOR COALESCE(NULLIF(POSITION(' ' IN EMP.APELLIDO), 0) - 1, CHAR_LENGTH(EMP.APELLIDO))))
                 || ' ' ||
                 TRIM(SUBSTRING(EMP.NOMBRE FROM 1 FOR COALESCE(NULLIF(POSITION(' ' IN EMP.NOMBRE), 0) - 1, CHAR_LENGTH(EMP.NOMBRE))))
                 || COALESCE(' [' || FOP.DESCRIPCION || ']', ''),
                 ' ; '
               )
        FROM SERVICIOS_SEPELIOS_OPERADORES SSO2
        LEFT JOIN EMPLEADOS EMP ON EMP.COD_EMPLEADO = SSO2.COD_EMPLEADO
        LEFT JOIN FUNCIONES_OPERACIONES_SERV_SEP FOP ON FOP.COD_FUNCION_OPERACION_SERV_SEP = SSO2.COD_FUNCION_OPERACION_SERV_SEP
        WHERE SSO2.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
          AND SSO2.OPERACION = 'Retiro Extinto'
      ) AS CHOFER_ACOMPANANTE,
      S.TRASLADA_DESDE
    FROM SERVICIO_SEPELIO S
    LEFT JOIN SERVICIOS_SEPELIOS_EXTINTOS SE ON SE.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
    LEFT JOIN EXTINTOS EXX ON EXX.COD_EXTINTO = SE.COD_EXTINTO
    WHERE S.ANULADO = 0
      AND S.FECHA_HORA_COMPROM_RETIRO >= CURRENT_DATE
      AND S.FECHA_HORA_COMPROM_RETIRO < CURRENT_DATE + 1
      AND EXISTS (
        SELECT 1
        FROM SERVICIOS_SEPELIOS_OPERADORES SSO
        JOIN FUNCIONES_OPERACIONES_SERV_SEP FOPF ON FOPF.COD_FUNCION_OPERACION_SERV_SEP = SSO.COD_FUNCION_OPERACION_SERV_SEP
        WHERE SSO.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
          AND SSO.OPERACION = 'Retiro Extinto'
          AND SSO.COD_EMPLEADO = :P_COD_EMPLEADO
          AND FOPF.TIPO_FUNCION = 'ACOMPAÑANTE'
      )
    ORDER BY S.FECHA_HORA_RETIRO ASC
    INTO :COD_SERVICIO_SEPELIO, :FECHA_HORA_RETIRO, :NOMBRE_EXTINTO, :CHOFER_ACOMPANANTE, :LUGAR_RETIRO
  DO
    SUSPEND;
END^

SET TERM ; ^
