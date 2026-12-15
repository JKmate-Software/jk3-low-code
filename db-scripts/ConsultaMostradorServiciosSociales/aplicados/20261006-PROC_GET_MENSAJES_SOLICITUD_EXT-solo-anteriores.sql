-- Change OpenSpec: amo-consulta-mostrador-ss-historial-contactos-titulares (revisión 2026-10-06)
-- "Historial de titulares" pasa a mostrar solo los titulares ANTERIORES de la solicitud; los del titular
-- actual ya se ven en la sub-solapa "Titular actual".
--
-- Misma firma y mismas columnas de salida que la versión aplicada (20261006-PROC_GET_MENSAJES_SOLICITUD_EXT.sql):
-- solo cambia la lógica interna. Consumidores (JKMT_DONDE_SE_USA): webservices PROC_GET_MENSAJES_SOLICITUD_EXT y
-- FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT, usados solo desde abm/ConsultaMostradorServiciosSociales.
-- Sin cambios de JS ni de webservices. Aplicar en cada base donde ya exista el SP (DESARROLLO, Plenitud).

CREATE OR ALTER PROCEDURE PROC_GET_MENSAJES_SOLICITUD_EXT (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    COD_MENSAJE INTEGER,
    MENSAJE BLOB SUB_TYPE TEXT,
    FECHA_HORA TIMESTAMP,
    COD_CATEGORIA_MENSAJE INTEGER,
    CATEGORIA VARCHAR(50),
    COD_USUARIO INTEGER,
    USUARIO VARCHAR(50),
    COD_CLIENTE INTEGER,
    TITULAR VARCHAR(100),
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/*
  Nombre: PROC_GET_MENSAJES_SOLICITUD_EXT
  Descripción: Devuelve los MENSAJES_CLIENTES de los titulares ANTERIORES de la solicitud
    P_COD_CONFIGURACION, ordenados por FECHA_HORA descendente. Titular anterior: figura en
    HIST_CONFIG_CUOTA_PER_CLI para esa solicitud con una categoría de CAT_AFILIADO cuyo PARENTESCO es
    'Titular', y hoy NO es titular de la solicitud en CONFIG_CUOTA_PER_CLIENTES (el historial también
    registra al titular vigente, por eso se lo excluye explícitamente). Un ex titular que hoy es
    dependiente se incluye. Sin mensajes no devuelve filas; con P_COD_CONFIGURACION nulo devuelve una
    sola fila con RESULTADO = 0.
  Última modificación: 2026-10-06 - solo titulares anteriores (change
    amo-consulta-mostrador-ss-historial-contactos-titulares)
*/
BEGIN
  IF (:P_COD_CONFIGURACION IS NULL) THEN
  BEGIN
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe indicar la solicitud (P_COD_CONFIGURACION).';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  MENSAJE_ERROR = NULL;

  FOR
    SELECT MC.COD_MENSAJE_CLIENTE, MC.MENSAJE, MC.FECHA_HORA, MC.COD_CATEGORIA_MENSAJE, CM.CATEGORIA,
           MC.COD_USUARIO, U.ALIAS, MC.COD_CLIENTE, CL.NOMBRE
    FROM (
        SELECT DISTINCT H.COD_CLIENTE
        FROM HIST_CONFIG_CUOTA_PER_CLI H
        INNER JOIN CAT_AFILIADO CA ON CA.COD_CATEGORIA = H.COD_CATEGORIA_AFILIADO
        WHERE H.COD_CONFIGURACION = :P_COD_CONFIGURACION
          AND CA.PARENTESCO = 'Titular'
          AND NOT EXISTS (
              SELECT 1
              FROM CONFIG_CUOTA_PER_CLIENTES C
              INNER JOIN CAT_AFILIADO CA2 ON CA2.COD_CATEGORIA = C.COD_CATEGORIA_AFILIADO
              WHERE C.COD_CONFIGURACION = H.COD_CONFIGURACION
                AND C.COD_CLIENTE = H.COD_CLIENTE
                AND CA2.PARENTESCO = 'Titular'
          )
    ) T
    INNER JOIN MENSAJES_CLIENTES MC ON MC.COD_CLIENTE = T.COD_CLIENTE
    INNER JOIN CLIENTES CL ON CL.COD_CLIENTE = MC.COD_CLIENTE
    INNER JOIN USUARIOS U ON U.COD_USUARIO = MC.COD_USUARIO
    LEFT JOIN CAT_MENSAJE CM ON CM.COD_CATEGORIA_MENSAJE = MC.COD_CATEGORIA_MENSAJE
    ORDER BY MC.FECHA_HORA DESC
    INTO :COD_MENSAJE, :MENSAJE, :FECHA_HORA, :COD_CATEGORIA_MENSAJE, :CATEGORIA,
         :COD_USUARIO, :USUARIO, :COD_CLIENTE, :TITULAR
  DO
    SUSPEND;
END
