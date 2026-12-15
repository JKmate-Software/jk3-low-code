/*
  Change: apt-isr-intelsis-cruce-importes
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/:
  no se aplica en DESARROLLO. Requiere ok explicito del desarrollador (grupo DDL: 01 a 04).
  Contenido: tablas del cruce de importes y columnas nuevas de TMP_CRUCE_ISR_CORRIDAS (heredada de
  apt-isr-intelsis-cruce-cobros-act, design D1).
  Inverso: DROP TABLE TMP_CRUCE_IMP_HIST; DROP TABLE TMP_ISR_PAR; y
    ALTER TABLE TMP_CRUCE_ISR_CORRIDAS DROP TOLERANCIA, DROP FILAS_SIN_PAR, DROP CONTRATOS_DIF_IMP,
    DROP CELDAS_DIF_IMP_C, DROP CELDAS_DIF_IMP_R;
  Ejecucion por MCP: una sentencia por llamada a execute-query, en este orden; los procedures se
  envian sin SET TERM.
*/

/* Emparejamiento renglon a renglon de la corrida vigente: fila del Excel <-> contrato JK (design D2) */
CREATE TABLE TMP_ISR_PAR (
  NRO_CORRIDA   INTEGER NOT NULL,
  NRO_FILA      INTEGER,
  COD_CONTRATO  INTEGER,
  METODO        VARCHAR(20) NOT NULL
);

CREATE INDEX IX_TMP_ISR_PAR_FILA ON TMP_ISR_PAR (NRO_FILA);

CREATE INDEX IX_TMP_ISR_PAR_CONT ON TMP_ISR_PAR (COD_CONTRATO);

/* Foto de las diferencias de importes de cada corrida (TMP_CRUCE_IMPORTES, niveles C y R) */
CREATE TABLE TMP_CRUCE_IMP_HIST (
  NRO_CORRIDA      INTEGER NOT NULL,
  NIVEL            CHAR(1) NOT NULL,
  CONTRATO_EXCEL   VARCHAR(50),
  COD_PROPUESTA    INTEGER,
  NRO_FILA         INTEGER,
  COD_CONTRATO     INTEGER,
  METODO_PAR       VARCHAR(20),
  ARTICULO_EXCEL   VARCHAR(50),
  ARTICULO_JK      VARCHAR(30),
  FECHA_JK         DATE,
  PLAZO_EXCEL      VARCHAR(20),
  PLAZO_JK         VARCHAR(20),
  ESTATUS_EXCEL    VARCHAR(50),
  ESTATUS_JK       VARCHAR(50),
  CFDI_EXCEL       VARCHAR(100),
  CFDI_JK          VARCHAR(100),
  COLUMNA          VARCHAR(31) NOT NULL,
  VALOR_EXCEL      DOUBLE PRECISION,
  VALOR_JK         DOUBLE PRECISION,
  DIFERENCIA       DOUBLE PRECISION
);

CREATE INDEX IX_TMP_IMP_HIST_CORRIDA ON TMP_CRUCE_IMP_HIST (NRO_CORRIDA, NIVEL);

CREATE INDEX IX_TMP_IMP_HIST_PROP ON TMP_CRUCE_IMP_HIST (COD_PROPUESTA);

ALTER TABLE TMP_CRUCE_ISR_CORRIDAS
  ADD TOLERANCIA        DOUBLE PRECISION,
  ADD FILAS_SIN_PAR     INTEGER,
  ADD CONTRATOS_DIF_IMP INTEGER,
  ADD CELDAS_DIF_IMP_C  INTEGER,
  ADD CELDAS_DIF_IMP_R  INTEGER;
