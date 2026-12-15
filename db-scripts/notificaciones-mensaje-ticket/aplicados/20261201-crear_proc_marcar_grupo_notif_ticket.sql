-- Change OpenSpec: ba-formulario-notificaciones-portal
-- Stored procedure nuevo para marcar como vistas TODAS las notificaciones de un grupo
-- (mismo COD_RECLAMO + TIPO_NOTIF) en una sola llamada de webservice, usado por la columna de
-- marcado grupal de abm/notificaciones. Ver design.md -- Decisions.
--
-- Formato esperado de P_COD_NOTIF_MENSAJE_TICKET: enteros separados por ';' sin espacios
-- (ej. "101;102;103"), siguiendo la convención de "llamadas en bloque" de jk3-javascript-conventions.
-- Si un token no parsea como entero, o no corresponde a una notificación existente, el SP devuelve
-- RESULTADO = 0 con el detalle en MENSAJE_ERROR en vez de fallar a mitad de camino (no deja
-- notificaciones previas del mismo lote marcadas a medias -- corta en el primer token inválido).

SET TERM ^ ;

/*
Nombre: PROC_MARCAR_GRUPO_NOTIF_TICKET
Descripción: Marca como vistas todas las notificaciones cuyos COD_NOTIF_MENSAJE_TICKET vienen en
  P_COD_NOTIF_MENSAJE_TICKET (lista separada por ';'), en una sola llamada -- usado para marcar un
  grupo completo (mismo ticket + tipo de notificación) desde la columna de marcado grupal de
  abm/notificaciones, sin invocar PROC_MARCAR_VISTA_NOTIF_TICKET en loop.
Última modificación: 2026-12-01 -- alta (change ba-formulario-notificaciones-portal)
*/
CREATE OR ALTER PROCEDURE PROC_MARCAR_GRUPO_NOTIF_TICKET (
    P_COD_NOTIF_MENSAJE_TICKET BLOB SUB_TYPE 1
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_CSV VARCHAR(8191);
DECLARE VARIABLE V_TOKEN VARCHAR(20);
DECLARE VARIABLE V_POS INTEGER;
DECLARE VARIABLE V_COD INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (:P_COD_NOTIF_MENSAJE_TICKET IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe informar al menos un COD_NOTIF_MENSAJE_TICKET.';
    SUSPEND;
    EXIT;
  END

  V_CSV = CAST(:P_COD_NOTIF_MENSAJE_TICKET AS VARCHAR(8191)) || ';';

  WHILE (CHAR_LENGTH(V_CSV) > 0) DO
  BEGIN
    V_POS = POSITION(';', V_CSV);
    IF (V_POS = 0) THEN
      V_TOKEN = V_CSV;
    ELSE
      V_TOKEN = SUBSTRING(V_CSV FROM 1 FOR V_POS - 1);

    V_TOKEN = TRIM(V_TOKEN);

    IF (V_TOKEN <> '') THEN
    BEGIN
      BEGIN
        V_COD = CAST(V_TOKEN AS INTEGER);
      WHEN ANY DO
      BEGIN
        MENSAJE_ERROR = 'El valor "' || V_TOKEN || '" no es un COD_NOTIF_MENSAJE_TICKET válido.';
        RESULTADO = 0;
        SUSPEND;
        EXIT;
      END
      END

      IF (NOT EXISTS (
        SELECT 1 FROM NOTIF_MENSAJE_TICKET N WHERE N.COD_NOTIF_MENSAJE_TICKET = :V_COD
      )) THEN
      BEGIN
        MENSAJE_ERROR = 'No existe la notificación ' || V_TOKEN || '.';
        RESULTADO = 0;
        SUSPEND;
        EXIT;
      END

      UPDATE NOTIF_MENSAJE_TICKET SET VISTA = 1 WHERE COD_NOTIF_MENSAJE_TICKET = :V_COD;
    END

    IF (V_POS = 0) THEN
      V_CSV = '';
    ELSE
      V_CSV = SUBSTRING(V_CSV FROM V_POS + 1);
  END

  RESULTADO = 1;
  SUSPEND;
END
^

SET TERM ; ^
