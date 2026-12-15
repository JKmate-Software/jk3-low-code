-- Change OpenSpec: ba-separar-notificaciones-vistas-no-vistas
-- Agrega la columna de salida CANT_GRUPO a PROC_LIST_NOTIF_MSJ_TICKET: la cantidad de
-- notificaciones que comparten ticket + tipo + estado de lectura (COD_RECLAMO, TIPO_NOTIF, VISTA),
-- calculada server-side con una función de ventana (COUNT(*) OVER (PARTITION BY ...)) en vez de que
-- el JS de abm/notificaciones la recalcule con .filter()/.length sobre las filas ya traídas.
--
-- Motivo (feedback del desarrollador, sesión de apply 2026-12-03): el fix original solo corregía el
-- conteo dentro de un único grupo mezclado (vistas + no vistas juntas). Eso no alcanza -- el
-- agrupamiento de tipo 1 ("mensaje nuevo") en el cliente debe separar vistas de no vistas en DOS
-- filas distintas ("Tenés N mensajes nuevos en el ticket" / "Tenés M mensajes vistos en el ticket"),
-- y el conteo de cada una no debe calcularse en JS. Ver proposal.md (Why/What Changes/Impact) y
-- specs/notificaciones/grilla-notificaciones-agrupadas/spec.md de este change.
--
-- Alcance: CANT_GRUPO se calcula para TODAS las filas (cualquier TIPO_NOTIF), no solo tipo 1 -- es
-- más simple no condicionar la función de ventana por tipo, y el valor no se usa en el cliente para
-- el resto de los tipos (que siguen agrupando solo por ticket+tipo, sin separar por VISTA). No
-- rompe nada: es una columna nueva, ningún consumidor existente la esperaba.
--
-- Retrocompatibilidad: columna de salida nueva al final del RETURNS -- un llamador que no la lea
-- (cualquier consumidor existente que no sea abm/notificaciones) sigue funcionando igual, ninguna
-- columna ni parámetro existente cambia de posición/tipo.
--
-- Se aplica en AMBAS ramas del IF (:P_INCLUIR_VISTAS = 1) para que el valor esté disponible sin
-- importar el modo de consulta (aunque la rama P_INCLUIR_VISTAS = 0, usada por la campanita, no
-- necesita distinguir por VISTA ya que ahí todas las filas devueltas tienen VISTA = 0 -- el PARTITION
-- BY sigue siendo correcto igual, da el conteo de ese grupo completo).

SET TERM ^ ;

