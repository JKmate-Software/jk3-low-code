-- Change OpenSpec: ba-notificacion-agendamiento-evento-usuario-distinto (Tarea JKmate #7135).
-- Además de los dos parámetros de salida nuevos, este script corrige EVENTO y DESCRIPCION a los
-- tipos reales de producción (VARCHAR(200) y BLOB SUB_TYPE 1 SEGMENT SIZE 1 respectivamente, ver DDL
-- de producción pegado por el desarrollador) -- DESARROLLO tenía VARCHAR(70)/VARCHAR(3000), una
-- divergencia previa a este change. Se corrige acá para que ambos ambientes queden alineados. El
-- webservice que expone este SP se actualiza en consecuencia (ver tarea de BD/webservice).
--
-- El SP ya resuelve internamente (V_COD_USUARIO_AGENDA) a quien corresponde notificar y ya inserta
-- la fila en NOTIF_MENSAJE_TICKET (TIPO_NOTIF 6) cuando corresponde -- esa resolución nunca sale del
-- SP hoy. Se agregan dos parámetros de salida nuevos, análogos a HUBO_CAMBIO_ESTADO/COD_CLIENTE_NOTIF
-- ya existentes para el caso del cliente: HUBO_NOTIF_AGENDA (1 si se insertó la notificación de
-- agendamiento) y COD_USUARIO_NOTIF_AGENDA (el COD_USUARIO destino, V_COD_USUARIO_AGENDA). Con esto
-- el JS llamador (170421186-FORM_SCRIPTS.js) puede disparar ControlesChat.Send hacia el usuario
-- correcto sin reimplementar en JS la lógica de "quién es el dueño de la agenda y corresponde
-- notificarlo". Bajo riesgo: get_dependencies confirma un único consumidor
-- (abm/agendaEventoTickets, actualizado en el mismo change) y solo se agregan columnas de salida
-- nuevas, sin tocar firma ni campos existentes. Resto del procedure sin cambios.

CREATE OR ALTER PROCEDURE PROC_GRABAR_EVT_TICKETS (
    FECHA TIMESTAMP,
    COD_AGENDA INTEGER,
    EVENTO VARCHAR(200),
    DESCRIPCION BLOB SUB_TYPE 1 SEGMENT SIZE 1,
    TODO_DIA INTEGER,
    TIEMPO_AVISO INTEGER,
    REALIZADO SMALLINT,
    TIPO_AVISO VARCHAR(6),
    FECHA_EVENTO TIMESTAMP,
    EJECUTABLE VARCHAR(80),
    MANDA_MAIL SMALLINT,
    FECHA_HASTA TIMESTAMP,
    COD_USUARIO_CREADOR INTEGER,
    COD_CONFIGURACION INTEGER,
    COD_CREDITO INTEGER,
    COD_MEDIO_COBRO INTEGER,
    FECHA_HASTA_EMISION TIMESTAMP,
    COD_MENSAJE_CLIENTE INTEGER,
    COD_RECLAMO INTEGER,
    P_INTERNO SMALLINT,
    COD_ASIGNACION_JK3 INTEGER,
    P_COD_USUARIO_ACTOR INTEGER
)
RETURNS (
    RESULTADO INTEGER,
    MENSAJE_ERROR VARCHAR(400),
    COD_EVENTO_RESULTADO INTEGER,
    HUBO_CAMBIO_ESTADO SMALLINT,
    COD_CLIENTE_NOTIF INTEGER,
    HUBO_NOTIF_AGENDA SMALLINT,
    COD_USUARIO_NOTIF_AGENDA INTEGER
)
AS
DECLARE VARIABLE COD_EVENTO INTEGER;
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
DECLARE VARIABLE V_COD_MENSAJE_CLIENTE INTEGER;
DECLARE VARIABLE V_COD_RESULTADO_RECLAMO INTEGER;
DECLARE VARIABLE V_COD_RESULTADO_ANTERIOR INTEGER;
DECLARE VARIABLE V_COD_ESTADO_ANTERIOR INTEGER;
DECLARE VARIABLE V_COD_ESTADO_NUEVO INTEGER;
DECLARE VARIABLE V_DESCRIPCION_RESULTADO_NUEVO VARCHAR(100);
DECLARE VARIABLE V_ESTADO_NUEVO_TEXTO VARCHAR(50);
DECLARE VARIABLE V_COD_MENSAJE_AUX INTEGER;
DECLARE VARIABLE V_COD_CATEGORIA_MENSAJE INTEGER;
DECLARE VARIABLE V_COD_USUARIO_DESTINO INTEGER;
DECLARE VARIABLE V_COD_USUARIO_AGENDA INTEGER;
DECLARE VARIABLE V_COD_USUARIO_MENSAJE INTEGER;
DECLARE VARIABLE V_USUARIO_AGENDA VARCHAR(100);
DECLARE VARIABLE V_FECHA_HORA TIMESTAMP;
DECLARE VARIABLE V_MENSAJE VARCHAR(3000);
DECLARE VARIABLE V_NOTIF_RESULTADO SMALLINT;
DECLARE VARIABLE V_NOTIF_MENSAJE_ERROR VARCHAR(500);
-- ba-notificaciones-asignacion-agendamiento-ticket: variables para el disparo de notificación
-- "Evento de ticket agendado" al dueño de la agenda.
DECLARE VARIABLE V_NOMBRE_ALIAS_ACTOR VARCHAR(100);
BEGIN
  RESULTADO = -1;
  MENSAJE_ERROR = 'Ocurrio un error al intentar insertar los datos en la tabla EVENTOS. ';
  COD_EVENTO = NULL;
  HUBO_CAMBIO_ESTADO = 0;
  COD_CLIENTE_NOTIF = NULL;
  -- ba-notificacion-agendamiento-evento-usuario-distinto: valores por defecto de los parámetros de
  -- salida nuevos, análogos a HUBO_CAMBIO_ESTADO/COD_CLIENTE_NOTIF.
  HUBO_NOTIF_AGENDA = 0;
  COD_USUARIO_NOTIF_AGENDA = NULL;
  V_FECHA_HORA = CURRENT_TIMESTAMP;

  IF (:COD_RECLAMO IS NOT NULL) THEN
  BEGIN
    SELECT R.COD_CLIENTE
    FROM RECLAMOS R
    WHERE R.COD_RECLAMO = :COD_RECLAMO
    INTO :V_COD_CLIENTE;

    IF (V_COD_CLIENTE IS NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'No existe el ticket indicado.';
      SUSPEND;
      EXIT;
    END

    SELECT VALOR_ENTERO
    FROM PROC_GET_CONFIG_GENERAL_X_MACRO('TICKAGEND')
    INTO :V_COD_RESULTADO_RECLAMO;

    IF (V_COD_RESULTADO_RECLAMO IS NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'No esta configurada la macro TICKAGEND.';
      SUSPEND;
      EXIT;
    END

    SELECT VALOR_ENTERO
    FROM PROC_GET_CONFIG_GENERAL_X_MACRO('CATMENTICK')
    INTO :V_COD_CATEGORIA_MENSAJE;

    IF (V_COD_CATEGORIA_MENSAJE IS NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'No esta configurada la macro CATMENTICK.';
      SUSPEND;
      EXIT;
    END

    SELECT FIRST 1
      D.COD_USUARIO_DESTINO,
      D.COD_RESULTADO_RECLAMO
    FROM DET_RECLAMOS_CLIENTES D
    WHERE D.COD_RECLAMO = :COD_RECLAMO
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
    INTO :V_COD_USUARIO_DESTINO,
         :V_COD_RESULTADO_ANTERIOR;

    IF (:V_COD_RESULTADO_ANTERIOR IS NOT NULL) THEN
    BEGIN
      SELECT COD_ESTADO_RECLAMO
      FROM RESULTADOS_RECLAMOS
      WHERE COD_RESULTADO_RECLAMO = :V_COD_RESULTADO_ANTERIOR
      INTO :V_COD_ESTADO_ANTERIOR;
    END

    SELECT COD_ESTADO_RECLAMO, DESCRIPCION
    FROM RESULTADOS_RECLAMOS
    WHERE COD_RESULTADO_RECLAMO = :V_COD_RESULTADO_RECLAMO
    INTO :V_COD_ESTADO_NUEVO, :V_DESCRIPCION_RESULTADO_NUEVO;

    SELECT FIRST 1
      U.COD_USUARIO,
      COALESCE(U.NOMBRE, U.ALIAS)
    FROM USUARIOS U
    WHERE U.COD_AGENDA_EVENTO = :COD_AGENDA
    INTO :V_COD_USUARIO_AGENDA,
         :V_USUARIO_AGENDA;

    IF (V_COD_USUARIO_AGENDA IS NOT NULL) THEN
      V_COD_USUARIO_DESTINO = :V_COD_USUARIO_AGENDA;

    IF (V_USUARIO_AGENDA IS NULL) THEN
    BEGIN
      SELECT COALESCE(U.NOMBRE, U.ALIAS)
      FROM USUARIOS U
      WHERE U.COD_USUARIO = :V_COD_USUARIO_DESTINO
      INTO :V_USUARIO_AGENDA;
    END

    IF (V_USUARIO_AGENDA IS NULL) THEN
      V_USUARIO_AGENDA = 'usuario';

    V_COD_USUARIO_MENSAJE = COALESCE(:COD_USUARIO_CREADOR, :V_COD_USUARIO_DESTINO, :V_COD_USUARIO_AGENDA);

    IF (V_COD_USUARIO_MENSAJE IS NULL) THEN
    BEGIN
      MENSAJE_ERROR = 'Debe indicar un usuario para registrar el hito de agenda.';
      SUSPEND;
      EXIT;
    END
  END

  COD_EVENTO = GEN_ID(GEN_EVENTOS,1);

  INSERT INTO EVENTOS (
    COD_EVENTO          ,   COD_AGENDA          ,
    FECHA               ,   TODO_DIA            ,
    EVENTO              ,   DESCRIPCION         ,
    TIEMPO_AVISO        ,   REALIZADO           ,
    TIPO_AVISO          ,   FECHA_EVENTO        ,
    EJECUTABLE          ,   MANDA_MAIL          ,
    FECHA_HASTA         ,   COD_USUARIO_CREADOR ,
    COD_CONFIGURACION   ,   COD_CREDITO         ,
    COD_MEDIO_COBRO     ,   FECHA_HASTA_EMISION ,
    COD_RECLAMO         ,   INTERNO             ,
    COD_ASIGNACION_JK3  ,   COD_CLIENTE)
  VALUES(
    :COD_EVENTO          ,   :COD_AGENDA          ,
    :FECHA               ,   :TODO_DIA            ,
    :EVENTO              ,   :DESCRIPCION         ,
    :TIEMPO_AVISO        ,   :REALIZADO           ,
    :TIPO_AVISO          ,   :FECHA_EVENTO        ,
    :EJECUTABLE          ,   :MANDA_MAIL          ,
    :FECHA_HASTA         ,   :COD_USUARIO_CREADOR ,
    :COD_CONFIGURACION   ,   :COD_CREDITO         ,
    :COD_MEDIO_COBRO     ,   :FECHA_HASTA_EMISION ,
    :COD_RECLAMO         ,   :P_INTERNO           ,
    :COD_ASIGNACION_JK3  ,   :V_COD_CLIENTE
  );

  IF (:COD_MENSAJE_CLIENTE IS NOT NULL) THEN
  BEGIN
    UPDATE MENSAJES_CLIENTES SET COD_EVENTO=:COD_EVENTO
    WHERE COD_MENSAJE_CLIENTE = :COD_MENSAJE_CLIENTE;
  END

  -- ba-notificaciones-asignacion-agendamiento-ticket: notificación "Evento de ticket agendado"
  -- (TIPO_NOTIF 6) al dueño de la agenda, salvo autoagendamiento. Compara contra P_COD_USUARIO_ACTOR
  -- (el usuario logueado real que ejecuta la acción) -- NO contra COD_USUARIO_CREADOR, que es el
  -- dueño de la agenda principal (mismo valor que V_COD_USUARIO_AGENDA, ver comentario de arriba del
  -- script). Si P_COD_USUARIO_ACTOR no viene informado, no se dispara (no hay forma confiable de
  -- saber si es autoagendamiento). Independiente de P_INTERNO -- a diferencia del bloque de "cambio
  -- de estado" (que notifica al cliente), acá el destino es el desarrollador dueño de la agenda.
  IF (:COD_RECLAMO IS NOT NULL
      AND :V_COD_USUARIO_AGENDA IS NOT NULL
      AND :P_COD_USUARIO_ACTOR IS NOT NULL
      AND :V_COD_USUARIO_AGENDA <> :P_COD_USUARIO_ACTOR) THEN
  BEGIN
    SELECT COALESCE(NOMBRE, ALIAS)
    FROM USUARIOS
    WHERE COD_USUARIO = :P_COD_USUARIO_ACTOR
    INTO :V_NOMBRE_ALIAS_ACTOR;

    SELECT RESULTADO, MENSAJE_ERROR
    FROM PROC_INS_NOTIF_MSJ_TICKET(:COD_RECLAMO, NULL, :V_COD_USUARIO_AGENDA, NULL, 6,
      :V_NOMBRE_ALIAS_ACTOR || ' te agendó el ticket #' || :COD_RECLAMO)
    INTO :V_NOTIF_RESULTADO, :V_NOTIF_MENSAJE_ERROR;

    -- ba-notificacion-agendamiento-evento-usuario-distinto: exponer al JS llamador si se insertó la
    -- notificación de agenda y a quién, para que pueda disparar ControlesChat.Send en vivo.
    IF (:V_NOTIF_RESULTADO = 1) THEN
    BEGIN
      HUBO_NOTIF_AGENDA = 1;
      COD_USUARIO_NOTIF_AGENDA = :V_COD_USUARIO_AGENDA;
    END
  END

  IF (:COD_RECLAMO IS NOT NULL AND COALESCE(:P_INTERNO,0) = 0) THEN
  BEGIN
    V_MENSAJE = 'Ticket agendado el dia '
      || CAST(CAST(COALESCE(:FECHA_EVENTO, :V_FECHA_HORA) AS DATE) AS VARCHAR(10))
      || ' a las ' || SUBSTRING(CAST(CAST(COALESCE(:FECHA_EVENTO, :V_FECHA_HORA) AS TIME) AS VARCHAR(13)) FROM 1 FOR 8)
      || ' horas para el usuario ' || :V_USUARIO_AGENDA;

    IF (:V_COD_ESTADO_ANTERIOR IS NULL OR :V_COD_ESTADO_ANTERIOR <> :V_COD_ESTADO_NUEVO) THEN
    BEGIN
      V_COD_MENSAJE_AUX = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

      INSERT INTO MENSAJES_CLIENTES (
        COD_CLIENTE,
        FECHA_HORA,
        COD_CATEGORIA_MENSAJE,
        COD_USUARIO,
        MENSAJE,
        LEIDO,
        COD_EVENTO,
        COD_USUARIO_DESTINO,
        COD_MENSAJE_CLIENTE,
        FECHA_HORA_AGENDA,
        FECHA_HORA_CREO
      )
      VALUES (
        :V_COD_CLIENTE,
        :V_FECHA_HORA,
        :V_COD_CATEGORIA_MENSAJE,
        :V_COD_USUARIO_MENSAJE,
        'Estado cambiado a ' || COALESCE(:V_DESCRIPCION_RESULTADO_NUEVO, ''),
        0,
        :COD_EVENTO,
        :V_COD_USUARIO_DESTINO,
        :V_COD_MENSAJE_AUX,
        COALESCE(:FECHA_EVENTO, :V_FECHA_HORA),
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
        :COD_RECLAMO,
        :V_COD_RESULTADO_RECLAMO,
        :V_COD_MENSAJE_AUX,
        :V_FECHA_HORA,
        :V_COD_USUARIO_DESTINO
      );

      -- ba-notificaciones-campana-portal-tickets: la categoría gruesa de ESTADO sí cambió -- alta
      -- de la notificación de campana (TIPO_NOTIF 2) para el cliente dueño del ticket, reusando
      -- PROC_INS_NOTIF_MSJ_TICKET (misma transacción). El envío por socket (ControlesChat.Send)
      -- sigue siendo responsabilidad del JS llamador, que recibe HUBO_CAMBIO_ESTADO/
      -- COD_CLIENTE_NOTIF para saber si corresponde emitirlo.
      SELECT ESTADO
      FROM ESTADOS_RECLAMOS
      WHERE COD_ESTADO_RECLAMO = :V_COD_ESTADO_NUEVO
      INTO :V_ESTADO_NUEVO_TEXTO;

      SELECT RESULTADO, MENSAJE_ERROR
      FROM PROC_INS_NOTIF_MSJ_TICKET(:COD_RECLAMO, NULL, NULL, :V_COD_CLIENTE, 2, :V_ESTADO_NUEVO_TEXTO)
      INTO :V_NOTIF_RESULTADO, :V_NOTIF_MENSAJE_ERROR;

      IF (:V_NOTIF_RESULTADO = 1) THEN
      BEGIN
        HUBO_CAMBIO_ESTADO = 1;
        COD_CLIENTE_NOTIF = :V_COD_CLIENTE;
      END
    END

    V_COD_MENSAJE_CLIENTE = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

    INSERT INTO MENSAJES_CLIENTES (
      COD_CLIENTE,
      FECHA_HORA,
      COD_CATEGORIA_MENSAJE,
      COD_USUARIO,
      MENSAJE,
      LEIDO,
      COD_EVENTO,
      COD_USUARIO_DESTINO,
      COD_MENSAJE_CLIENTE,
      FECHA_HORA_AGENDA,
      FECHA_HORA_CREO
    )
    VALUES (
      :V_COD_CLIENTE,
      :V_FECHA_HORA,
      :V_COD_CATEGORIA_MENSAJE,
      :V_COD_USUARIO_MENSAJE,
      :V_MENSAJE,
      0,
      :COD_EVENTO,
      :V_COD_USUARIO_DESTINO,
      :V_COD_MENSAJE_CLIENTE,
      COALESCE(:FECHA_EVENTO, :V_FECHA_HORA),
      :V_FECHA_HORA
    );

    INSERT INTO DET_RECLAMOS_CLIENTES (
      COD_RECLAMO,
      COD_RESULTADO_RECLAMO,
      COD_MENSAJE_CLIENTE,
      FECHA_ORDEN,
      COD_USUARIO_DESTINO,
      TIPO_HITO
    )
    VALUES (
      :COD_RECLAMO,
      :V_COD_RESULTADO_RECLAMO,
      :V_COD_MENSAJE_CLIENTE,
      :V_FECHA_HORA,
      :V_COD_USUARIO_DESTINO,
      'AGENDA'
    );
  END

  RESULTADO = 1;
  MENSAJE_ERROR = '';
  COD_EVENTO_RESULTADO = COD_EVENTO;
  SUSPEND;
END
