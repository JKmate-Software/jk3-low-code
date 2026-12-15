-- Change: (sin change - pedido directo plantilla BIENVENIDACONTRATO) | Task: - | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-02
-- Webservice creado: PROC_GET_DATOS_NOTIF_BIENV_CTR (COD_METODO_WEBSERVICE 111741972, @P_COD_CONTRATO), linkeado a abm/auditoria_pre_contratos (100841323).
-- SP de dataset de la plantilla de notificacion email BIENVENIDACONTRATO (carta de bienvenida al
-- cliente de un contrato de PRE_CONTRATOS). Lo consume el servicio de notificaciones via
-- PLANTILLAS_NOTIFICACIONES.COD_METODO_WEBSERVICE, no un formulario. Objeto nuevo.
-- Despues de aplicarlo: crear el webservice PROC_GET_DATOS_NOTIF_BIENV_CTR desde este procedure
-- (tool MCP crear_webservice_desde_procedure), antes de correr 02-plantilla-notif-bienvenida-contrato.sql.
-- Inverso: DROP PROCEDURE PROC_GET_DATOS_NOTIF_BIENV_CTR;
--          (antes, borrar el webservice PROC_GET_DATOS_NOTIF_BIENV_CTR y la plantilla que lo usa)

SET TERM ^ ;

/*
  Nombre:               PROC_GET_DATOS_NOTIF_BIENV_CTR
  Descripcion:          Devuelve los datos de reemplazo de marcadores de la plantilla
                        BIENVENIDACONTRATO para un contrato de PRE_CONTRATOS: cliente (nombre para
                        el saludo y el asunto), email destinatario y numero de contrato. Sin filas si
                        el contrato no existe.
  Ultima modificacion:  2026-11-02 - creacion
*/
CREATE OR ALTER PROCEDURE PROC_GET_DATOS_NOTIF_BIENV_CTR (
    P_COD_CONTRATO  INTEGER
)
RETURNS (
    COD_CONTRATO  INTEGER,
    COD_CLIENTE   INTEGER,
    CLIENTE       VARCHAR(150),
    EMAIL         VARCHAR(100)
)
AS
BEGIN
  SELECT FIRST 1
         P.COD_CONTRATO,
         P.COD_CLIENTE,
         COALESCE(NULLIF(TRIM(COALESCE(C.NOMBRE_SOLO, '') || ' ' || COALESCE(C.APELLIDO_SOLO, '')), ''),
                  TRIM(C.NOMBRE)),
         TRIM(C.EMAIL)
  FROM PRE_CONTRATOS P
  INNER JOIN CLIENTES C ON C.COD_CLIENTE = P.COD_CLIENTE
  WHERE P.COD_CONTRATO = :P_COD_CONTRATO
  INTO :COD_CONTRATO, :COD_CLIENTE, :CLIENTE, :EMAIL;

  IF (:COD_CONTRATO IS NULL) THEN
    EXIT;

  SUSPEND;
END^

SET TERM ; ^
