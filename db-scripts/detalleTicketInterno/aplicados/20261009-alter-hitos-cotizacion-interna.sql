-- Change: ba-cotizacion-interna-chat-markdown
-- Motivo: hoy enviarCotizacionInterna() (abm/detalleTicketInterno) inserta 2 hitos consecutivos vía
-- PROC_INS_MEN_TICKET_PORTAL (uno por P_PEDIDO_NORMALIZADO con la descripción libre, otro por
-- P_MENSAJE con el texto autogenerado de horas/valor hora/usuario destino), que el chat renderiza
-- como 2 globos separados sin ningún indicio visual de que es una cotización. Se unifican en 1 solo
-- hito, con el texto final en Markdown armado server-side, y se agrega una columna que permite a
-- PROC_GET_HITOS_TICKET_PORTAL distinguir ese hito como cotización interna (para pintarlo en morado
-- y listarlo en el nuevo panel "Cotizaciones internas").
--
-- Decisión 1 (design.md): se usa P_COD_USUARIO_DESTINO IS NOT NULL como discriminador de "es
-- cotización interna" dentro de PROC_INS_MEN_TICKET_PORTAL (mismo SP, misma firma salvo los 2
-- parámetros nuevos de abajo) -- un mensaje interno común enviado desde el chat general nunca
-- completa P_COD_USUARIO_DESTINO, así que el camino existente queda intacto.
--
-- Parámetros nuevos (decisión tomada con el desarrollador durante la implementación, ya que
-- design.md no especificaba cómo el SP iba a recibir los datos de horas/valor hora para armar el
-- Markdown server-side -- la alternativa de armar el texto completo en el JS y que el SP solo
-- marque fue descartada para no duplicar la plantilla en 2 capas, ver Decisión 2 de design.md):
--   - P_CANTIDAD_HORAS_COTIZACION NUMERIC(18,2) (opcional, NULL por default)
--   - P_ES_VALOR_HORA SMALLINT (opcional, NULL/0 por default)
-- Ambos solo se usan cuando P_COD_USUARIO_DESTINO IS NOT NULL (rama cotización interna). Al ser
-- parámetros nuevos con default implícito NULL si no se pasan, ningún call-site existente
-- (abm/detalleTicket x2, abm/detalleTicketInterno x2 -- mensajes internos comunes) necesita
-- modificarse: siguen sin mandarlos, igual que ya no mandan P_COD_USUARIO_DESTINO.
--
-- OJO -- hallazgo durante la implementación (no estaba en design.md): al eliminar el insert
-- separado de PEDIDO_NORMALIZADO para cotización interna, el único hito restante queda como la
-- PRIMERA fila de ese ticket con el nuevo COD_USUARIO_DESTINO. La lógica existente de
-- PROC_GET_HITOS_TICKET_PORTAL que detecta "cambio de destino entre filas consecutivas" lo hubiera
-- reclasificado como TIPO_HITO = 'ASIGNACION', pisando el TEXTO_HITO con "Ticket asignado a X" en
-- vez del Markdown armado -- se agrega la condición "COALESCE(ES_COTIZACION_INTERNA,0) = 0" a esa
-- rama para que un hito de cotización interna nunca se reclasifique, preservando su texto.
--
-- Cambio aditivo en PROC_GET_HITOS_TICKET_PORTAL: agrega ES_COTIZACION_INTERNA SMALLINT al
-- RETURNS, sin tocar ningún campo existente. get_dependencies muestra como consumidor adicional a
-- PROC_GET_ACTIVIDAD_RECIENTE (no detectado por JKMT_DONDE_SE_USA en proposal.md, que solo rastrea
-- texto en formularios) -- ese procedure selecciona columnas puntuales (no SELECT *), por lo que
-- agregar una columna de salida nueva no lo afecta. Consumidores de formulario ya evaluados en
-- proposal.md: abm/detalleTicket (vista cliente, riesgo BAJO porque la cotización interna es
-- VISIBLE_CLIENTE = 0), abm/detalleTicketInterno (este mismo formulario) y abm/pruebaAdjuntos
-- (pendiente de confirmar con el desarrollador si necesita el mismo tratamiento -- ver tasks.md
-- punto 4.2).

