/*
  ROLLBACK de: db-scripts/consultageneralcliente/pendientes/prv-get-cesiones-x-contrato-titular.sql
  Change: amo-consultageneralcliente-cesiones-titular-por-caracter | Task: 2.1
  Estado previo de PRV_GET_CESIONES_X_CONTRATO (regla por ORDEN, change
  2026-10-19-amo-consultageneralcliente-trazabilidad-cesiones), extraido de DESARROLLO el 2026-10-21 con
  extract_ddl de jk3-DESARROLLO (no con isql -x: requeria la password de la base en la linea de comandos).
  Cuerpo solo ASCII: no depende del charset de ejecucion.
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

SET TERM ; ^
