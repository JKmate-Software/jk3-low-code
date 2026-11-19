-- Change: flcd-asociar-factura-ticket-interno | Task: 3.5 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-10-26
-- Rollback: db-scripts/detalleTicketInterno/rollback/20261026-ajustar-hito-mensaje-asociar-factura-rollback.sql
--
-- Motivo (verificación manual, ver openspec/changes/flcd-asociar-factura-ticket-interno/tasks.md 3.5):
-- PROC_GET_HITOS_TICKET_PORTAL prioriza la clasificación CAMBIO_ESTADO por sobre el texto real del
-- mensaje: cualquier fila de DET_RECLAMOS_CLIENTES cuyo COD_RESULTADO_RECLAMO haga que ESTADO_RECLAMO
-- cambie respecto a la fila anterior pisa TEXTO_HITO con el genérico "Estado cambiado de X a Y",
-- aunque esa misma fila lleve un MENSAJE real armado a mano (mismo patrón ya usado por
-- PRV_CERRAR_RECLAMO y PROC_APR_PRES_TICKET_PORTAL). Como este SP lleva el ticket a FACTURADO
-- (resultado 16, ESTADOS_RECLAMOS.FINALIZADO = 1), la fila con el mensaje "Se asocio la Factura..."
-- caía en esa rama y nunca se veía en el chat principal.
--
-- Fix, acotado a este SP (no se toca PROC_GET_HITOS_TICKET_PORTAL ni ningún otro consumidor
-- compartido -- confirmado con el desarrollador, ver AskUserQuestion de la sesión): se inserta en DOS
-- filas en vez de una.
--   1. Fila de transición: aplica COD_RESULTADO_RECLAMO = V_COD_RESULTADO_FACTURADO -- es la que
--      dispara el cambio de ESTADO_RECLAMO y se ve como separador de sistema ("Estado cambiado de X
--      a Finalizado"). Lleva el mismo texto en MENSAJES_CLIENTES.MENSAJE por simplicidad (no se
--      renderiza, PROC_GET_HITOS_TICKET_PORTAL lo pisa con el texto genérico).
--   2. Fila de mensaje: mismo COD_RESULTADO_RECLAMO (ya no dispara una segunda transición de estado),
--      ordenada después por COD_MENSAJE_CLIENTE (GEN_ID correlativo) -- cae en la rama default
--      (TIPO_HITO = 'MENSAJE') y se renderiza como burbuja de chat normal con el detalle de la
--      Factura.
--
-- Sin cambio de firma (mismos parámetros de entrada, mismas columnas de RETURNS). COD_MENSAJE_CLIENTE
-- de salida sigue siendo el de la fila de mensaje real (la visible), no el de transición.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_ASOCIAR_FACTURA_TICKET (
    P_COD_RECLAMO INTEGER,
    P_COD_TALONARIO INTEGER,
    P_NRO_COMPROBANTE CHAR(15),
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_MENSAJE_CLIENTE INTEGER
)
AS
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
DECLARE VARIABLE V_PERMITE_FACTURAR SMALLINT;
DECLARE VARIABLE V_ALIAS VARCHAR(50);
DECLARE VARIABLE V_TIPO_COMPROBANTE VARCHAR(25);
DECLARE VARIABLE V_COD_RESULTADO_ACTUAL INTEGER;
DECLARE VARIABLE V_FINALIZADO SMALLINT;
DECLARE VARIABLE V_COD_USUARIO_DESTINO INTEGER;
DECLARE VARIABLE V_COD_CATEGORIA_MENSAJE INTEGER;
DECLARE VARIABLE V_MENSAJE BLOB SUB_TYPE TEXT;
DECLARE VARIABLE V_FECHA_HORA TIMESTAMP;
DECLARE VARIABLE V_COD_RESULTADO_FACTURADO INTEGER;
DECLARE VARIABLE V_COD_MENSAJE_TRANSICION INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  COD_MENSAJE_CLIENTE = NULL;
  V_FECHA_HORA = CURRENT_TIMESTAMP;

  SELECT R.COD_CLIENTE
  FROM RECLAMOS R
  WHERE R.COD_RECLAMO = :P_COD_RECLAMO
  INTO :V_COD_CLIENTE;

  IF (V_COD_CLIENTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el ticket indicado.';
    SUSPEND;
    EXIT;
  END

  SELECT U.PERMITE_FACTURAR, U.ALIAS
  FROM USUARIOS U
  WHERE U.COD_USUARIO = :P_COD_USUARIO
  INTO :V_PERMITE_FACTURAR, :V_ALIAS;

  IF (COALESCE(:V_PERMITE_FACTURAR, 0) = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El usuario no tiene permiso para facturar.';
    SUSPEND;
    EXIT;
  END

  SELECT TC.TIPO_COMPROBANTE
  FROM COMPROBANTES C
  JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = C.COD_TIPO_COMPROBANTE
  WHERE C.COD_TALONARIO = :P_COD_TALONARIO
    AND C.NRO_COMPROBANTE = :P_NRO_COMPROBANTE
  INTO :V_TIPO_COMPROBANTE;

  IF (V_TIPO_COMPROBANTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el comprobante indicado.';
    SUSPEND;
    EXIT;
  END

  IF (V_TIPO_COMPROBANTE <> 'Factura') THEN
  BEGIN
    MENSAJE_ERROR = 'El comprobante seleccionado no es una Factura.';
    SUSPEND;
    EXIT;
  END

  SELECT FIRST 1 D.COD_RESULTADO_RECLAMO, ER.FINALIZADO, D.COD_USUARIO_DESTINO
  FROM DET_RECLAMOS_CLIENTES D
  JOIN RESULTADOS_RECLAMOS RR ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
  JOIN ESTADOS_RECLAMOS ER ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
  WHERE D.COD_RECLAMO = :P_COD_RECLAMO
  ORDER BY D.FECHA_ORDEN DESC, D.COD_MENSAJE_CLIENTE DESC
  INTO :V_COD_RESULTADO_ACTUAL, :V_FINALIZADO, :V_COD_USUARIO_DESTINO;

  IF (V_COD_RESULTADO_ACTUAL IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'El ticket no tiene un resultado actual.';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:V_FINALIZADO, 0) = 1) THEN
  BEGIN
    MENSAJE_ERROR = 'El ticket ya esta finalizado.';
    SUSPEND;
    EXIT;
  END

  SELECT VALOR_ENTERO
  FROM PROC_GET_CONFIG_GENERAL_X_MACRO('TICKFACTDO')
  INTO :V_COD_RESULTADO_FACTURADO;

  IF (V_COD_RESULTADO_FACTURADO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta configurar el resultado de ticket facturado (macro TICKFACTDO).';
    SUSPEND;
    EXIT;
  END

  IF (EXISTS (
    SELECT 1 FROM RECLAMOS_COMPROBANTES RC
    WHERE RC.COD_TALONARIO = :P_COD_TALONARIO
      AND RC.NRO_COMPROBANTE = :P_NRO_COMPROBANTE
      AND RC.COD_RECLAMO = :P_COD_RECLAMO
  )) THEN
  BEGIN
    MENSAJE_ERROR = 'El comprobante ya esta asociado a este ticket.';
    SUSPEND;
    EXIT;
  END

  INSERT INTO RECLAMOS_COMPROBANTES (COD_TALONARIO, NRO_COMPROBANTE, COD_RECLAMO)
  VALUES (:P_COD_TALONARIO, :P_NRO_COMPROBANTE, :P_COD_RECLAMO);

  SELECT VALOR_ENTERO
  FROM PROC_GET_CONFIG_GENERAL_X_MACRO('CATMENTICK')
  INTO :V_COD_CATEGORIA_MENSAJE;

  V_MENSAJE = 'Se asocio la Factura Nro. ' || TRIM(:P_NRO_COMPROBANTE) || ' (Talonario ' ||
    CAST(:P_COD_TALONARIO AS VARCHAR(10)) || '). Usuario: ' || COALESCE(:V_ALIAS, '') ||
    '. Fecha: ' || CAST(:V_FECHA_HORA AS VARCHAR(30)) || '.';

  -- Fila 1 de 2: aplica la transicion de resultado. PROC_GET_HITOS_TICKET_PORTAL la clasifica como
  -- CAMBIO_ESTADO (se ve como separador "Estado cambiado de X a Finalizado") y descarta el MENSAJE
  -- real de esta fila para mostrarlo -- ver encabezado. El texto se repite igual por simplicidad,
  -- no se muestra.
  V_COD_MENSAJE_TRANSICION = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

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
    :P_COD_USUARIO,
    :V_MENSAJE,
    0,
    :V_COD_USUARIO_DESTINO,
    :V_COD_MENSAJE_TRANSICION,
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
    :P_COD_RECLAMO,
    :V_COD_RESULTADO_FACTURADO,
    :V_COD_MENSAJE_TRANSICION,
    :V_FECHA_HORA,
    :V_COD_USUARIO_DESTINO
  );

  -- Fila 2 de 2: mismo COD_RESULTADO_RECLAMO que la fila anterior -- ESTADO_RECLAMO ya no cambia
  -- respecto a ella, así que PROC_GET_HITOS_TICKET_PORTAL cae en la rama default (TIPO_HITO =
  -- 'MENSAJE') y renderiza esta fila como burbuja de chat normal con el detalle de la Factura.
  -- GEN_ID correlativo asegura que ordene después de la fila de transición (mismo FECHA_ORDEN).
  COD_MENSAJE_CLIENTE = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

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
    :P_COD_USUARIO,
    :V_MENSAJE,
    0,
    :V_COD_USUARIO_DESTINO,
    :COD_MENSAJE_CLIENTE,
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
    :P_COD_RECLAMO,
    :V_COD_RESULTADO_FACTURADO,
    :COD_MENSAJE_CLIENTE,
    :V_FECHA_HORA,
    :V_COD_USUARIO_DESTINO
  );

  RESULTADO = 1;
  SUSPEND;
END
^

SET TERM ; ^
