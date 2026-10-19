-- Change: amo-consultageneralcliente-trazabilidad-cesiones | Task: 1.1 | Server: manual | Aplicado: 2026-10-19
/*
  Change: amo-consultageneralcliente-trazabilidad-cesiones | Task: 1.1
  Objetos NUEVOS (no existen en la base, verificado 2026-10-19; no requieren rollback):
    1. PRV_GET_CESIONES_X_CONTRATO  (privado, se crea primero: lo usa el publico)
    2. PROC_GET_CESIONES_X_CLIENTE  (publico, expuesto por el webservice del mismo nombre)
  Inverso (en este orden):
    DROP PROCEDURE PROC_GET_CESIONES_X_CLIENTE;
    DROP PROCEDURE PRV_GET_CESIONES_X_CONTRATO;

  Criterio de cesion (definido por el equipo de desarrollo): un tramite es una cesion si sus filas de
  HIST_CONTRATOS_CLIENTES tienen un COD_MOTIVO_CAMBIO_TITULAR con
  MOTIVOS_CAMBIOS_TITULARES.ES_TRANFERENCIA_CONTRATO = 1 (hoy: CESION VOLUNTARIA y JUICIO INTESTAMENTARIO).
  CAMBIOS_TITULARES.ES_CAMBIO_TITULAR no se usa.

  Regla del receptor (deducida de los tramites 190, 191, 293 y 294 de Tepic, pendiente de confirmacion del
  equipo): entre las filas Insercion/Modificacion del tramite y contrato, sin contar al cedente, la de
  menor ORDEN. RECEPTOR_INFERIDO = 1 cuando no es una Insercion en ORDEN 1.

  Archivo solo ASCII a proposito: la base es ISO8859_1 y TIPO_CAMBIO guarda 'Insercion' / 'Eliminacion' /
  'Modificacion' con acento. Se compara con STARTING WITH 'Inserci' / 'Eliminaci' / 'Modificaci'; en Tepic
  solo existen esos tres valores (261 / 787 / 40 filas).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_CESIONES_X_CONTRATO (
    COD_CONTRATO INTEGER
)
RETURNS (
    COD_CAMBIO_TITULAR INTEGER,
    NRO_TRAMITE INTEGER,
    FECHA_CESION DATE,
    MOTIVO VARCHAR(50),
    COD_CLIENTE_CEDENTE INTEGER,
    CEDENTE VARCHAR(115),
    COD_CLIENTE_RECEPTOR INTEGER,
    RECEPTOR VARCHAR(115),
    RECEPTOR_INFERIDO SMALLINT
)
AS
DECLARE VARIABLE V_FECHA_HORA TIMESTAMP;
DECLARE VARIABLE V_HIST_CEDENTE INTEGER;
DECLARE VARIABLE V_ORDEN_RECEPTOR SMALLINT;
DECLARE VARIABLE V_TIPO_RECEPTOR VARCHAR(15);
BEGIN
  /*
    Nombre: PRV_GET_CESIONES_X_CONTRATO
    Descripcion: Cadena de cesiones de derechos de un contrato, una fila por tramite, en orden
      cronologico. Cedente: fila ORDEN 1 con Eliminacion o Modificacion. Receptor: fila Insercion o
      Modificacion de menor ORDEN, sin contar al cedente.
    Precondiciones: COD_CONTRATO no nulo (lo garantiza PROC_GET_CESIONES_X_CLIENTE).
    Postcondiciones: solo lectura; no modifica datos. Si un tramite no tiene receptor identificable,
      COD_CLIENTE_RECEPTOR y RECEPTOR quedan en NULL.
    Ultima modificacion: 2026-10-19 - consultageneralcliente, tarea #6354 (ticket #71796)
  */

  FOR
    SELECT CT.COD_CAMBIO_TITULAR, CT.CODIGO, MIN(H.FECHA_MODIFICACION), MAX(M.MOTIVO)
    FROM CAMBIOS_TITULARES CT
    INNER JOIN HIST_CONTRATOS_CLIENTES H ON H.COD_CAMBIO_TITULAR = CT.COD_CAMBIO_TITULAR
    INNER JOIN MOTIVOS_CAMBIOS_TITULARES M ON M.COD_MOTIVO_CAMBIO_TITULAR = H.COD_MOTIVO_CAMBIO_TITULAR
    WHERE H.COD_CONTRATO = :COD_CONTRATO
      AND M.ES_TRANFERENCIA_CONTRATO = 1
    GROUP BY CT.COD_CAMBIO_TITULAR, CT.CODIGO
    ORDER BY 3, 1
    INTO :COD_CAMBIO_TITULAR, :NRO_TRAMITE, :V_FECHA_HORA, :MOTIVO
  DO
  BEGIN
    FECHA_CESION = CAST(:V_FECHA_HORA AS DATE);
    V_HIST_CEDENTE = NULL;
    V_ORDEN_RECEPTOR = NULL;
    V_TIPO_RECEPTOR = NULL;
    COD_CLIENTE_CEDENTE = NULL;
    COD_CLIENTE_RECEPTOR = NULL;
    CEDENTE = NULL;
    RECEPTOR = NULL;
    RECEPTOR_INFERIDO = 0;

    /* Cedente: titular anterior (Eliminacion o Modificacion en ORDEN 1, guarda el valor previo) */
    SELECT FIRST 1 H.COD_HISTORIAL, H.COD_CLIENTE
    FROM HIST_CONTRATOS_CLIENTES H
    WHERE H.COD_CAMBIO_TITULAR = :COD_CAMBIO_TITULAR
      AND H.COD_CONTRATO = :COD_CONTRATO
      AND H.ORDEN = 1
      AND (H.TIPO_CAMBIO STARTING WITH 'Eliminaci' OR H.TIPO_CAMBIO STARTING WITH 'Modificaci')
    ORDER BY H.COD_HISTORIAL
    INTO :V_HIST_CEDENTE, :COD_CLIENTE_CEDENTE;

    /* Receptor: Insercion o Modificacion de menor ORDEN, sin contar al cedente.
       Tramite 190: Insercion en ORDEN 2; tramite 191: Modificacion en ORDEN 2 (cotitular que pasa a
       titular); tramites 293/294: Insercion en ORDEN 1. Las Eliminaciones fuera de ORDEN 1 se ignoran. */
    SELECT FIRST 1 H.COD_CLIENTE, H.ORDEN, H.TIPO_CAMBIO
    FROM HIST_CONTRATOS_CLIENTES H
    WHERE H.COD_CAMBIO_TITULAR = :COD_CAMBIO_TITULAR
      AND H.COD_CONTRATO = :COD_CONTRATO
      AND (H.TIPO_CAMBIO STARTING WITH 'Inserci' OR H.TIPO_CAMBIO STARTING WITH 'Modificaci')
      AND H.COD_HISTORIAL IS DISTINCT FROM :V_HIST_CEDENTE
      AND H.COD_CLIENTE IS DISTINCT FROM :COD_CLIENTE_CEDENTE
    ORDER BY H.ORDEN, H.COD_HISTORIAL
    INTO :COD_CLIENTE_RECEPTOR, :V_ORDEN_RECEPTOR, :V_TIPO_RECEPTOR;

    IF (COD_CLIENTE_RECEPTOR IS NOT NULL
        AND NOT (V_ORDEN_RECEPTOR = 1 AND V_TIPO_RECEPTOR STARTING WITH 'Inserci')) THEN
      RECEPTOR_INFERIDO = 1;

    SELECT CL.COD_CLIENTE || ' - ' || COALESCE(CL.NOMBRE, '')
    FROM CLIENTES CL
    WHERE CL.COD_CLIENTE = :COD_CLIENTE_CEDENTE
    INTO :CEDENTE;

    SELECT CL.COD_CLIENTE || ' - ' || COALESCE(CL.NOMBRE, '')
    FROM CLIENTES CL
    WHERE CL.COD_CLIENTE = :COD_CLIENTE_RECEPTOR
    INTO :RECEPTOR;

    SUSPEND;
  END