/*
Nombre: PROC_LIST_NOTIF_MSJ_TICKET
Descripción: Lista notificaciones del destinatario actual, con el ticket, el tipo
  (TIPO_NOTIF/DESCRIPCION_TIPO_NOTIF) y el remitente/estado nuevo según corresponda.
  P_INCLUIR_VISTAS = 0 (default): comportamiento idéntico al de antes de este script -- solo
  notificaciones no vistas (VISTA = 0), sin tope de filas, sin filtros nuevos (usado por la
  campanita de Portal de Tickets).
  P_INCLUIR_VISTAS = 1: trae vistas y no vistas, tope de 100 filas (las más recientes por
  FECHA_HORA), acotable con P_TIPOS_NOTIF/P_COD_RECLAMO/P_FECHA_DESDE/P_FECHA_HASTA (usado por
  abm/notificaciones).
  CANT_GRUPO: cantidad de notificaciones que comparten COD_RECLAMO + TIPO_NOTIF + VISTA con la fila
  devuelta (función de ventana, no requiere un segundo round-trip ni agregación aparte) -- permite al
  cliente armar el contador de una fila agrupada sin recorrer/filtrar el array completo.
Última modificación: 2026-12-03 -- agregar columna CANT_GRUPO (change
  ba-separar-notificaciones-vistas-no-vistas)
*/
CREATE OR ALTER PROCEDURE PROC_LIST_NOTIF_MSJ_TICKET (
    P_COD_USUARIO INTEGER,
    P_COD_CLIENTE INTEGER,
    P_INCLUIR_VISTAS SMALLINT DEFAULT 0,
    P_TIPOS_NOTIF BLOB SUB_TYPE TEXT DEFAULT NULL,
    P_COD_RECLAMO INTEGER DEFAULT NULL,
    P_FECHA_DESDE DATE DEFAULT NULL,
    P_FECHA_HASTA DATE DEFAULT NULL
)
RETURNS (
    COD_NOTIF_MENSAJE_TICKET INTEGER,
    COD_RECLAMO INTEGER,
    TITULO_TICKET VARCHAR(200),
    COD_MENSAJE_CLIENTE INTEGER,
    NOMBRE_REMITENTE VARCHAR(100),
    COLOR_REMITENTE VARCHAR(7),
    TIPO_NOTIF SMALLINT,
    DESCRIPCION_TIPO_NOTIF VARCHAR(50),
    ESTADO_NUEVO VARCHAR(50),
    FECHA_HORA TIMESTAMP,
    VISTA SMALLINT,
    CANT_GRUPO INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_TIPOS_NOTIF VARCHAR(8191);
BEGIN
  IF (:P_COD_USUARIO IS NULL AND :P_COD_CLIENTE IS NULL) THEN
  BEGIN
    COD_NOTIF_MENSAJE_TICKET = NULL;
    COD_RECLAMO = NULL;
    TITULO_TICKET = NULL;
    COD_MENSAJE_CLIENTE = NULL;
    NOMBRE_REMITENTE = NULL;
    COLOR_REMITENTE = NULL;
    TIPO_NOTIF = NULL;
    DESCRIPCION_TIPO_NOTIF = NULL;
    ESTADO_NUEVO = NULL;
    FECHA_HORA = NULL;
    VISTA = NULL;
    CANT_GRUPO = NULL;
    RESULTADO = 0;
    MENSAJE_ERROR = 'Debe informar el usuario y/o el cliente.';
    SUSPEND;
    EXIT;
  END

  IF (:P_TIPOS_NOTIF IS NULL) THEN
    V_TIPOS_NOTIF = NULL;
  ELSE
    V_TIPOS_NOTIF = CAST(:P_TIPOS_NOTIF AS VARCHAR(8191));

  IF (:P_INCLUIR_VISTAS = 1) THEN
  BEGIN
    FOR
      SELECT FIRST 100
        N.COD_NOTIF_MENSAJE_TICKET, N.COD_RECLAMO, R.TITULO, N.COD_MENSAJE_CLIENTE,
        CASE WHEN U.DE_CREAR = 1 THEN U.NOMBRE ELSE COALESCE(CLI.NOMBRE, U.NOMBRE) END,
        CASE WHEN U.DE_CREAR = 1 THEN U.COLOR_PERFIL_JK ELSE NULL END,
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA,
        COUNT(*) OVER (PARTITION BY N.COD_RECLAMO, N.TIPO_NOTIF, N.VISTA)
      FROM NOTIF_MENSAJE_TICKET N
      JOIN RECLAMOS R ON R.COD_RECLAMO = N.COD_RECLAMO
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      LEFT JOIN CLIENTES CLI ON CLI.COD_CLIENTE = M.COD_CLIENTE
      JOIN TIPO_NOTIF_TICKET T ON T.COD_TIPO_NOTIF = N.TIPO_NOTIF
      WHERE ((:P_COD_USUARIO IS NOT NULL AND N.COD_USUARIO_DESTINO = :P_COD_USUARIO)
          OR (:P_COD_CLIENTE IS NOT NULL AND N.COD_CLIENTE_DESTINO = :P_COD_CLIENTE))
        AND (:V_TIPOS_NOTIF IS NULL OR :V_TIPOS_NOTIF = ''
          OR (';' || :V_TIPOS_NOTIF || ';') CONTAINING (';' || CAST(N.TIPO_NOTIF AS VARCHAR(10)) || ';'))
        AND (:P_COD_RECLAMO IS NULL OR :P_COD_RECLAMO = 0 OR N.COD_RECLAMO = :P_COD_RECLAMO)
        AND (:P_FECHA_DESDE IS NULL OR N.FECHA_HORA >= :P_FECHA_DESDE)
        AND (:P_FECHA_HASTA IS NULL OR N.FECHA_HORA < DATEADD(1 DAY TO :P_FECHA_HASTA))
      ORDER BY N.FECHA_HORA DESC
      INTO :COD_NOTIF_MENSAJE_TICKET, :COD_RECLAMO, :TITULO_TICKET, :COD_MENSAJE_CLIENTE,
        :NOMBRE_REMITENTE, :COLOR_REMITENTE, :TIPO_NOTIF, :DESCRIPCION_TIPO_NOTIF, :ESTADO_NUEVO,
        :FECHA_HORA, :VISTA, :CANT_GRUPO
    DO
    BEGIN
      RESULTADO = 1;
      MENSAJE_ERROR = NULL;
      SUSPEND;
    END
  END
  ELSE
  BEGIN
    FOR
      SELECT N.COD_NOTIF_MENSAJE_TICKET, N.COD_RECLAMO, R.TITULO, N.COD_MENSAJE_CLIENTE,
        CASE WHEN U.DE_CREAR = 1 THEN U.NOMBRE ELSE COALESCE(CLI.NOMBRE, U.NOMBRE) END,
        CASE WHEN U.DE_CREAR = 1 THEN U.COLOR_PERFIL_JK ELSE NULL END,
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA,
        COUNT(*) OVER (PARTITION BY N.COD_RECLAMO, N.TIPO_NOTIF, N.VISTA)
      FROM NOTIF_MENSAJE_TICKET N
      JOIN RECLAMOS R ON R.COD_RECLAMO = N.COD_RECLAMO
      LEFT JOIN MENSAJES_CLIENTES M ON M.COD_MENSAJE_CLIENTE = N.COD_MENSAJE_CLIENTE
      LEFT JOIN USUARIOS U ON U.COD_USUARIO = M.COD_USUARIO
      LEFT JOIN CLIENTES CLI ON CLI.COD_CLIENTE = M.COD_CLIENTE
      JOIN TIPO_NOTIF_TICKET T ON T.COD_TIPO_NOTIF = N.TIPO_NOTIF
      WHERE N.VISTA = 0
        AND ((:P_COD_USUARIO IS NOT NULL AND N.COD_USUARIO_DESTINO = :P_COD_USUARIO)
          OR (:P_COD_CLIENTE IS NOT NULL AND N.COD_CLIENTE_DESTINO = :P_COD_CLIENTE))
      ORDER BY N.FECHA_HORA DESC
      INTO :COD_NOTIF_MENSAJE_TICKET, :COD_RECLAMO, :TITULO_TICKET, :COD_MENSAJE_CLIENTE,
        :NOMBRE_REMITENTE, :COLOR_REMITENTE, :TIPO_NOTIF, :DESCRIPCION_TIPO_NOTIF, :ESTADO_NUEVO,
        :FECHA_HORA, :VISTA, :CANT_GRUPO
    DO
    BEGIN
      RESULTADO = 1;
      MENSAJE_ERROR = NULL;
      SUSPEND;
    END
  END
END
^

SET TERM ; ^
