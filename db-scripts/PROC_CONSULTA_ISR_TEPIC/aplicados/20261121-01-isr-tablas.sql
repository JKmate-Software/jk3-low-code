-- Change: apt-proc-consulta-isr-tepic | Task: 1.1 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-21
/*
  Base destino: tepic-prod (excepcion trabajo-en-tepic-prod; firebird-clientes, base "tepic-prod").
  4 sentencias cortas (tablas vacias + comentarios). Requiere ok del desarrollador.
  Estructuras copiadas de TMP_ISR_AJUSTES (apt-isr-intelsis-cruce-importes/sql-prod/18) y
  TMP_ABONOS_MIG_MOV (sql-prod/13, v2). Importes en DOUBLE PRECISION (design D3).
  Los indices de ISR_ABONOS_MIG se crean despues de la carga (03-isr-abonos-mig-carga.sql).
  Inverso: DROP TABLE ISR_ABONOS_MIG; DROP TABLE ISR_AJUSTES; (despues de dropear PROC_CONSULTA_ISR_TEPIC).
*/

CREATE TABLE ISR_AJUSTES (
  COD_CONTRATO     INTEGER NOT NULL,
  EJERCICIO        SMALLINT NOT NULL,
  CONCEPTO         VARCHAR(31) NOT NULL,
  IMPORTE          DOUBLE PRECISION NOT NULL,
  OBSERVACIONES    VARCHAR(200),
  FECHA_ALTA       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT PK_ISR_AJUSTES PRIMARY KEY (COD_CONTRATO, EJERCICIO, CONCEPTO)
);

COMMENT ON TABLE ISR_AJUSTES IS 'Ajustes por contrato y ejercicio que PROC_CONSULTA_ISR_TEPIC resta de la columna CONCEPTO en el ejercicio de FECHA_HASTA. Ejercicio 2025: 3.444 ajustes para respetar lo informado por Intelisis (saldo con pagos de enero 2026, cancelaciones/devoluciones informadas solo en abonos, 12 residuales). Cargados una sola vez por script (apt-proc-consulta-isr-tepic). Pendiente: descontar los ajustes de SALDO_TOTAL de E en los abonos de E+1.';

CREATE TABLE ISR_ABONOS_MIG (
  COD_PROPUESTA    INTEGER NOT NULL,
  ID_MOV           INTEGER NOT NULL,
  MOV              VARCHAR(20),
  MOVID            VARCHAR(20),
  FECHA_MOV        DATE,
  ANIO_MOV         INTEGER,
  RENGLON          NUMERIC(18,5),
  RENGLONSUB       INTEGER,
  APLICA           VARCHAR(20),
  APLICAID         VARCHAR(20),
  ID_DOC           INTEGER,
  MOV_DOC          VARCHAR(20),
  CONTRATOID_MOV   INTEGER,
  IMPORTE          DOUBLE PRECISION,
  COD_CREDITO      INTEGER,
  CANT_CRED        INTEGER,
  ORIGEN_CRED      VARCHAR(5)
);

COMMENT ON TABLE ISR_ABONOS_MIG IS 'Movimientos CONCLUIDO de Intelisis (Cobro, Aplicacion, Nota Credito, Endoso, Reasignacion) que aplican los documentos de cada propuesta migrada (MIG_CXC.CONTRATOID = COD_PROPUESTA), un renglon de MIG_CXCD por fila, IMPORTE en pesos. COD_CREDITO: credito JK por la cuota vinculada (ORIGEN_CRED CUOTA) o unico contrato de la propuesta (UNICO). Foto congelada de TMP_ABONOS_MIG_MOV (corrida 15 del cruce ISR): no sigue cambios posteriores de credito. Fuente de abonos y bonificaciones migrados de PROC_CONSULTA_ISR_TEPIC.';