END^

CREATE OR ALTER PROCEDURE PROC_GET_CESIONES_X_CLIENTE (
    COD_CLIENTE INTEGER
)
RETURNS (
    COD_CONTRATO INTEGER,
    COD_CAMBIO_TITULAR INTEGER,
    NRO_TRAMITE INTEGER,
    FECHA_CESION DATE,
    MOTIVO VARCHAR(50),
    COD_CLIENTE_CEDENTE INTEGER,
    CEDENTE VARCHAR(115),
    COD_CLIENTE_RECEPTOR INTEGER,
    RECEPTOR VARCHAR(115),
    RECEPTOR_INFERIDO SMALLINT,
    ROL VARCHAR(10)
)
AS
BEGIN
  /*
    Nombre: PROC_GET_CESIONES_X_CLIENTE
    Descripcion: Cadena completa de cesiones de derechos de cada contrato en el que el cliente fue cedente
      o receptor de al menos una cesion (sin importar el ORDEN de su fila en HIST_CONTRATOS_CLIENTES).
      Ordenada por contrato y fecha. ROL indica el papel del cliente consultado en cada eslabon:
      'Cedente', 'Receptor' o '-'. Alimenta GRILLA_CESIONES de abm/consultageneralcliente.
    Ultima modificacion: 2026-10-19 - consultageneralcliente, tarea #6354 (ticket #71796)
  */

  FOR
    SELECT DISTINCT H.COD_CONTRATO
    FROM HIST_CONTRATOS_CLIENTES H
    INNER JOIN MOTIVOS_CAMBIOS_TITULARES M ON M.COD_MOTIVO_CAMBIO_TITULAR = H.COD_MOTIVO_CAMBIO_TITULAR
    WHERE H.COD_CLIENTE = :COD_CLIENTE
      AND M.ES_TRANFERENCIA_CONTRATO = 1
    ORDER BY 1
    INTO :COD_CONTRATO
  DO
  BEGIN
    /* Solo si el cliente es cedente o receptor de alguna cesion del contrato (no basta con aparecer
       en el tramite, p. ej. un cotitular solo modificado) */
    IF (EXISTS(SELECT 1
               FROM PRV_GET_CESIONES_X_CONTRATO(:COD_CONTRATO) P
               WHERE P.COD_CLIENTE_CEDENTE = :COD_CLIENTE
                  OR P.COD_CLIENTE_RECEPTOR = :COD_CLIENTE)) THEN
    BEGIN
      FOR
        SELECT P.COD_CAMBIO_TITULAR, P.NRO_TRAMITE, P.FECHA_CESION, P.MOTIVO,
          P.COD_CLIENTE_CEDENTE, P.CEDENTE, P.COD_CLIENTE_RECEPTOR, P.RECEPTOR, P.RECEPTOR_INFERIDO
        FROM PRV_GET_CESIONES_X_CONTRATO(:COD_CONTRATO) P
        ORDER BY P.FECHA_CESION, P.COD_CAMBIO_TITULAR
        INTO :COD_CAMBIO_TITULAR, :NRO_TRAMITE, :FECHA_CESION, :MOTIVO,
          :COD_CLIENTE_CEDENTE, :CEDENTE, :COD_CLIENTE_RECEPTOR, :RECEPTOR, :RECEPTOR_INFERIDO
      DO
      BEGIN
        ROL = '-';
        IF (COD_CLIENTE_CEDENTE = :COD_CLIENTE) THEN
          ROL = 'Cedente';
        ELSE IF (COD_CLIENTE_RECEPTOR = :COD_CLIENTE) THEN
          ROL = 'Receptor';

        SUSPEND;
      END
    END
  END
END^

SET TERM ; ^