-- 1.1: columna distintiva de cotización interna, a nivel hito (MENSAJES_CLIENTES, 1 fila = 1 hito).
-- Nullable sin default, igual que otros flags existentes de este mismo procedure (ej. ES_PRIVADO en
-- CAT_MENSAJE) -- se lee con COALESCE(..., 0) donde se consulta, nunca se asume NOT NULL.
ALTER TABLE MENSAJES_CLIENTES ADD ES_COTIZACION_INTERNA SMALLINT;

-- Los cuerpos de ambos procedures de abajo tienen ';' embebidos, así que necesitan terminador
-- custom '^' (mismo patrón que el resto de db-scripts/ -- ver, por ejemplo,
-- db-scripts/detalleTicket/aplicados/20260924-color-perfil-hitos-ticket.sql).
SET TERM ^ ;

-- 1.2: unificar el insert de cotización interna en PROC_INS_MEN_TICKET_PORTAL.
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
    P_ES_VALOR_HORA SMALLINT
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
      ERROR_MSG = 'El mensaje excede la longitud máxima permitida (' || :V_MAX_MENSAJE || ' caracteres). Tiene ' || CHAR_LENGTH(:P_MENSAJE) || '.';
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

      -- ba-cotizacion-interna-chat-markdown: cuando P_COD_USUARIO_DESTINO IS NOT NULL (envío de
      -- cotización interna, Decisión 1 de design.md), el pedido normalizado NO se inserta como un
      -- hito aparte -- queda unificado en el único hito que arma el bloque de P_MENSAJE más abajo.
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

	  IF (:P_COD_USUARIO_DESTINO IS NOT NULL) THEN
	  BEGIN
	    -- ba-cotizacion-interna-chat-markdown (Decisión 2 de design.md): arma acá, server-side, el
	    -- texto Markdown unificado del hito de cotización interna (encabezado + descripción libre +
	    -- datos de la cotización), en vez de recibirlo ya armado desde el JS.
	    SELECT ALIAS
	    FROM USUARIOS
	    WHERE COD_USUARIO = :P_COD_USUARIO_DESTINO
	    INTO :V_ALIAS_USUARIO_DESTINO;

	    V_TEXTO_HITO_COTIZACION = '## Descripción' || ASCII_CHAR(10) || ASCII_CHAR(10)
	      || :P_MENSAJE || ASCII_CHAR(10) || ASCII_CHAR(10)
	      || '---' || ASCII_CHAR(10)
	      || '- **Horas cotizadas:** ' || COALESCE(:P_CANTIDAD_HORAS_COTIZACION, 0) || ' hs' || ASCII_CHAR(10)
	      || '- **Cotizado a valor hora:** ' || IIF(COALESCE(:P_ES_VALOR_HORA, 0) = 1, 'Sí', 'No') || ASCII_CHAR(10)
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
^

