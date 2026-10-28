-- Change: flc-estados-accionables-tickets | Task: 4.1 | Server: manual | Aplicado: 2026-10-20
-- Migración de ~1180 tickets activos con resultado viejo (EN TRÁMITE genérico, INICIADO,
-- INICIADO Y EN TRÁMITE, A PRESUPUESTAR) a EN GESTIÓN. Inserta un hito NUEVO por reclamo
-- (MENSAJES_CLIENTES + DET_RECLAMOS_CLIENTES) -- nunca UPDATE sobre el historial existente (ver
-- design.md). Se usa EXECUTE BLOCK con un cursor FOR SELECT (no una sentencia INSERT...SELECT en
-- cada tabla) porque COD_MENSAJE_CLIENTE debe coincidir entre ambas tablas por reclamo y Firebird
-- no permite correlacionar un GEN_ID generado en un INSERT...SELECT con otro INSERT...SELECT
-- aparte; el cursor no aplica ninguna lógica de negocio por fila, solo copia valores (mismo
-- resultado nuevo para todos, mismo patrón que cualquier alta de hito).
-- COD_USUARIO=22 (confirmado con el desarrollador) para estos hitos automáticos.
-- Resuelve 'EN GESTIÓN' y la categoría de mensaje (macro CATMENTICK) por subquery, no hardcodeado,
-- para que este mismo script sirva igual al replicarlo en producción.
-- Filas de catálogo ya corregidas por los fixes previos de esta tarea: RESULTADOS_RECLAMOS 18
-- ('A PRESUPUESTAR') bajo COD_ESTADO_RECLAMO=2 (EN TRÁMITE) -- debe correr después de ese fix.
-- No es destructivo sobre el historial (solo agrega filas) -> no lleva rollback aparte.
-- Resultado real al aplicar en DESARROLLO: 1259 tickets migrados (verificado por lectura).

SET TERM ^ ;

EXECUTE BLOCK AS
  DECLARE VARIABLE V_COD_RECLAMO INTEGER;
  DECLARE VARIABLE V_COD_CLIENTE INTEGER;
  DECLARE VARIABLE V_COD_USUARIO_DESTINO INTEGER;
  DECLARE VARIABLE V_COD_CATEGORIA_MENSAJE INTEGER;
  DECLARE VARIABLE V_COD_RESULTADO_EN_GESTION INTEGER;
  DECLARE VARIABLE V_COD_MENSAJE_CLIENTE INTEGER;
  DECLARE VARIABLE V_FECHA_HORA TIMESTAMP;
BEGIN
  SELECT VALOR_ENTERO
  FROM PROC_GET_CONFIG_GENERAL_X_MACRO('CATMENTICK')
  INTO :V_COD_CATEGORIA_MENSAJE;

  SELECT COD_RESULTADO_RECLAMO
  FROM RESULTADOS_RECLAMOS
  WHERE DESCRIPCION = 'EN GESTIÓN'
  INTO :V_COD_RESULTADO_EN_GESTION;

  FOR
    SELECT D.COD_RECLAMO, R.COD_CLIENTE, D.COD_USUARIO_DESTINO
    FROM DET_RECLAMOS_CLIENTES D
    JOIN RECLAMOS R
      ON R.COD_RECLAMO = D.COD_RECLAMO
    JOIN RESULTADOS_RECLAMOS RR
      ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
    WHERE RR.DESCRIPCION IN ('EN TRÁMITE', 'INICIADO', 'INICIADO Y EN TRÁMITE', 'A PRESUPUESTAR')
      AND NOT EXISTS (
        SELECT 1
        FROM DET_RECLAMOS_CLIENTES D2
        WHERE D2.COD_RECLAMO = D.COD_RECLAMO
          AND (
               D2.FECHA_ORDEN > D.FECHA_ORDEN
            OR (
                 D2.FECHA_ORDEN = D.FECHA_ORDEN
             AND D2.COD_MENSAJE_CLIENTE > D.COD_MENSAJE_CLIENTE
               )
              )
      )
    INTO :V_COD_RECLAMO, :V_COD_CLIENTE, :V_COD_USUARIO_DESTINO
  DO
  BEGIN
    V_FECHA_HORA = CURRENT_TIMESTAMP;
    V_COD_MENSAJE_CLIENTE = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

    INSERT INTO MENSAJES_CLIENTES (
      COD_CLIENTE,
      FECHA_HORA,
      COD_CATEGORIA_MENSAJE,
      COD_USUARIO,
      MENSAJE,
      LEIDO,
      COD_USUARIO_DESTINO,
      COD_MENSAJE_CLIENTE,
      FECHA_HORA_CREO
    )
    VALUES (
      :V_COD_CLIENTE,
      :V_FECHA_HORA,
      :V_COD_CATEGORIA_MENSAJE,
      22,
      'Migración automática (flc-estados-accionables-tickets): reclasificado a EN GESTIÓN.',
      0,
      :V_COD_USUARIO_DESTINO,
      :V_COD_MENSAJE_CLIENTE,
      :V_FECHA_HORA
    );

    INSERT INTO DET_RECLAMOS_CLIENTES (
      COD_RECLAMO,
      COD_RESULTADO_RECLAMO,
      COD_MENSAJE_CLIENTE,
      FECHA_ORDEN,
      COD_USUARIO_DESTINO
    )
    VALUES (
      :V_COD_RECLAMO,
      :V_COD_RESULTADO_EN_GESTION,
      :V_COD_MENSAJE_CLIENTE,
      :V_FECHA_HORA,
      :V_COD_USUARIO_DESTINO
    );
  END
END
^

SET TERM ; ^
