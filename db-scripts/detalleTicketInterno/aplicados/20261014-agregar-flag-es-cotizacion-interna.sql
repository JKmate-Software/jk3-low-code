-- Change: ba-fix-detalleticketinterno-guardado-efectos-colaterales
-- Tarea JKmate: #6330
-- Motivo: PROC_INS_MEN_TICKET_PORTAL hoy infiere "es cotizacion interna" (ES_COTIZACION_INTERNA = 1)
-- unicamente de que P_COD_USUARIO_DESTINO llegue no nulo dentro del bloque que inserta P_MENSAJE.
-- Ese mismo parametro se reutiliza legitimamente para "a que usuario se reasigna/notifica el
-- ticket" desde el guardado general de edicion (BTN_GUARDAR_INFO_CLICK, abm/detalleTicketInterno),
-- que ya exige usuario asignado + comentario como campos obligatorios -- sin relacion con pedir una
-- cotizacion. Resultado: guardar la edicion general marca por error el mensaje como cotizacion
-- interna (bug reportado en la tarea).
--
-- Decision (design.md): se agrega un parametro de entrada explicito nuevo,
-- P_ES_COTIZACION_INTERNA SMALLINT DEFAULT 0, al final de la firma, y se gatea el bloque que arma
-- el hito Markdown de cotizacion (antes condicionado solo a P_COD_USUARIO_DESTINO IS NOT NULL) a
-- COALESCE(P_ES_COTIZACION_INTERNA, 0) = 1 AND P_COD_USUARIO_DESTINO IS NOT NULL. El DEFAULT 0
-- preserva el comportamiento actual de los 5 consumidores que no se tocan en este change (ver
-- proposal.md - Impact): siguen sin enviar el parametro nuevo, heredan el default, y el bloque
-- condicionado por P_COD_USUARIO_DESTINO IS NULL cae a la rama ELSE existente (insert plano, sin
-- ES_COTIZACION_INTERNA ni formato Markdown) -- exactamente el comportamiento correcto que ya
-- tenian antes de este bug. Unico invocador que pasa a enviar P_ES_COTIZACION_INTERNA: 1 es
-- enviarCotizacionInterna() (abm/detalleTicketInterno), el handler del boton dedicado "Enviar
-- Cotizacion Interna" -- unico flujo que debe poder marcar ES_COTIZACION_INTERNA = 1.
--
-- Cambio aditivo: agrega un parametro de entrada con DEFAULT, no quita ni renombra ningun parametro
-- ni columna de RETURNS existente. No se toca el bloque de P_PEDIDO_NORMALIZADO (la rama
-- "P_COD_USUARIO_DESTINO IS NULL" que decide si inserta un hito aparte) porque BTN_GUARDAR_INFO_CLICK
-- nunca envia P_PEDIDO_NORMALIZADO (confirmado leyendo
-- JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-17042249-BTN_GUARDAR_INFO_CLICK.js),
-- asi que esa rama queda fuera del alcance de este bugfix.

