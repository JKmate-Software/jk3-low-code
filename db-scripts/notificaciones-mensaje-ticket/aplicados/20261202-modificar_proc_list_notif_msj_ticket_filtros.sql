-- Change OpenSpec: ba-notificaciones-titulo-breadcrumb-filtros
-- Agrega 4 parámetros opcionales a PROC_LIST_NOTIF_MSJ_TICKET para que abm/notificaciones pueda
-- filtrar server-side por tipo(s) de notificación, ticket puntual y rango de fechas. Ver design.md
-- -- Decisions.
--
-- Alcance del filtro: los 4 parámetros SOLO aplican dentro de la rama P_INCLUIR_VISTAS = 1 (historial
-- de abm/notificaciones). La rama P_INCLUIR_VISTAS = 0 (campanita de Portal de Tickets) no se toca,
-- preserva su comportamiento byte a byte.
--
-- Retrocompatibilidad: los 4 parámetros nuevos tienen DEFAULT NULL -- un llamador que no los conozca
-- (si invocara el procedure directo, sin pasar por el webservice) seguiría funcionando igual que
-- antes. Dicho esto, la capa de webservice liga todos los placeholders de su SSQL siempre (no hay
-- "parámetro opcional" a ese nivel), así que los 5 consumidores reales (abm/notificaciones,
-- plantilla.js campanita, abm/pruebaAdjuntos, abm/detalleTicket, abm/detalleTicketInterno) deben
-- mandar explícitamente los 4 parámetros con su sentinel de "sin filtro" (ver tasks.md 3.2):
--   P_TIPOS_NOTIF  = ''          (NULL también funciona, pero WebserviceJKMT descarta claves null del
--                                 payload -- no se puede mandar null desde el JS)
--   P_COD_RECLAMO  = 0           (no existe COD_RECLAMO = 0 real)
--   P_FECHA_DESDE  = '1900-01-01' (fuera de cualquier rango real de FECHA_HORA)
--   P_FECHA_HASTA  = '2099-12-31' (idem, límite superior)
--
-- Filtro de tipos (P_TIPOS_NOTIF): CSV de COD_TIPO_NOTIF separados por ';' (mismo formato que
-- PROC_MARCAR_GRUPO_NOTIF_TICKET). En vez de parsear token a token con un loop (no hay mutación que
-- proteger, es un filtro de lectura), se resuelve con CONTAINING sobre el CSV delimitado por ';' en
-- ambos extremos -- un token que no sea un COD_TIPO_NOTIF válido simplemente no va a matchear contra
-- ningún N.TIPO_NOTIF real, quedando ignorado sin romper el resto del filtro (mismo criterio de
-- tolerancia que pedía tasks.md 2.1).
--
-- Verificación de consumidores antes de este script (JKMT_DONDE_SE_USA + plantilla.js, ver
-- proposal.md -- Impact): los 5 consumidores reales se actualizan en la misma tanda de cambios
-- (tasks.md sección 3) para mandar los 4 parámetros nuevos -- no queda ventana donde el procedure ya
-- los pida pero algún consumidor siga mandando solo 3.

SET TERM ^ ;

/*
Nombre: PROC_LIST_NOTIF_MSJ_TICKET
Descripción: Lista notificaciones del destinatario actual, con el ticket, el tipo
  (TIPO_NOTIF/DESCRIPCION_TIPO_NOTIF) y el remitente/estado nuevo según corresponda.
  P_INCLUIR_VISTAS = 0 (default): comportamiento idéntico al de antes de este script -- solo
  notificaciones no vistas (VISTA = 0), sin tope de filas, sin filtros nuevos (usado por la
  campanita de Portal de Tickets).
  P_INCLUIR_VISTAS = 1: trae vistas y no vistas, tope de 100 filas (las más recientes por
  FECHA_HORA), acotable con los 4 parámetros nuevos (usado por abm/notificaciones):
    P_TIPOS_NOTIF: CSV de COD_TIPO_NOTIF separados por ';' (NULL/vacío = todos los tipos).
    P_COD_RECLAMO: filtro exacto por ticket (NULL/0 = sin filtro).
    P_FECHA_DESDE/P_FECHA_HASTA: rango sobre FECHA_HORA, inclusive de todo el día de P_FECHA_HASTA
      (NULL en cualquiera de los dos = sin ese límite).
Última modificación: 2026-12-02 -- agregar P_TIPOS_NOTIF/P_COD_RECLAMO/P_FECHA_DESDE/P_FECHA_HASTA
  (change ba-notificaciones-titulo-breadcrumb-filtros)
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
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA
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
        :FECHA_HORA, :VISTA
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
        N.TIPO_NOTIF, T.DESCRIPCION, N.ESTADO_NUEVO, N.FECHA_HORA, N.VISTA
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
        :FECHA_HORA, :VISTA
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
