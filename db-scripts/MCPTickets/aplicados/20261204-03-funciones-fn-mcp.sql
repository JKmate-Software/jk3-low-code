-- Change: apc-mcp-tickets-acceso-por-perfil | Task: 2.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-04
-- Change: apc-mcp-tickets-acceso-por-perfil | Base: DESARROLLO | Origen: workspace/provisorio-acceso-clientes-mcp.sql (aplicado en crear-prod el 2026-11-21)
-- Seccion 2. Objetos nuevos. Inverso: DROP FUNCTION de cada FN_MCP_* (en orden inverso, despues de quitar sus usos)

/* ============================================================================
   2. Funciones de acceso
   Todas devuelven "permitido" para el perfil 0 (o sin sesion MCP), asi que se
   pueden llamar desde JK3/portal sin efecto.
   ========================================================================== */

SET TERM ^ ;

CREATE OR ALTER FUNCTION FN_MCP_PERFIL
RETURNS SMALLINT
AS
/*
  Nombre: FN_MCP_PERFIL
  Descripcion: Perfil del usuario de la sesion MCP (USER_SESSION.COD_USUARIO):
               0 = interno (PROPIO = 1) o sin sesion MCP,
               1 = desarrollador de cliente (PROPIO = 0, DE_CREAR = 1),
               2 = usuario de cliente (PROPIO = 0, DE_CREAR = 0).
               Usuario inexistente en USUARIOS = 2 (sin acceso).
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_COD_USUARIO INTEGER;
DECLARE VARIABLE V_PERFIL SMALLINT;
BEGIN
  V_COD_USUARIO = CAST(RDB$GET_CONTEXT('USER_SESSION', 'COD_USUARIO') AS INTEGER);
  IF (V_COD_USUARIO IS NULL) THEN
    RETURN 0;

  V_PERFIL = NULL;
  SELECT CASE
           WHEN COALESCE(U.PROPIO, 0) = 1 THEN 0
           WHEN COALESCE(U.DE_CREAR, 0) = 1 THEN 1
           ELSE 2
         END
  FROM USUARIOS U
  WHERE U.COD_USUARIO = :V_COD_USUARIO
  INTO :V_PERFIL;

  RETURN COALESCE(V_PERFIL, 2);
END^

CREATE OR ALTER FUNCTION FN_MCP_DESARROLLADOR_SESION
RETURNS INTEGER
AS
/*
  Nombre: FN_MCP_DESARROLLADOR_SESION
  Descripcion: COD_DESARROLLADOR del usuario de la sesion MCP. Manda el de la sesion
               (USER_SESSION.COD_DESARROLLADOR); si no viene, el de USUARIOS.
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_COD_DESARROLLADOR INTEGER;
BEGIN
  V_COD_DESARROLLADOR = CAST(RDB$GET_CONTEXT('USER_SESSION', 'COD_DESARROLLADOR') AS INTEGER);
  IF (V_COD_DESARROLLADOR IS NULL) THEN
    SELECT U.COD_DESARROLLADOR
    FROM USUARIOS U
    WHERE U.COD_USUARIO = CAST(RDB$GET_CONTEXT('USER_SESSION', 'COD_USUARIO') AS INTEGER)
    INTO :V_COD_DESARROLLADOR;

  RETURN V_COD_DESARROLLADOR;
END^

CREATE OR ALTER FUNCTION FN_MCP_ACCESO_CLIENTE (
  P_COD_CLIENTE INTEGER
)
RETURNS SMALLINT
AS
/*
  Nombre: FN_MCP_ACCESO_CLIENTE
  Descripcion: 1 si el usuario de la sesion puede ver el cliente P_COD_CLIENTE.
               Perfil 0: siempre 1. Perfil 1: clientes en MCP_USUARIOS_CLIENTES.
               Perfil 2: clientes en CLIENTES_USUARIOS. Cliente NULL = 0.
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_PERFIL SMALLINT;
DECLARE VARIABLE V_COD_USUARIO INTEGER;
BEGIN
  V_PERFIL = FN_MCP_PERFIL();
  IF (V_PERFIL = 0) THEN
    RETURN 1;

  IF (P_COD_CLIENTE IS NULL) THEN
    RETURN 0;

  V_COD_USUARIO = CAST(RDB$GET_CONTEXT('USER_SESSION', 'COD_USUARIO') AS INTEGER);

  IF (V_PERFIL = 1) THEN
  BEGIN
    IF (EXISTS (SELECT 1
                FROM MCP_USUARIOS_CLIENTES X
                WHERE X.COD_USUARIO = :V_COD_USUARIO
                  AND X.COD_CLIENTE = :P_COD_CLIENTE)) THEN
      RETURN 1;
  END
  ELSE
  BEGIN
    IF (EXISTS (SELECT 1
                FROM CLIENTES_USUARIOS CU
                WHERE CU.COD_USUARIO = :V_COD_USUARIO
                  AND CU.COD_CLIENTE = :P_COD_CLIENTE)) THEN
      RETURN 1;
  END

  RETURN 0;
END^

CREATE OR ALTER FUNCTION FN_MCP_ACCESO_TICKET (
  P_COD_RECLAMO INTEGER
)
RETURNS SMALLINT
AS
/*
  Nombre: FN_MCP_ACCESO_TICKET
  Descripcion: 1 si el usuario de la sesion puede ver el ticket P_COD_RECLAMO
               (segun el cliente del ticket). Ticket inexistente = 0 para un externo.
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
BEGIN
  IF (FN_MCP_PERFIL() = 0) THEN
    RETURN 1;

  V_COD_CLIENTE = NULL;
  SELECT R.COD_CLIENTE
  FROM RECLAMOS R
  WHERE R.COD_RECLAMO = :P_COD_RECLAMO
  INTO :V_COD_CLIENTE;

  RETURN FN_MCP_ACCESO_CLIENTE(:V_COD_CLIENTE);
END^

CREATE OR ALTER FUNCTION FN_MCP_ACCESO_NRO_TICKET (
  P_NRO_TICKET VARCHAR(20)
)
RETURNS SMALLINT
AS
/*
  Nombre: FN_MCP_ACCESO_NRO_TICKET
  Descripcion: Igual que FN_MCP_ACCESO_TICKET pero recibe ASIGNACION_JK3.NRO_TICKET (VARCHAR).
               Vacio = 1 (tarea sin ticket). No numerico = 0 para un externo.
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_NRO VARCHAR(20);
BEGIN
  IF (FN_MCP_PERFIL() = 0) THEN
    RETURN 1;

  V_NRO = TRIM(COALESCE(P_NRO_TICKET, ''));
  IF (V_NRO = '') THEN
    RETURN 1;

  IF (V_NRO NOT SIMILAR TO '[0-9]+' OR CHAR_LENGTH(V_NRO) > 9) THEN
    RETURN 0;

  RETURN FN_MCP_ACCESO_TICKET(CAST(V_NRO AS INTEGER));
END^

CREATE OR ALTER FUNCTION FN_MCP_ACCESO_DESARROLLADOR (
  P_COD_DESARROLLADOR INTEGER
)
RETURNS SMALLINT
AS
/*
  Nombre: FN_MCP_ACCESO_DESARROLLADOR
  Descripcion: 1 si el usuario de la sesion puede ver las tareas del desarrollador
               P_COD_DESARROLLADOR. Perfil 0: siempre. Perfil 1: el propio o un companero
               (otro usuario que comparte al menos un cliente en MCP_USUARIOS_CLIENTES).
               Perfil 2: nunca (sin tareas).
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_PERFIL SMALLINT;
BEGIN
  V_PERFIL = FN_MCP_PERFIL();
  IF (V_PERFIL = 0) THEN
    RETURN 1;

  IF (V_PERFIL <> 1 OR P_COD_DESARROLLADOR IS NULL) THEN
    RETURN 0;

  IF (P_COD_DESARROLLADOR = FN_MCP_DESARROLLADOR_SESION()) THEN
    RETURN 1;

  IF (EXISTS (SELECT 1
              FROM MCP_USUARIOS_CLIENTES MIO
              JOIN MCP_USUARIOS_CLIENTES OTRO ON OTRO.COD_CLIENTE = MIO.COD_CLIENTE
              JOIN USUARIOS U ON U.COD_USUARIO = OTRO.COD_USUARIO
              WHERE MIO.COD_USUARIO = CAST(RDB$GET_CONTEXT('USER_SESSION', 'COD_USUARIO') AS INTEGER)
                AND U.COD_DESARROLLADOR = :P_COD_DESARROLLADOR)) THEN
    RETURN 1;

  RETURN 0;
END^

CREATE OR ALTER FUNCTION FN_MCP_ACCESO_TAREA (
  P_COD_ASIGNACION_JK3 INTEGER,
  P_SOLO_PROPIA SMALLINT
)
RETURNS SMALLINT
AS
/*
  Nombre: FN_MCP_ACCESO_TAREA
  Descripcion: 1 si el usuario de la sesion puede acceder a la tarea P_COD_ASIGNACION_JK3.
               P_SOLO_PROPIA = 1: solo si la tarea esta asignada a el (editar, mover).
               P_SOLO_PROPIA = 0: propia o de un companero (leer, comentar).
               Perfil 2: nunca.
  Ultima modificacion: 2026-11-21
*/
DECLARE VARIABLE V_PERFIL SMALLINT;
DECLARE VARIABLE V_COD_DESARROLLADOR_TAREA INTEGER;
BEGIN
  V_PERFIL = FN_MCP_PERFIL();
  IF (V_PERFIL = 0) THEN
    RETURN 1;

  IF (V_PERFIL <> 1) THEN
    RETURN 0;

  V_COD_DESARROLLADOR_TAREA = NULL;
  SELECT A.COD_DESARROLLADOR
  FROM ASIGNACION_JK3 A
  WHERE A.COD_ASIGNACION_JK3 = :P_COD_ASIGNACION_JK3
  INTO :V_COD_DESARROLLADOR_TAREA;

  IF (V_COD_DESARROLLADOR_TAREA IS NULL) THEN
    RETURN 0;

  IF (COALESCE(P_SOLO_PROPIA, 1) = 1) THEN
    RETURN IIF(V_COD_DESARROLLADOR_TAREA = FN_MCP_DESARROLLADOR_SESION(), 1, 0);

  RETURN FN_MCP_ACCESO_DESARROLLADOR(:V_COD_DESARROLLADOR_TAREA);
END^

SET TERM ; ^

COMMIT;
