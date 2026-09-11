-- Tarea JKmate #5961 -- change fl-salidas-agrupadas-responsive-vertical
-- Ordena PROC_GET_SALIDAS_FUN_DIA agrupando primero por TIPO_SALIDA (Traslado antes que
-- Instalacion) y dentro de cada grupo por HORA_SALIDA ascendente. Mismos parametros de
-- entrada y mismas columnas de salida que la version actual (sin cambio de firma).
--
-- Nota de implementacion (2do intento, el primero fallo en la base real con
-- "Dynamic SQL Error / Invalid ORDER BY clause" -104):
-- Firebird NO permite una expresion (como un CASE) en el ORDER BY de una consulta que es
-- directamente un UNION ALL -- ahi solo se permite posicion ordinal o el alias simple de una
-- columna del primer SELECT. El primer intento (CASE sobre un alias de la columna 2 del UNION
-- ALL, ver historial del change) compilaba a la vista pero Firebird lo rechaza en tiempo de
-- CREATE PROCEDURE. La solucion es envolver el UNION ALL en una subconsulta (derived table SF)
-- y aplicar el CASE en el ORDER BY del SELECT externo, que ya no es un UNION directo -- ahi si
-- esta permitida cualquier expresion. No cambia ninguna columna de salida ni el INTO (sigue
-- bindeando por posicion).

CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA (
    PFECHA DATE
)
RETURNS (
    HORA_SALIDA TIMESTAMP,
    TIPO_SALIDA VARCHAR(20),
    NOMBRE_EXTINTO VARCHAR(300),
    VEHICULO_EMPLEADO VARCHAR(1000),
    ORIGEN VARCHAR(200),
    DESTINO VARCHAR(200)
)
AS
BEGIN
  FOR
    SELECT
      SF.HORA_SALIDA,
      SF.TIPO_SALIDA,
      SF.NOMBRE_EXTINTO,
      SF.VEHICULO_EMPLEADO,
      SF.ORIGEN,
      SF.DESTINO
    FROM (
      SELECT
        S.FECHA_HORA_SALIDA_SALA AS HORA_SALIDA,
        'Traslado' AS TIPO_SALIDA,
        EXX.APELLIDO_NOMBRE AS NOMBRE_EXTINTO,
        (
          SELECT LIST(COALESCE(A.DESCRIPCION, 'Sin auto') || ' | ' || COALESCE(EMP.APELLIDO_NOMBRE, 'Sin empleado'), ' ; ')
          FROM SERVICIOS_SEPELIOS_OPERADORES SSO
          LEFT JOIN ARTICULOS A ON A.COD_ARTICULO = SSO.COD_ARTICULO_MOVIL
          LEFT JOIN EMPLEADOS EMP ON EMP.COD_EMPLEADO = SSO.COD_EMPLEADO
          WHERE SSO.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
            AND (SSO.COD_ARTICULO_MOVIL IS NOT NULL OR SSO.COD_EMPLEADO IS NOT NULL)
        ) AS VEHICULO_EMPLEADO,
        (
          SELECT SUC.NOMBRE
          FROM SUCURSALES SUC
          WHERE SUC.COD_SUCURSAL = (SELECT SS2.COD_SUCURSAL FROM SALAS_SEPELIO SS2 WHERE SS2.COD_SALA = S.COD_SALA)
        ) AS ORIGEN,
        (
          SELECT EN2.NOMBRE
          FROM ENTIDADES EN2
          WHERE EN2.COD_ENTIDAD = S.COD_ENTIDAD_DESTINO
        ) AS DESTINO
      FROM SERVICIO_SEPELIO S
      LEFT JOIN SERVICIOS_SEPELIOS_EXTINTOS SE ON SE.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
      LEFT JOIN EXTINTOS EXX ON EXX.COD_EXTINTO = SE.COD_EXTINTO
      WHERE
        SE.COD_CREMACION IS NULL
        AND SE.COD_INHUMACION IS NULL
        AND CAST(S.FECHA_HORA_SALIDA_SALA AS DATE) = COALESCE(:PFECHA, CURRENT_DATE)

      UNION ALL

      SELECT
        S.FECHA_HORA_RETIRO_INSTAL AS HORA_SALIDA,
        'Instalación' AS TIPO_SALIDA,
        EXX.APELLIDO_NOMBRE AS NOMBRE_EXTINTO,
        (
          SELECT LIST(COALESCE(A.DESCRIPCION, 'Sin auto') || ' | ' || COALESCE(EMP.APELLIDO_NOMBRE, 'Sin empleado'), ' ; ')
          FROM SERVICIOS_SEPELIOS_OPERADORES SSO
          LEFT JOIN ARTICULOS A ON A.COD_ARTICULO = SSO.COD_ARTICULO_MOVIL
          LEFT JOIN EMPLEADOS EMP ON EMP.COD_EMPLEADO = SSO.COD_EMPLEADO
          WHERE SSO.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
            AND SSO.OPERACION = 'Traslado Instalación'
            AND (SSO.COD_ARTICULO_MOVIL IS NOT NULL OR SSO.COD_EMPLEADO IS NOT NULL)
        ) AS VEHICULO_EMPLEADO,
        (
          SELECT EN2.NOMBRE
          FROM ENTIDADES EN2
          WHERE EN2.COD_ENTIDAD = S.COD_ENTIDAD_RET_INSTAL
        ) AS ORIGEN,
        (
          SELECT SA.NOMBRE
          FROM SALAS_SEPELIO SA
          WHERE SA.COD_SALA = S.COD_SALA
        ) AS DESTINO
      FROM SERVICIO_SEPELIO S
      LEFT JOIN SERVICIOS_SEPELIOS_EXTINTOS SE ON SE.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
      LEFT JOIN EXTINTOS EXX ON EXX.COD_EXTINTO = SE.COD_EXTINTO
      WHERE
        S.FECHA_HORA_RETIRO_INSTAL IS NOT NULL
        AND CAST(S.FECHA_HORA_RETIRO_INSTAL AS DATE) = COALESCE(:PFECHA, CURRENT_DATE)
    ) SF
    ORDER BY
      CASE SF.TIPO_SALIDA
        WHEN 'Traslado' THEN 0
        WHEN 'Instalación' THEN 1
        ELSE 2
      END,
      SF.HORA_SALIDA ASC
    INTO :HORA_SALIDA, :TIPO_SALIDA, :NOMBRE_EXTINTO, :VEHICULO_EMPLEADO, :ORIGEN, :DESTINO
  DO
    SUSPEND;
END