-- 1.3: campo de salida nuevo en PROC_GET_HITOS_TICKET_PORTAL (Decisión 3 de design.md). Cambio
-- aditivo: no se renombra ni quita ningún campo existente, ni se toca el WHERE/ORDER BY.
CREATE OR ALTER PROCEDURE PROC_GET_HITOS_TICKET_PORTAL (
    P_COD_RECLAMO INTEGER,
    P_SOLO_VISIBLE_CLIENTE SMALLINT
)
RETURNS (
    COD_RECLAMO INTEGER,
    COD_MENSAJE_CLIENTE INTEGER,
    COD_RESULTADO_RECLAMO INTEGER,
    RESULTADO_RECLAMO VARCHAR(100),
    ESTADO_RECLAMO VARCHAR(50),
    FECHA_HORA TIMESTAMP,
    FECHA_ORDEN TIMESTAMP,
    COD_CLIENTE INTEGER,
    COD_USUARIO INTEGER,
    USUARIO VARCHAR(100),
    COD_USUARIO_DESTINO INTEGER,
    USUARIO_DESTINO VARCHAR(100),
    COD_CATEGORIA_MENSAJE INTEGER,
    CATEGORIA_MENSAJE VARCHAR(100),
    COD_ORIGEN_MENSAJE INTEGER,
    ORIGEN_MENSAJE VARCHAR(100),
    COD_ENTIDAD INTEGER,
    ENTIDAD VARCHAR(100),
    MENSAJE BLOB SUB_TYPE TEXT,
    MENSAJE_EDITADO BLOB SUB_TYPE TEXT,
    LEIDO SMALLINT,
    ADJUNTOS INTEGER,
    TIPO_HITO VARCHAR(30),
    VISIBLE_CLIENTE SMALLINT,
    ES_HITO_SISTEMA SMALLINT,
    TEXTO_HITO BLOB SUB_TYPE TEXT,
    ES_MENSAJE_CLIENTE SMALLINT,
    COD_MENSAJE_RESPUESTA INTEGER,
    USUARIO_RESPUESTA VARCHAR(100),
    TEXTO_RESPUESTA BLOB SUB_TYPE TEXT,
    ELIMINADO SMALLINT,
    COLOR_PERFIL_JK VARCHAR(7),
    ES_COTIZACION_INTERNA SMALLINT
)
AS
DECLARE VARIABLE V_ESTADO_ANTERIOR VARCHAR(50);
DECLARE VARIABLE V_COD_USUARIO_DEST_ANT INTEGER;
DECLARE VARIABLE V_ES_PRIVADO SMALLINT;
DECLARE VARIABLE V_ES_MENSAJE_CLIENTE SMALLINT;
DECLARE VARIABLE V_ES_COTIZACION_INTERNA_RAW SMALLINT;
BEGIN
  V_ESTADO_ANTERIOR = NULL;
  V_COD_USUARIO_DEST_ANT = NULL;

  FOR
    SELECT
      D.COD_RECLAMO,
      M.COD_MENSAJE_CLIENTE,
      D.COD_RESULTADO_RECLAMO,
      RR.DESCRIPCION,
      ER.ESTADO,
      M.FECHA_HORA,
      D.FECHA_ORDEN,
      M.COD_CLIENTE,
      M.COD_USUARIO,
      U.ALIAS,
      D.COD_USUARIO_DESTINO,
      UD.ALIAS,
      M.COD_CATEGORIA_MENSAJE,
      CM.CATEGORIA,
      M.COD_ORIGEN_MENSAJE,
      OM.DESCRIPCION,
      D.COD_ENTIDAD,
      E.NOMBRE,
      M.MENSAJE,
      M.MENSAJE_EDITADO,
      M.LEIDO,
      COALESCE(CM.ES_PRIVADO, 0),
      IIF(EXISTS(
        SELECT 1
        FROM CLIENTES_USUARIOS CU
        WHERE CU.COD_CLIENTE = M.COD_CLIENTE
          AND CU.COD_USUARIO = M.COD_USUARIO
      ), 1, 0),
      (
        SELECT COUNT(*)
        FROM ARCHIVOS_ADJUNTOS_SAC A
        WHERE A.COD_MENSAJE_CLIENTE = M.COD_MENSAJE_CLIENTE
      ),
      M.COD_MENSAJE_RESPUESTA,
      UR.ALIAS,
      IIF(COALESCE(MR.ELIMINADO, 0) = 1,
        'Mensaje eliminado',
        COALESCE(NULLIF(MR.MENSAJE_EDITADO, ''),MR.MENSAJE)
      ),
      COALESCE(M.ELIMINADO, 0),
      U.COLOR_PERFIL_JK,
      M.ES_COTIZACION_INTERNA
    FROM DET_RECLAMOS_CLIENTES D
    JOIN MENSAJES_CLIENTES M
      ON M.COD_MENSAJE_CLIENTE = D.COD_MENSAJE_CLIENTE
    JOIN RESULTADOS_RECLAMOS RR
      ON RR.COD_RESULTADO_RECLAMO = D.COD_RESULTADO_RECLAMO
    LEFT JOIN ESTADOS_RECLAMOS ER
      ON ER.COD_ESTADO_RECLAMO = RR.COD_ESTADO_RECLAMO
    LEFT JOIN USUARIOS U
      ON U.COD_USUARIO = M.COD_USUARIO
    LEFT JOIN USUARIOS UD
      ON UD.COD_USUARIO = D.COD_USUARIO_DESTINO
    LEFT JOIN CAT_MENSAJE CM
      ON CM.COD_CATEGORIA_MENSAJE = M.COD_CATEGORIA_MENSAJE
    LEFT JOIN ORIGENES_MENSAJES OM
      ON OM.COD_ORIGEN_MENSAJE = M.COD_ORIGEN_MENSAJE
    LEFT JOIN ENTIDADES E
      ON E.COD_ENTIDAD = D.COD_ENTIDAD
    LEFT JOIN MENSAJES_CLIENTES MR
      ON MR.COD_MENSAJE_CLIENTE = M.COD_MENSAJE_RESPUESTA
    LEFT JOIN USUARIOS UR
      ON UR.COD_USUARIO = MR.COD_USUARIO
    WHERE D.COD_RECLAMO = :P_COD_RECLAMO
    ORDER BY D.FECHA_ORDEN, M.FECHA_HORA, M.COD_MENSAJE_CLIENTE
    INTO
      :COD_RECLAMO,
      :COD_MENSAJE_CLIENTE,
      :COD_RESULTADO_RECLAMO,
      :RESULTADO_RECLAMO,
      :ESTADO_RECLAMO,
      :FECHA_HORA,
      :FECHA_ORDEN,
      :COD_CLIENTE,
      :COD_USUARIO,
      :USUARIO,
      :COD_USUARIO_DESTINO,
      :USUARIO_DESTINO,
      :COD_CATEGORIA_MENSAJE,
      :CATEGORIA_MENSAJE,
      :COD_ORIGEN_MENSAJE,
      :ORIGEN_MENSAJE,
      :COD_ENTIDAD,
      :ENTIDAD,
      :MENSAJE,
      :MENSAJE_EDITADO,
      :LEIDO,
      :V_ES_PRIVADO,
      :V_ES_MENSAJE_CLIENTE,
      :ADJUNTOS,
      :COD_MENSAJE_RESPUESTA,
      :USUARIO_RESPUESTA,
      :TEXTO_RESPUESTA,
      :ELIMINADO,
      :COLOR_PERFIL_JK,
      :V_ES_COTIZACION_INTERNA_RAW
  DO
  BEGIN
    TIPO_HITO = 'MENSAJE';
    VISIBLE_CLIENTE = IIF(:V_ES_PRIVADO = 1, 0, 1);
    ES_HITO_SISTEMA = 0;
    TEXTO_HITO = COALESCE(NULLIF(:MENSAJE_EDITADO, ''), :MENSAJE);
    ES_MENSAJE_CLIENTE = :V_ES_MENSAJE_CLIENTE;
    ES_COTIZACION_INTERNA = COALESCE(:V_ES_COTIZACION_INTERNA_RAW, 0);

    IF (:V_ESTADO_ANTERIOR IS NOT NULL
        AND COALESCE(:ESTADO_RECLAMO, '') <> COALESCE(:V_ESTADO_ANTERIOR, '')) THEN
    BEGIN
      TIPO_HITO = 'CAMBIO_ESTADO';
      ES_HITO_SISTEMA = 1;
      TEXTO_HITO = 'Estado cambiado de ' || :V_ESTADO_ANTERIOR || ' a ' || COALESCE(:ESTADO_RECLAMO, '');
    END
    ELSE IF (COALESCE(:V_ES_COTIZACION_INTERNA_RAW, 0) = 0
             AND :COD_USUARIO_DESTINO IS NOT NULL
             AND (:V_COD_USUARIO_DEST_ANT IS NULL
                  OR :COD_USUARIO_DESTINO <> :V_COD_USUARIO_DEST_ANT)) THEN
    BEGIN
      TIPO_HITO = 'ASIGNACION';
      ES_HITO_SISTEMA = 1;
      TEXTO_HITO = 'Ticket asignado a ' || COALESCE(:USUARIO_DESTINO, 'usuario');
    END
    ELSE IF (:MENSAJE STARTING WITH 'Prioridad cambiada a') THEN
    BEGIN
      TIPO_HITO = 'CAMBIO_PRIORIDAD';
      ES_HITO_SISTEMA = 1;
      TEXTO_HITO = :MENSAJE;
    END
    ELSE IF (:MENSAJE STARTING WITH 'Tipo de sistema cambiado a') THEN
    BEGIN
      TIPO_HITO = 'CAMBIO_TIPO_SISTEMA';
      ES_HITO_SISTEMA = 1;
      TEXTO_HITO = :MENSAJE;
    END

    IF (COALESCE(:P_SOLO_VISIBLE_CLIENTE, 0) = 0 OR :VISIBLE_CLIENTE = 1) THEN
      SUSPEND;

    V_ESTADO_ANTERIOR = :ESTADO_RECLAMO;
    V_COD_USUARIO_DEST_ANT = :COD_USUARIO_DESTINO;
  END
END
^

SET TERM ; ^