CREATE OR ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL (
    P_COD_RECLAMO INTEGER,
    P_COD_USUARIO INTEGER,
    P_MENSAJE BLOB SUB_TYPE TEXT,
    P_COD_USUARIO_DESTINO INTEGER,
    P_NUEVA_PRIORIDAD VARCHAR(15),
    P_NUEVO_TIPO_SISTEMA VARCHAR(6),
    P_ES_INTERNO SMALLINT,
    P_NUEVO_COD_RESULTADO_RECLAMO INTEGER,
    P_COD_MENSAJE_RESPUESTA INTEGER,
    P_PEDIDO_NORMALIZADO BLOB SUB_TYPE TEXT,
    P_CANTIDAD_HORAS_COTIZACION NUMERIC(18, 2),
    P_ES_VALOR_HORA SMALLINT,
    P_ES_COTIZACION_INTERNA SMALLINT DEFAULT 0
)
RETURNS (
    OK SMALLINT,
    ERROR_MSG VARCHAR(300),
    COD_MENSAJE_CLIENTE INTEGER,
    COD_RESULTADO_RECLAMO INTEGER
)
AS
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
  DECLARE VARIABLE V_FECHA_HORA TIMESTAMP;
  DECLARE VARIABLE V_COD_USUARIO_DESTINO INTEGER;
  DECLARE VARIABLE V_EXISTE_USUARIO_CLIENTE SMALLINT;
  DECLARE VARIABLE V_DE_CREAR SMALLINT;
  DECLARE VARIABLE V_COD_CATEGORIA_MENSAJE INTEGER;
  DECLARE VARIABLE V_COD_MENSAJE_AUX INTEGER;
  DECLARE VARIABLE V_PRIORIDAD_ACTUAL VARCHAR(15);
  DECLARE VARIABLE V_TIPO_SISTEMA_ACTUAL VARCHAR(6);
  DECLARE VARIABLE V_DESCRIPCION_RESULTADO VARCHAR(100);
  DECLARE VARIABLE V_MAX_MENSAJE INTEGER = 3000;
  DECLARE VARIABLE V_ALIAS_USUARIO_DESTINO VARCHAR(100);
  DECLARE VARIABLE V_TEXTO_HITO_COTIZACION BLOB SUB_TYPE TEXT;
  BEGIN
    OK = 0;
    ERROR_MSG = NULL;
    COD_MENSAJE_CLIENTE = NULL;
    COD_RESULTADO_RECLAMO = NULL;
    V_FECHA_HORA = CURRENT_TIMESTAMP;
    V_EXISTE_USUARIO_CLIENTE = 0;

    IF (:P_MENSAJE IS NULL
      AND (:P_NUEVA_PRIORIDAD IS NULL OR :P_NUEVA_PRIORIDAD = '')
      AND (:P_NUEVO_TIPO_SISTEMA IS NULL OR :P_NUEVO_TIPO_SISTEMA = '')
      AND :P_NUEVO_COD_RESULTADO_RECLAMO IS NULL
      AND :P_PEDIDO_NORMALIZADO IS NULL) THEN
    BEGIN
      ERROR_MSG = 'Debe indicar un mensaje, una nueva prioridad, un nuevo tipo de sistema, un nuevo estado o un pedido normalizado.';
      SUSPEND;
      EXIT;
    END

    IF (:P_MENSAJE IS NOT NULL AND CHAR_LENGTH(:P_MENSAJE) > :V_MAX_MENSAJE) THEN
    BEGIN
      ERROR_MSG = 'El mensaje excede la longitud maxima permitida (' || :V_MAX_MENSAJE || ' caracteres). Tiene ' || CHAR_LENGTH(:P_MENSAJE) || '.';
      SUSPEND;
      EXIT;
    END

    IF (COALESCE(:P_ES_INTERNO, 0) = 1) THEN
    BEGIN
      SELECT VALOR_ENTERO
      FROM PROC_GET_CONFIG_GENERAL_X_MACRO('CATMENPRIV')
      INTO :V_COD_CATEGORIA_MENSAJE;

      IF (V_COD_CATEGORIA_MENSAJE IS NULL) THEN
      BEGIN
        ERROR_MSG = 'No esta configurada la macro CATMENPRIV.';
        SUSPEND;
        EXIT;
      END
    END
    ELSE
    BEGIN
      SELECT VALOR_ENTERO
      FROM PROC_GET_CONFIG_GENERAL_X_MACRO('CATMENTICK')
      INTO :V_COD_CATEGORIA_MENSAJE;

      IF (V_COD_CATEGORIA_MENSAJE IS NULL) THEN
      BEGIN
        ERROR_MSG = 'No esta configurada la macro CATMENTICK.';
        SUSPEND;
        EXIT;
      END
    END

    SELECT R.COD_CLIENTE, R.PRIORIDAD, R.TIPO_SISTEMA
    FROM RECLAMOS R
    WHERE R.COD_RECLAMO = :P_COD_RECLAMO
    INTO :V_COD_CLIENTE, :V_PRIORIDAD_ACTUAL, :V_TIPO_SISTEMA_ACTUAL;

    IF (V_COD_CLIENTE IS NULL) THEN
    BEGIN
      ERROR_MSG = 'No existe el ticket indicado.';
      SUSPEND;
      EXIT;
    END

    SELECT U.DE_CREAR
    FROM USUARIOS U
    WHERE U.COD_USUARIO = :P_COD_USUARIO
    INTO :V_DE_CREAR;

    IF (COALESCE(:V_DE_CREAR, 0) = 0) THEN
    BEGIN
      SELECT FIRST 1 1
      FROM CLIENTES_USUARIOS CU
      WHERE CU.COD_CLIENTE = :V_COD_CLIENTE
        AND CU.COD_USUARIO = :P_COD_USUARIO
      INTO :V_EXISTE_USUARIO_CLIENTE;

      IF (COALESCE(:V_EXISTE_USUARIO_CLIENTE, 0) = 0) THEN
      BEGIN
        ERROR_MSG = 'El usuario no esta asociado al cliente del ticket.';
        SUSPEND;
        EXIT;
      END
    END

    IF (:P_NUEVO_COD_RESULTADO_RECLAMO IS NOT NULL AND COALESCE(:V_DE_CREAR, 0) = 0) THEN
    BEGIN
      ERROR_MSG = 'Solo un operador puede cambiar el estado del ticket.';
      SUSPEND;
      EXIT;
    END

    SELECT FIRST 1
      D.COD_RESULTADO_RECLAMO,
      D.COD_USUARIO_DESTINO
    FROM DET_RECLAMOS_CLIENTES D
    WHERE D.COD_RECLAMO = :P_COD_RECLAMO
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
    INTO :COD_RESULTADO_RECLAMO,
        :V_COD_USUARIO_DESTINO;

    IF (COD_RESULTADO_RECLAMO IS NULL) THEN
    BEGIN
      ERROR_MSG = 'El ticket no tiene un resultado actual.';
      SUSPEND;
      EXIT;
    END

    IF (:P_COD_USUARIO_DESTINO IS NOT NULL) THEN
      V_COD_USUARIO_DESTINO = :P_COD_USUARIO_DESTINO;

    IF (:P_NUEVA_PRIORIDAD IS NOT NULL AND :P_NUEVA_PRIORIDAD <> '' AND :P_NUEVA_PRIORIDAD <> COALESCE(:V_PRIORIDAD_ACTUAL, '')) THEN
    BEGIN
      UPDATE RECLAMOS
      SET PRIORIDAD = :P_NUEVA_PRIORIDAD
      WHERE COD_RECLAMO = :P_COD_RECLAMO;

      V_COD_MENSAJE_AUX = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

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
        'Prioridad cambiada a ' || :P_NUEVA_PRIORIDAD,
        0,
        :V_COD_USUARIO_DESTINO,
        :V_COD_MENSAJE_AUX,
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
        :COD_RESULTADO_RECLAMO,
        :V_COD_MENSAJE_AUX,
        :V_FECHA_HORA,
        :V_COD_USUARIO_DESTINO
      );

      COD_MENSAJE_CLIENTE = :V_COD_MENSAJE_AUX;
    END

    IF (:P_NUEVO_TIPO_SISTEMA IS NOT NULL AND :P_NUEVO_TIPO_SISTEMA <> '' AND :P_NUEVO_TIPO_SISTEMA <> COALESCE(:V_TIPO_SISTEMA_ACTUAL, '')) THEN
    BEGIN
      UPDATE RECLAMOS
      SET TIPO_SISTEMA = :P_NUEVO_TIPO_SISTEMA
      WHERE COD_RECLAMO = :P_COD_RECLAMO;

      V_COD_MENSAJE_AUX = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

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
        'Tipo de sistema cambiado a ' || :P_NUEVO_TIPO_SISTEMA,
        0,
        :V_COD_USUARIO_DESTINO,
        :V_COD_MENSAJE_AUX,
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
        :COD_RESULTADO_RECLAMO,
        :V_COD_MENSAJE_AUX,
        :V_FECHA_HORA,
        :V_COD_USUARIO_DESTINO
      );

      COD_MENSAJE_CLIENTE = :V_COD_MENSAJE_AUX;
    END

    IF (:P_NUEVO_COD_RESULTADO_RECLAMO IS NOT NULL AND :P_NUEVO_COD_RESULTADO_RECLAMO <> :COD_RESULTADO_RECLAMO) THEN
    BEGIN
      SELECT DESCRIPCION
      FROM RESULTADOS_RECLAMOS
      WHERE COD_RESULTADO_RECLAMO = :P_NUEVO_COD_RESULTADO_RECLAMO
      INTO :V_DESCRIPCION_RESULTADO;

      IF (V_DESCRIPCION_RESULTADO IS NULL) THEN
      BEGIN
        ERROR_MSG = 'No existe el estado/resultado indicado.';
        SUSPEND;
        EXIT;
      END

      COD_RESULTADO_RECLAMO = :P_NUEVO_COD_RESULTADO_RECLAMO;

      V_COD_MENSAJE_AUX = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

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
        'Estado cambiado a ' || :V_DESCRIPCION_RESULTADO,
        0,
        :V_COD_USUARIO_DESTINO,
        :V_COD_MENSAJE_AUX,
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
        :COD_RESULTADO_RECLAMO,
        :V_COD_MENSAJE_AUX,
        :V_FECHA_HORA,
        :V_COD_USUARIO_DESTINO
      );

      COD_MENSAJE_CLIENTE = :V_COD_MENSAJE_AUX;
    END

    IF (:P_PEDIDO_NORMALIZADO IS NOT NULL) THEN
    BEGIN
      UPDATE RECLAMOS
      SET PEDIDO_NORMALIZADO = :P_PEDIDO_NORMALIZADO
      WHERE COD_RECLAMO = :P_COD_RECLAMO;

      -- ba-cotizacion-interna-chat-markdown: cuando P_COD_USUARIO_DESTINO IS NOT NULL (envio de
      -- cotizacion interna, Decision 1 de design.md), el pedido normalizado NO se inserta como un
      -- hito aparte -- queda unificado en el unico hito que arma el bloque de P_MENSAJE mas abajo.
      IF (:P_COD_USUARIO_DESTINO IS NULL) THEN
      BEGIN
        V_COD_MENSAJE_AUX = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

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
          :P_PEDIDO_NORMALIZADO,
          0,
          :V_COD_USUARIO_DESTINO,
          :V_COD_MENSAJE_AUX,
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
          :COD_RESULTADO_RECLAMO,
          :V_COD_MENSAJE_AUX,
          :V_FECHA_HORA,
          :V_COD_USUARIO_DESTINO
        );

        COD_MENSAJE_CLIENTE = :V_COD_MENSAJE_AUX;
      END
    END

	IF (:P_MENSAJE IS NOT NULL) THEN
	BEGIN
	  IF (:P_COD_MENSAJE_RESPUESTA IS NOT NULL) THEN
	  BEGIN
	    IF (NOT EXISTS(
	      SELECT 1
	      FROM DET_RECLAMOS_CLIENTES D3
	      WHERE D3.COD_RECLAMO = :P_COD_RECLAMO
	        AND D3.COD_MENSAJE_CLIENTE = :P_COD_MENSAJE_RESPUESTA
	    )) THEN
	    BEGIN
	      ERROR_MSG = 'El mensaje al que intenta responder no pertenece a este ticket.';
	      SUSPEND;
	      EXIT;
	    END
	  END

	  COD_MENSAJE_CLIENTE = GEN_ID(GEN_MENSAJES_CLIENTES, 1);

	  IF (:P_COD_USUARIO_DESTINO IS NOT NULL AND COALESCE(:P_ES_COTIZACION_INTERNA, 0) = 1) THEN
	  BEGIN
	    -- ba-fix-detalleticketinterno-guardado-efectos-colaterales: se agrega
	    -- COALESCE(:P_ES_COTIZACION_INTERNA, 0) = 1 a esta condicion para que el hito Markdown de
	    -- cotizacion (y ES_COTIZACION_INTERNA = 1) solo se arme cuando el invocador lo pide
	    -- explicitamente -- antes se disparaba con la sola presencia de P_COD_USUARIO_DESTINO, que
	    -- tambien usa el guardado general de edicion (BTN_GUARDAR_INFO_CLICK) para reasignar el
	    -- usuario asignado del ticket, sin relacion con pedir una cotizacion (ver proposal.md - Why).
	    SELECT ALIAS
	    FROM USUARIOS
	    WHERE COD_USUARIO = :P_COD_USUARIO_DESTINO
	    INTO :V_ALIAS_USUARIO_DESTINO;

	    V_TEXTO_HITO_COTIZACION = '## Descripcion' || ASCII_CHAR(10) || ASCII_CHAR(10)
	      || :P_MENSAJE || ASCII_CHAR(10) || ASCII_CHAR(10)
	      || '---' || ASCII_CHAR(10)
	      || '- **Horas cotizadas:** ' || COALESCE(:P_CANTIDAD_HORAS_COTIZACION, 0) || ' hs' || ASCII_CHAR(10)
	      || '- **Cotizado a valor hora:** ' || IIF(COALESCE(:P_ES_VALOR_HORA, 0) = 1, 'Si', 'No') || ASCII_CHAR(10)
	      || '- **Usuario destino:** ' || COALESCE(:V_ALIAS_USUARIO_DESTINO, 'usuario');

	    INSERT INTO MENSAJES_CLIENTES (
	      COD_CLIENTE,
	      FECHA_HORA,
	      COD_CATEGORIA_MENSAJE,
	      COD_USUARIO,
	      MENSAJE,
	      LEIDO,
	      COD_USUARIO_DESTINO,
	      COD_MENSAJE_CLIENTE,
	      FECHA_HORA_CREO,
	      COD_MENSAJE_RESPUESTA,
	      ES_COTIZACION_INTERNA
	    )
	    VALUES (
	      :V_COD_CLIENTE,
	      :V_FECHA_HORA,
	      :V_COD_CATEGORIA_MENSAJE,
	      :P_COD_USUARIO,
	      :V_TEXTO_HITO_COTIZACION,
	      0,
	      :V_COD_USUARIO_DESTINO,
	      :COD_MENSAJE_CLIENTE,
	      :V_FECHA_HORA,
	      :P_COD_MENSAJE_RESPUESTA,
	      1
	    );
	  END
	  ELSE
	  BEGIN
	    INSERT INTO MENSAJES_CLIENTES (
	      COD_CLIENTE,
	      FECHA_HORA,
	      COD_CATEGORIA_MENSAJE,
	      COD_USUARIO,
	      MENSAJE,
	      LEIDO,
	      COD_USUARIO_DESTINO,
	      COD_MENSAJE_CLIENTE,
	      FECHA_HORA_CREO,
	      COD_MENSAJE_RESPUESTA
	    )
	    VALUES (
	      :V_COD_CLIENTE,
	      :V_FECHA_HORA,
	      :V_COD_CATEGORIA_MENSAJE,
	      :P_COD_USUARIO,
	      :P_MENSAJE,
	      0,
	      :V_COD_USUARIO_DESTINO,
	      :COD_MENSAJE_CLIENTE,
	      :V_FECHA_HORA,
	      :P_COD_MENSAJE_RESPUESTA
	    );
	  END

	  INSERT INTO DET_RECLAMOS_CLIENTES (
	    COD_RECLAMO,
	    COD_RESULTADO_RECLAMO,
	    COD_MENSAJE_CLIENTE,
	    FECHA_ORDEN,
	    COD_USUARIO_DESTINO
	  )
	  VALUES (
	    :P_COD_RECLAMO,
	    :COD_RESULTADO_RECLAMO,
	    :COD_MENSAJE_CLIENTE,
	    :V_FECHA_HORA,
	    :V_COD_USUARIO_DESTINO
	  );
	END

    OK = 1;
    SUSPEND;
END
