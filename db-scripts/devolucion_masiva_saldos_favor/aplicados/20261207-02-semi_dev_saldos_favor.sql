-- Change: ap-tarea-7131-devoluciones-masivas-saldos-favor | Task: 1.3 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-07
/*
  Change:      ap-tarea-7131-devoluciones-masivas-saldos-favor (Tarea JKmate #7131)
  Formulario:  abm/devolucion_masiva_saldos_favor
  Objeto:      SEMI_DEV_SALDOS_FAVOR (tabla NUEVA, staging del lote; design D1)
  Columnas:    FILTRO            lote (GEN_FILTRO_SEMI, compartido por el patron SEMI_)
               COD_SALDO_A_FAVOR saldo cargado (SALDOS_A_FAVOR.COD_SALDO_A_FAVOR)
               SELECCION         1 = se devuelve
               SALDO             saldo al momento de cargarlo; al generar se compara con el
                                 actual para detectar cambios concurrentes (design D7)
               ORIGEN            'F' filtros, 'X' Excel
               NRO_DEV, FECHA_DEV  devolucion del lote a la que va el saldo y su fecha; los
                                 completa PROC_UPD_SEMI_DEV_SALDOS_FAV desde el plan (design D4)
               COD_MOV_DEV       movimiento generado para el saldo (resultado de la generacion)
  Inverso:     DROP TABLE SEMI_DEV_SALDOS_FAVOR;
               (despues de borrar los SPs que la usan)
  Base ISO8859_1: sin literales acentuados.
*/
CREATE TABLE SEMI_DEV_SALDOS_FAVOR (
    FILTRO T_CLAVE_UNICA NOT NULL,
    COD_SALDO_A_FAVOR INTEGER NOT NULL,
    SELECCION T_BOOLEAN,
    SALDO DECIMAL(18, 3),
    ORIGEN CHAR(1),
    NRO_DEV INTEGER,
    FECHA_DEV DATE,
    COD_MOV_DEV INTEGER,
    FECHA_HORA_CARGA TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_SEMI_DEV_SALDOS_FAVOR PRIMARY KEY (FILTRO, COD_SALDO_A_FAVOR)
);
