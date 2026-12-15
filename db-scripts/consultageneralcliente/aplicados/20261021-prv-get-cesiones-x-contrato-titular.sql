-- Change: amo-consultageneralcliente-cesiones-titular-por-caracter | Task: 2.2 | Server: manual | Aplicado: 2026-10-21
/*
  Change: amo-consultageneralcliente-cesiones-titular-por-caracter | Task: 2.2
  Objeto EXISTENTE modificado: PRV_GET_CESIONES_X_CONTRATO (misma firma y salida; cambia la logica).
  Rollback (estado previo, regla por ORDEN):
    db-scripts/consultageneralcliente/rollback/prv-get-cesiones-x-contrato-titular-rollback.sql
  PROC_GET_CESIONES_X_CLIENTE no se modifica: usa este privado para el filtro y para la salida.

  Regla nueva (tarea #6354, ticket #71796; decisiones del desarrollador 2026-10-21):
    - El caracter de cada fila sale de CARACTER_TITULARES.TIPO_CARACTER; ORDEN no interviene.
    - Cedente: fila Eliminacion o Modificacion con TIPO_CARACTER = 'Titular' (guardan el caracter anterior).
    - Receptor: fila Insercion con TIPO_CARACTER = 'Titular' (RECEPTOR_INFERIDO = 0). Si no hay, el cliente con
      Modificacion en el tramite (distinto del cedente) cuyo caracter posterior es Titular (RECEPTOR_INFERIDO = 1):
      primera fila Eliminacion/Modificacion del cliente en el contrato en un tramite posterior (de cualquier
      motivo) o, si no hay, CONTRATOS_CLIENTES.
    - Tramite sin cedente Titular: no es cesion, no se devuelve.

  Archivo solo ASCII a proposito: la base es ISO8859_1 y TIPO_CAMBIO guarda los valores con acento; se compara
  con STARTING WITH 'Inserci' / 'Eliminaci' / 'Modificaci'. 'Titular' no lleva acento.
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
BEGIN
  /*
    Nombre: PRV_GET_CESIONES_X_CONTRATO
    Descripcion: Cadena de cesiones de derechos de un contrato, una fila por tramite, en orden
      cronologico. El caracter de cada fila sale de CARACTER_TITULARES.TIPO_CARACTER (ORDEN no interviene).
      Cedente: fila Eliminacion o Modificacion con caracter Titular. Receptor: fila Insercion con caracter
      Titular o, si no hay, el cliente modificado en el tramite cuyo caracter posterior es Titular
      (RECEPTOR_INFERIDO = 1).
    Precondiciones: COD_CONTRATO no nulo (lo garantiza PROC_GET_CESIONES_X_CLIENTE).
    Postcondiciones: solo lectura; no modifica datos. Un tramite sin cedente Titular no se devuelve. Si un
      tramite no tiene receptor identificable, COD_CLIENTE_RECEPTOR y RECEPTOR quedan en NULL.
    Ultima modificacion: 2026-10-21 - consultageneralcliente, tarea #6354 (ticket #71796): cedente y receptor
      por caracter Titular.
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
    COD_CLIENTE_CEDENTE = NULL;
    COD_CLIENTE_RECEPTOR = NULL;
    CEDENTE = NULL;
    RECEPTOR = NULL;
    RECEPTOR_INFERIDO = 0;

    /* Cedente: quien era Titular antes del tramite (Eliminacion si sale, Modificacion si queda con otro
       caracter; ambas guardan el caracter anterior) */
    SELECT FIRST 1 H.COD_HISTORIAL, H.COD_CLIENTE
    FROM HIST_CONTRATOS_CLIENTES H
    INNER JOIN CARACTER_TITULARES C ON C.COD_CARACTER_TITULAR = H.COD_CARACTER_TITULAR
    WHERE H.COD_CAMBIO_TITULAR = :COD_CAMBIO_TITULAR
      AND H.COD_CONTRATO = :COD_CONTRATO
      AND C.TIPO_CARACTER = 'Titular'
      AND (H.TIPO_CAMBIO STARTING WITH 'Eliminaci' OR H.TIPO_CAMBIO STARTING WITH 'Modificaci')
    ORDER BY H.COD_HISTORIAL
    INTO :V_HIST_CEDENTE, :COD_CLIENTE_CEDENTE;

    /* Sin cedente Titular el titular no cambio: no es una cesion */
    IF (COD_CLIENTE_CEDENTE IS NOT NULL) THEN
    BEGIN
      /* Receptor directo: insertado como Titular */
      SELECT FIRST 1 H.COD_CLIENTE
      FROM HIST_CONTRATOS_CLIENTES H
      INNER JOIN CARACTER_TITULARES C ON C.COD_CARACTER_TITULAR = H.COD_CARACTER_TITULAR
      WHERE H.COD_CAMBIO_TITULAR = :COD_CAMBIO_TITULAR
        AND H.COD_CONTRATO = :COD_CONTRATO
        AND C.TIPO_CARACTER = 'Titular'
        AND H.TIPO_CAMBIO STARTING WITH 'Inserci'
      ORDER BY H.COD_HISTORIAL
      INTO :COD_CLIENTE_RECEPTOR;

      /* Receptor inferido: cotitular (u otro caracter) que pasa a Titular. Su Modificacion guarda el caracter
         anterior; el posterior sale de su proxima Eliminacion/Modificacion en el contrato (tramite 191) o, si no
         hay, de CONTRATOS_CLIENTES. */
      IF (COD_CLIENTE_RECEPTOR IS NULL) THEN
      BEGIN
        SELECT FIRST 1 H.COD_CLIENTE
        FROM HIST_CONTRATOS_CLIENTES H
        WHERE H.COD_CAMBIO_TITULAR = :COD_CAMBIO_TITULAR
          AND H.COD_CONTRATO = :COD_CONTRATO
          AND H.TIPO_CAMBIO STARTING WITH 'Modificaci'
          AND H.COD_HISTORIAL <> :V_HIST_CEDENTE
          AND H.COD_CLIENTE <> :COD_CLIENTE_CEDENTE
          AND COALESCE(
                (SELECT FIRST 1 C2.TIPO_CARACTER
                 FROM HIST_CONTRATOS_CLIENTES H2
                 INNER JOIN CARACTER_TITULARES C2 ON C2.COD_CARACTER_TITULAR = H2.COD_CARACTER_TITULAR
                 WHERE H2.COD_CONTRATO = H.COD_CONTRATO
                   AND H2.COD_CLIENTE = H.COD_CLIENTE
                   AND (H2.TIPO_CAMBIO STARTING WITH 'Eliminaci' OR H2.TIPO_CAMBIO STARTING WITH 'Modificaci')
                   AND (H2.FECHA_MODIFICACION > :V_FECHA_HORA
                        OR (H2.FECHA_MODIFICACION = :V_FECHA_HORA
                            AND H2.COD_CAMBIO_TITULAR > :COD_CAMBIO_TITULAR))
                 ORDER BY H2.FECHA_MODIFICACION, H2.COD_CAMBIO_TITULAR, H2.COD_HISTORIAL),
                (SELECT FIRST 1 C3.TIPO_CARACTER
                 FROM CONTRATOS_CLIENTES CC
                 INNER JOIN CARACTER_TITULARES C3 ON C3.COD_CARACTER_TITULAR = CC.COD_CARACTER_TITULAR
                 WHERE CC.COD_CONTRATO = H.COD_CONTRATO
                   AND CC.COD_CLIENTE = H.COD_CLIENTE)
              ) = 'Titular'
        ORDER BY H.COD_HISTORIAL
        INTO :COD_CLIENTE_RECEPTOR;

        IF (COD_CLIENTE_RECEPTOR IS NOT NULL) THEN
          RECEPTOR_INFERIDO = 1;
      END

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
  END
END^

SET TERM ; ^
