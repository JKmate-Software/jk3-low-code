-- Change: ap-ticket-74758-distribuir-importe-cuotas | Task: 5.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-09
-- Corrige el script 02: CK_SALDOS_A_FAVOR admite (talonario + comprobante) o (movimiento de fondos) solos. El saldo a favor
-- del cobro se registra contra el movimiento de fondos (como los pagos a cuenta): talonario y comprobante en NULL.
-- Change ap-ticket-74758-distribuir-importe-cuotas (tarea #7144, ticket #74758)
-- PROC_PROCESAR_PAGOS_YF: parametro nuevo IMPORTE_SALDO_A_FAVOR (ultimo, default 0). La validacion del total del
-- movimiento compara contra SUM(CANCELA) + IMPORTE_SALDO_A_FAVOR y, despues de grabar el movimiento, se registra
-- el saldo a favor del cliente con PROC_INSERTA_SALDO_A_FAVOR (si falla, EX_SALDO_FAVOR_COBRO deshace el cobro).
-- BASE: version vigente en DESARROLLO al 2026-12-09, despues de aplicar los scripts 32, 38, 85 y 89 del
-- repositorio central (merge de aplicados/20261204-fl-7122-proc_procesar_pagos_yf.sql + reactivacion del
-- titular retirado de aplicados/20261119-04-PROC_PROCESAR_PAGOS_YF-reactivar-al-dia.sql). Rebasado en task 1.2.
-- Requiere: pendientes/ap-74758-01-ex_saldo_favor_cobro.sql
-- Respaldo: rollback/ap-74758-proc_procesar_pagos_yf-rollback.sql
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_PROCESAR_PAGOS_YF (
    COD_TRANSACCION INTEGER,
    COD_GASTO INTEGER,
    COD_CATEGORIA_DESCUENTO INTEGER,
    COD_TALONARIO_FC INTEGER,
    COD_TALONARIO_NC INTEGER,
    COD_TALONARIO_ND INTEGER,
    COD_TIPO_COMPROBANTE_FC INTEGER,
    COD_TIPO_COMPROBANTE_NC INTEGER,
    COD_TIPO_COMPROBANTE_ND INTEGER,
    FECHA VARCHAR(12),
    COD_CLIENTE INTEGER,
    COD_USUARIO INTEGER,
    COD_CONFIGURACION INTEGER,
    COD_PROPUESTA INTEGER,
    COD_MOVIMIENTO_FONDO INTEGER,
    COD_COBRADOR INTEGER,
    COD_CATEGORIA_EMISION INTEGER,
    GENERA_NOTA_CRED INTEGER,
    COD_PERFIL_IMP_FACT INTEGER,
    PAGRUPAR_CUOTAS SMALLINT,
    COD_TALONARIO_RENDICION INTEGER,
    NRO_COMPROBANTE_RENDICION VARCHAR(15),
    COD_MOTIVO_NC INTEGER,
    COD_MOTIVO_ND INTEGER,
    IMPORTE_SALDO_A_FAVOR NUMERIC(18, 2) = 0
)
RETURNS (
    RESULTADO INTEGER,
    SALIDA VARCHAR(100),
    SELECCION INTEGER,
    CODIGO INTEGER,
    CUOTA INTEGER,
    PAGO INTEGER,
    DESCRIPCION VARCHAR(80),
    FECHA_EMISION DATE,
    FECHA_VENCIMIENTO DATE,
    FECHA_CUOTA DATE,
    FECHA_PAGO DATE,
    FECHA_RENDICION DATE,
    COD_MEDIO_COBRO INTEGER,
    MONTO NUMERIC(18, 2),
    CANCELA NUMERIC(18, 2),
    CAPITAL NUMERIC(18, 2),
    INTERES NUMERIC(18, 2),
    PUNITORIO NUMERIC(18, 2),
    GASTOS NUMERIC(18, 2),
    DESCUENTO NUMERIC(18, 2),
    TOTAL NUMERIC(18, 2),
    COD_TALONARIO_EMISION INTEGER,
    TABLA VARCHAR(50),
    NRO_COMPROBANTE_EMISION VARCHAR(15),
    INTERES_MORA NUMERIC(18, 5),
    TIEMPO_INTERES VARCHAR(10),
    TIPO_INTERES VARCHAR(20),
    COD_TALONARIO_FACTURACION INTEGER,
    NRO_COMPROBANTE_FACTURACION VARCHAR(15),
    CALC_PUNITORIO NUMERIC(18, 5),
    DIAS INTEGER,
    COD_TALONARIO_PREIMPRESION INTEGER,
    EN_DEBITO_TARJ INTEGER,
    EN_DEBITO_CBU INTEGER,
    COTIZACION NUMERIC(18, 5),
    COD_MONEDA INTEGER,
    FECHA_HASTA DATE,
    COD_TIPOCOMP_FACT_ASOCIADA INTEGER,
    NRO_COMPROBANTE_FAC VARCHAR(15),
    NRO_COMPROBANTE_ND VARCHAR(15),
    NRO_COMPROBANTE_NC VARCHAR(15),
    ERROR VARCHAR(1000),
    COD_PLAN_VENTA INTEGER,
    COD_DETALLE INTEGER,
    TIPO_DETALLE VARCHAR(100),
    TIPO_COMPROBANTE_EMISION VARCHAR(25),
    COD_PERFIL_FACTURACION INTEGER,
    PROP_PUNI DOUBLE PRECISION,
    PROP_GASTO_COB DOUBLE PRECISION,
    PROP_INTERES DOUBLE PRECISION,
    PROP_CAPITAL DOUBLE PRECISION,
    PROP_PAGO DOUBLE PRECISION,
    NRO_FAC_CUOTA VARCHAR(20),
    COD_TALONARIO_CUOTA INTEGER,
    PROP_PUNITORIOS DOUBLE PRECISION,
    PROP_GASTO_TOT DOUBLE PRECISION,
    COD_MOTIVO INTEGER,
    FACTURAR INTEGER,
    IMPORTE_FACTURAR DOUBLE PRECISION,
    NOTA_DEBITO INTEGER,
    NOTA_CREDITO INTEGER,
    PAGO_PARCIAL INTEGER,
    GASTOS_AUX DOUBLE PRECISION,
    PUNITORIO_AUX DOUBLE PRECISION,
    GASTOS_AUX_TOT DOUBLE PRECISION,
    PUNITORIO_AUX_TOT DOUBLE PRECISION,
    GASTOS_AUX_SAL DOUBLE PRECISION,
    PUNITORIO_AUX_SAL DOUBLE PRECISION,
    PASO SMALLINT,
    PASO_INTERNO VARCHAR(20),
    COD_CAT_IVA INTEGER,
    COD_GASTO_CUOTA VARCHAR(50)
)
AS
/* Nombre: PROC_PROCESAR_PAGOS_YF
     Descripcion: motor de imputacion y facturacion del formulario web abm/imputyfacturacion
       (proceso 1111111704). Recorre las cuotas seleccionadas en SEMI_PAGOS_MOSTRADOR para la
       COD_TRANSACCION de la corrida, genera NC/ND cuando corresponde, emite la factura via
       PROC_CREAR_FACT_DE_TALON_TRANS e imputa el movimiento de fondo contra las cuotas.
     Ultima modificacion: 2026-09-22 -- change ap-imputyfacturacion-propuesta-y-observacion-comprobante,
       COMPROBANTES.COD_PROPUESTA se deriva de las cuotas imputadas en vez del parametro de
       entrada :COD_PROPUESTA (ver design.md, Decisiones 2 y 3).
     Ultima modificacion: 2026-09-22 -- mismo change, segundo script: la derivacion sube por
       encima de IF (:FACTURAR = 1) y el mismo valor se graba tambien en
       MOVIMIENTOS_FONDOS.COD_PROPUESTA del movimiento de fondo de la corrida y en
       COMPROBANTES.COD_PROPUESTA del comprobante de imputacion asociado a ese movimiento,
       emita o no factura la corrida (ver design.md, Decision 4).
     Ultima modificacion: 2026-11-12 -- change ap-tarea-6768-nc-descuento-prorrateo-conceptos,
       se restaura el calculo de COD_PROPUESTA_CUOTAS que se habia perdido.
     Ultima modificacion: 2026-11-12 -- mismo change, segundo script: la factura se emite ANTES de la NC
       por descuento (la NC reparte el descuento entre los conceptos de la factura de origen). Flag
       DESCUENTO_EN_NC (GENERA_NOTA_CRED = 1 sin PRJ_PARQUES_DE_CHILE): la factura sale sin el descuento y
       la NC lo lleva; el pago imputado queda con DESCUENTO = 0. La NC usa COD_PROPUESTA_CUOTAS.
     Ultima modificacion: 2026-11-12 -- change ap-tarea-6768-pago-parcial-descuento, en el pago parcial el
       saldo pendiente es total - cancelado - descuento en CUOTAS y CUOTAS_PERIODICAS con cualquier
       GENERA_NOTA_CRED (antes los creditos prorrateaban el descuento y las periodicas con GENERA_NOTA_CRED = 1
       no lo restaban).
     Ultima modificacion: 2026-11-18 -- change apt-movfondos-total-exacto, antes de cualquier escritura se
       valida que el movimiento de fondos semi de la corrida coincida con SUM(CANCELA) de las cuotas
       seleccionadas (Debe y Haber). Exceptuado: sin semi (saldo a favor) y PRJ_SANAGUS_TUC.
     Ultima modificacion: 2026-12-03 -- change fl-tarea-7099-punitorio-gastos-en-cuota (tarea #7099, ticket #75522), en un
       cobro sin nota de debito las cuotas sin factura previa graban su punitorio y sus gastos: a DET_COMP se le
       pasa el tope en NULL (tope por cuota segun su CANCELA) y en los cargos del cobrador se aplica el mismo tope
       y NOTA_DEBITO NULL cuenta como 0 (se cargan los recargos). Con nota de debito, igual que antes.
     Ultima modificacion: 2026-12-03 -- mismo change, segundo script: antes de grabar nada, en un cobro sin nota de
       debito que factura punitorio o gastos de cuotas sin factura previa, valida que exista la categoria de gasto
       de moratorio (COD_GASTO o perfil) y el articulo de gastos de cobranza del perfil; si falta, RESULTADO = 0,
       ERROR y no se graba el cobro (antes DET_COMP cortaba con ERROR y el cobro quedaba grabado a medias).
     Ultima modificacion: 2026-12-04 -- change fl-tarea-7122-combo-gasto-moratorio (tarea #7122, ticket #75522), con
       punitorio en el cobro, si COD_GASTO no existe en GASTOS (p. ej. llego el codigo de una categoria) se rechaza
       con RESULTADO = 0 y ERROR antes de grabar nada (antes cortaba con error de base en DET_COMPROBANTES_GASTOS).
     Ultima modificacion: 2026-12-08 -- change ap-ticket-74758-distribuir-importe-cuotas (tarea #7144, ticket #74758),
       parametro IMPORTE_SALDO_A_FAVOR (default 0): sobrante del importe recibido. Se valida antes de escribir
       (no negativo; solo con movimiento semi nuevo), el total del movimiento se compara contra
       SUM(CANCELA) + IMPORTE_SALDO_A_FAVOR y, grabado el movimiento, se registra en SALDOS_A_FAVOR via
       PROC_INSERTA_SALDO_A_FAVOR (RESULTADO = 0 -> EX_SALDO_FAVOR_COBRO). */
DECLARE VARIABLE MONTO_REND DOUBLE PRECISION ;
DECLARE VARIABLE COD_TALONARIO_EMISIONR INTEGER;
DECLARE VARIABLE NRO_COMPROBANTE_EMISIONR VARCHAR(15);
DECLARE VARIABLE COD_TALONARIO_FACTURACIONR INTEGER;
DECLARE VARIABLE NRO_COMPROBANTE_FACTURACIONR VARCHAR(15);
DECLARE VARIABLE ORDEN_REND INTEGER;

DECLARE VARIABLE SALDO DOUBLE PRECISION;

DECLARE VARIABLE COD_TAL_IMPUTACION INTEGER;
DECLARE VARIABLE NRO_COMPROBANTE_IMPU  VARCHAR(15);

DECLARE VARIABLE PAGO_NUEVO INTEGER;
DECLARE VARIABLE COD_MONEDA_CORRIENTE INTEGER;
DECLARE VARIABLE COD_SEMI_PAGOS_MOSTRADOR INTEGER;

-- Para los saldos a favor
DECLARE VARIABLE COD_MOVIMIENTO_FONDO_SALDO INTEGER;
DECLARE VARIABLE COD_TALONARIO_NC_SALDO INTEGER;
DECLARE VARIABLE NRO_COMPROBANTE_NC_SALDO CHAR(15);

DECLARE VARIABLE HACER_FACTURA_EN_CERO SMALLINT;

/* change ap-imputyfacturacion-propuesta-y-observacion-comprobante */
DECLARE VARIABLE COD_PROPUESTA_CUOTAS INTEGER;
DECLARE VARIABLE CANT_PROPUESTAS_CUOTAS INTEGER;

DECLARE VARIABLE USA_FECHA_MOV_COMO_RENDICION SMALLINT;

/* change ap-tarea-6768-nc-descuento-prorrateo-conceptos */
DECLARE VARIABLE DESCUENTO_EN_NC SMALLINT;

/* change apt-movfondos-total-exacto */
DECLARE VARIABLE IMPORTE_IMPUTAR DECIMAL(18,3);
DECLARE VARIABLE TOTAL_DEBE_MOV DECIMAL(18,3);
DECLARE VARIABLE TOTAL_HABER_MOV DECIMAL(18,3);

/* change ap-ticket-74758-distribuir-importe-cuotas */
DECLARE VARIABLE SALDO_FAVOR_COBRO DECIMAL(18,3);
DECLARE VARIABLE RESULTADO_SALDO SMALLINT;
DECLARE VARIABLE MENSAJE_SALDO VARCHAR(500);
BEGIN
  PASO=0;
  ERROR=NULL;
  FACTURAR = NULL;
  NOTA_CREDITO = NULL;
  NOTA_DEBITO = NULL;
  PAGO_PARCIAL = NULL;

  HACER_FACTURA_EN_CERO = 0;
  IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR IN ('PRJ_NN'))) THEN -- Agregar los casos donde se permita facturas en 0
    HACER_FACTURA_EN_CERO = 1;

  USA_FECHA_MOV_COMO_RENDICION = 0;
  IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR IN ('PRJ_PLENITUD'))) THEN -- Agregar los casos donde la fecha de rendición es la fecha del mov
    USA_FECHA_MOV_COMO_RENDICION = 1;

  /* ap-tarea-6768: con "Genera nota de credito" el descuento de las cuotas sin factura va en la NC (no en la
     factura). En PRJ_PARQUES_DE_CHILE no: su GENNC ignora las cuotas sin factura previa. */
  DESCUENTO_EN_NC = 0;
  IF (COALESCE(:GENERA_NOTA_CRED, 0) = 1
      AND NOT EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR = 'PRJ_PARQUES_DE_CHILE')) THEN
    DESCUENTO_EN_NC = 1;

  /* change ap-ticket-74758-distribuir-importe-cuotas: el saldo a favor del sobrante solo se genera con un cobro
     nuevo (movimiento semi) y no puede ser negativo. Antes de cualquier escritura. */
  SALDO_FAVOR_COBRO = COALESCE(:IMPORTE_SALDO_A_FAVOR, 0);

  IF (:SALDO_FAVOR_COBRO < 0) THEN
  BEGIN
    RESULTADO = 0;
    ERROR = 'El saldo a favor del cobro no puede ser negativo (' || CAST(:SALDO_FAVOR_COBRO AS DECIMAL(18,2))
      || '). No se grabo el cobro.';
    SUSPEND;
    EXIT;
  END

  IF (:SALDO_FAVOR_COBRO > 0
      AND (:COD_MOVIMIENTO_FONDO IS NULL
           OR NOT EXISTS(SELECT 1 FROM SEMI_MOVIMIENTOS_FONDOS SM WHERE SM.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO))) THEN
  BEGIN
    RESULTADO = 0;
    ERROR = 'El saldo a favor solo se genera con un cobro nuevo, no al pagar con un saldo a favor existente. '
      || 'No se grabo el cobro.';
    SUSPEND;
    EXIT;
  END

  /* change apt-movfondos-total-exacto: el movimiento de fondos del cobro debe coincidir exactamente
     con lo que se imputa a las cuotas. Va antes de cualquier escritura para que el rechazo no deje
     nada grabado. Sin semi (saldo a favor, reutiliza un movimiento ya grabado) o con PRJ_SANAGUS_TUC
     (promociones: el descuento no esta en SEMI_PAGOS_MOSTRADOR) no se valida. */
  IF (:COD_MOVIMIENTO_FONDO IS NOT NULL
      AND EXISTS(SELECT 1 FROM SEMI_MOVIMIENTOS_FONDOS SM WHERE SM.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO)
      AND NOT EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T WHERE T.PRECOMPILADOR = 'PRJ_SANAGUS_TUC')) THEN
  BEGIN
    SELECT COALESCE(SUM(S.CANCELA), 0)
    FROM SEMI_PAGOS_MOSTRADOR S
    WHERE S.SELECCION = 1
    AND S.COD_TRANSACCION = :COD_TRANSACCION
    INTO :IMPORTE_IMPUTAR;

    SELECT COALESCE(SUM(D.DEBE), 0), COALESCE(SUM(D.HABER), 0)
    FROM SEMI_DET_MOVIMIENTOS_FONDOS D
    WHERE D.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
    INTO :TOTAL_DEBE_MOV, :TOTAL_HABER_MOV;

    /* ap-ticket-74758: el movimiento cubre lo imputado mas el saldo a favor del sobrante */
    IF (ABS(:TOTAL_DEBE_MOV - (:IMPORTE_IMPUTAR + :SALDO_FAVOR_COBRO)) > 0.005
        OR ABS(:TOTAL_HABER_MOV - (:IMPORTE_IMPUTAR + :SALDO_FAVOR_COBRO)) > 0.005) THEN
    BEGIN
      RESULTADO = 0;
      ERROR = 'El total del movimiento de fondos (Debe ' || CAST(:TOTAL_DEBE_MOV AS DECIMAL(18,2))
        || ' / Haber ' || CAST(:TOTAL_HABER_MOV AS DECIMAL(18,2))
        || ') no coincide con el importe a imputar a las cuotas (' || CAST(:IMPORTE_IMPUTAR AS DECIMAL(18,2))
        || IIF(:SALDO_FAVOR_COBRO > 0, ') mas el saldo a favor (' || CAST(:SALDO_FAVOR_COBRO AS DECIMAL(18,2)), '')
        || '). No se grabo el cobro.';
      SUSPEND;
      EXIT;
    END
  END

--Aplico el descuento ganado por promocion si corresponde

--  SELECT RESULTADO
--  FROM PROC_PROCESAR_PAGOS_CALC_DESC(:COD_TRANSACCION, :FECHA, 1)
--  INTO :RESULTADO;

----

  RESULTADO = 0;

  SELECT C.VALOR_NUMERICO
  FROM CONFIGURACION_GENERAL C
  WHERE C.MACRO = 'MONEDA_COR'
  INTO :COD_MONEDA_CORRIENTE;


  SELECT MAX(1)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND S.NRO_COMPROBANTE_FACTURACION IS NULL
  INTO :FACTURAR;

  IF (:FACTURAR = 1) THEN
  BEGIN
    SELECT SUM(S.CANCELA + IIF(:DESCUENTO_EN_NC = 1, S.DESCUENTO, 0))
    FROM SEMI_PAGOS_MOSTRADOR S
    WHERE S.SELECCION = 1
    AND S.COD_TRANSACCION = :COD_TRANSACCION
    AND S.NRO_COMPROBANTE_FACTURACION IS NULL
    INTO :IMPORTE_FACTURAR;

    IF (:IMPORTE_FACTURAR = 0 AND :HACER_FACTURA_EN_CERO = 0) THEN
      FACTURAR = 0;
  END

  SELECT MAX(1)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND (( S.NRO_COMPROBANTE_FACTURACION IS NOT NULL) OR (COALESCE( :GENERA_NOTA_CRED,0) = 1))
  AND S.DESCUENTO > 0
  INTO :NOTA_CREDITO;

  SELECT MAX(1)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND (( S.NRO_COMPROBANTE_FACTURACION IS NOT NULL) OR (COALESCE( :GENERA_NOTA_CRED,0) = 1))
  AND (S.PUNITORIO > 0 OR S.GASTOS > 0)
  INTO :NOTA_DEBITO;

  /* change fl-tarea-7099-punitorio-gastos-en-cuota: sin nota de debito, el punitorio y los gastos de las cuotas sin
     factura previa se facturan (tope por CANCELA, ver DET_COMP). Si falta la configuracion para facturarlos, se
     rechaza el cobro aca, antes de cualquier escritura; si no, DET_COMP cortaria con ERROR a mitad de la factura y
     el cobro quedaria grabado igual. */
  IF (:FACTURAR = 1 AND COALESCE(:NOTA_DEBITO, 0) <> 1) THEN
  BEGIN
    IF (:COD_GASTO IS NULL
        AND EXISTS(SELECT 1 FROM SEMI_PAGOS_MOSTRADOR S
                   WHERE S.SELECCION = 1
                   AND S.COD_TRANSACCION = :COD_TRANSACCION
                   AND S.NRO_COMPROBANTE_FACTURACION IS NULL
                   AND MINVALUE(S.PUNITORIO, S.CANCELA - MINVALUE(S.GASTOS, S.CANCELA)) > 0)
        AND NOT EXISTS(SELECT 1 FROM DET_PERFIL_CAT_GASTOS D
                       INNER JOIN GASTOS G ON G.COD_CAT_GASTO = D.COD_CAT_GASTO
                       WHERE D.COD_PERFIL_IMP_FACT = :COD_PERFIL_IMP_FACT)) THEN
    BEGIN
      RESULTADO = 0;
      ERROR = 'Hay punitorio para facturar y falta la categoria de gasto de moratorio (en pantalla o en el perfil de imputacion). No se grabo el cobro.';
      SUSPEND;
      EXIT;
    END

    IF (EXISTS(SELECT 1 FROM SEMI_PAGOS_MOSTRADOR S
               WHERE S.SELECCION = 1
               AND S.COD_TRANSACCION = :COD_TRANSACCION
               AND S.NRO_COMPROBANTE_FACTURACION IS NULL
               AND MINVALUE(S.GASTOS, S.CANCELA) > 0)
        AND NOT EXISTS(SELECT 1 FROM PERFIL_IMPUT_FACT P
                       WHERE P.COD_PERFIL_IMP_FACT = :COD_PERFIL_IMP_FACT
                       AND P.COD_ARTICULO_GASTOS_COBRANZA IS NOT NULL)) THEN
    BEGIN
      RESULTADO = 0;
      ERROR = 'Hay gastos de cobranza para facturar y el perfil de imputacion no tiene articulo de gastos de cobranza. No se grabo el cobro.';
      SUSPEND;
      EXIT;
    END
  END

  /* change fl-tarea-7122-combo-gasto-moratorio: COD_GASTO es un gasto (GASTOS.COD_GASTO), no una categoria. Con
     punitorio en el cobro, un COD_GASTO inexistente se rechaza aca, antes de cualquier escritura; si no, el INSERT en
     DET_COMPROBANTES_GASTOS (factura o nota de debito) corta con un error de base. Sin punitorio no se usa. */
  IF (:COD_GASTO IS NOT NULL
      AND EXISTS(SELECT 1 FROM SEMI_PAGOS_MOSTRADOR S
                 WHERE S.SELECCION = 1
                 AND S.COD_TRANSACCION = :COD_TRANSACCION
                 AND S.PUNITORIO > 0)
      AND NOT EXISTS(SELECT 1 FROM GASTOS G WHERE G.COD_GASTO = :COD_GASTO)) THEN
  BEGIN
    RESULTADO = 0;
    ERROR = 'El gasto de moratorio elegido (codigo ' || :COD_GASTO || ') no existe. Revise el gasto de moratorio '
      || 'seleccionado en pantalla. No se grabo el cobro.';
    SUSPEND;
    EXIT;
  END

  -- Guardo el movimiento de fondos al inicio
  COD_TAL_IMPUTACION = NULL;
  NRO_COMPROBANTE_IMPU = NULL;

  IF (:COD_MOVIMIENTO_FONDO IS NOT NULL) THEN
  BEGIN
    SELECT RESULTADO, MENSAJE_ERROR
    FROM PROC_GRABAR_MOV_FONDOS_JK3(:COD_MOVIMIENTO_FONDO)
    INTO :RESULTADO, :ERROR;

    IF (RESULTADO = 0) THEN
    BEGIN
      SUSPEND;
      EXIT;
    END

    SELECT M.COD_TALONARIO, M.NRO_COMPROBANTE, M.FECHA
    FROM MOVIMIENTOS_FONDOS M
    WHERE M.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
    INTO :COD_TAL_IMPUTACION, :NRO_COMPROBANTE_IMPU, :FECHA_RENDICION;

    /* change ap-ticket-74758-distribuir-importe-cuotas: el sobrante del importe recibido queda como saldo a favor
       del cliente, asociado al movimiento del cobro. Ya hubo escrituras: si falla, la excepcion deshace todo. */
    IF (:SALDO_FAVOR_COBRO > 0) THEN
    BEGIN
      SELECT RESULTADO, MENSAJE_ERROR
      FROM PROC_INSERTA_SALDO_A_FAVOR(NULL, NULL, :COD_MOVIMIENTO_FONDO,
        :COD_CLIENTE, CAST(:FECHA AS DATE), :SALDO_FAVOR_COBRO, :SALDO_FAVOR_COBRO)
      INTO :RESULTADO_SALDO, :MENSAJE_SALDO;

      IF (COALESCE(:RESULTADO_SALDO, 0) <> 1) THEN
        EXCEPTION EX_SALDO_FAVOR_COBRO
          'No se pudo registrar el saldo a favor del cobro: ' || COALESCE(:MENSAJE_SALDO, 'sin detalle') || '.';
    END
  END
  ELSE IF (:COD_MOVIMIENTO_FONDO_SALDO IS NOT NULL) THEN
  BEGIN
    SELECT M.COD_TALONARIO, M.NRO_COMPROBANTE, M.FECHA
    FROM MOVIMIENTOS_FONDOS M
    WHERE M.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO_SALDO
    INTO :COD_TAL_IMPUTACION, :NRO_COMPROBANTE_IMPU, :FECHA_RENDICION;
  END

  IF (:USA_FECHA_MOV_COMO_RENDICION = 0) THEN
    FECHA_RENDICION = :FECHA;

  /* change ap-imputyfacturacion-propuesta-y-observacion-comprobante (restaurado por
     ap-tarea-6768-nc-descuento-prorrateo-conceptos):
     la propuesta que se graba en COMPROBANTES.COD_PROPUESTA del comprobante emitido y en
     MOVIMIENTOS_FONDOS.COD_PROPUESTA del movimiento de fondo de esta corrida sale de las
     cuotas efectivamente imputadas, no del parametro de entrada :COD_PROPUESTA.
     Una sola propuesta distinta => esa; ninguna o mas de una => NULL.
     COUNT(DISTINCT ...) ignora los NULL, asi que cuotas sin propuesta dan 0. */
  COD_PROPUESTA_CUOTAS = NULL;

  SELECT COUNT(DISTINCT S.COD_PROPUESTA)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
    AND S.COD_TRANSACCION = :COD_TRANSACCION
  INTO :CANT_PROPUESTAS_CUOTAS;

  IF (:CANT_PROPUESTAS_CUOTAS = 1) THEN
  BEGIN
    SELECT DISTINCT S.COD_PROPUESTA
    FROM SEMI_PAGOS_MOSTRADOR S
    WHERE S.SELECCION = 1
      AND S.COD_TRANSACCION = :COD_TRANSACCION
      AND S.COD_PROPUESTA IS NOT NULL
    INTO :COD_PROPUESTA_CUOTAS;
  END

  /* El movimiento de fondo de la corrida queda con esa misma propuesta. Solo se actualiza
     :COD_MOVIMIENTO_FONDO: la corrida cancelada con saldo a favor llega sin ese parametro
     y su movimiento queda en NULL, deliberadamente fuera de alcance (design.md, Decision 4). */
  IF (:COD_MOVIMIENTO_FONDO IS NOT NULL) THEN
  BEGIN
    UPDATE MOVIMIENTOS_FONDOS M
    SET M.COD_PROPUESTA = :COD_PROPUESTA_CUOTAS
    WHERE M.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO;

    IF (:COD_TAL_IMPUTACION IS NOT NULL) THEN
    BEGIN
      UPDATE COMPROBANTES M
      SET M.COD_PROPUESTA = :COD_PROPUESTA_CUOTAS
      WHERE M.COD_TALONARIO = :COD_TAL_IMPUTACION
      AND M.NRO_COMPROBANTE = :NRO_COMPROBANTE_IMPU;
    END
  END

  -- Actualizo los saldos a favor en caso de existir
  MERGE INTO SALDOS_A_FAVOR DEST
  USING (SELECT S.COD_SALDO_A_FAVOR, SUM(S.CANCELA) AS CANCELA
    FROM SEMI_PAGOS_MOSTRADOR S
    WHERE S.COD_TRANSACCION = :COD_TRANSACCION
      AND S.SELECCION = 1
      AND S.COD_SALDO_A_FAVOR IS NOT NULL
    GROUP BY S.COD_SALDO_A_FAVOR) SRC
  ON SRC.COD_SALDO_A_FAVOR = DEST.COD_SALDO_A_FAVOR
  WHEN MATCHED THEN
    UPDATE SET
      DEST.SALDO = DEST.SALDO - SRC.CANCELA;

  SELECT CL.COD_CAT_IVA
  FROM CLIENTES CL
  INNER JOIN CAT_IVA C ON C.COD_CAT_IVA = CL.COD_CAT_IVA
  WHERE CL.COD_CLIENTE = :COD_CLIENTE
  INTO :COD_CAT_IVA;

  SELECT MAX(1)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND S.CANCELA < S.CAPITAL +S.INTERES + S.GASTOS +  S.PUNITORIO - S.DESCUENTO
  INTO :PAGO_PARCIAL;

  IF (:COD_CONFIGURACION IS NULL) THEN
  BEGIN
    -- Necesario para PROMED
    SELECT FIRST 1 S.CODIGO
    FROM SEMI_PAGOS_MOSTRADOR S
    WHERE S.COD_TRANSACCION = :COD_TRANSACCION
    AND S.TABLA = 'CUOTAS_PERIODICAS'
    INTO :COD_CONFIGURACION;
  END

--con el perfil de facturacion obtengo el articulo para los gastos y NC
  COD_GASTO_CUOTA = NULL;

  SELECT  P.COD_ARTICULO_GASTOS_COBRANZA
  FROM PERFIL_IMPUT_FACT P
  WHERE P.COD_PERFIL_IMP_FACT=:COD_PERFIL_IMP_FACT
  INTO :COD_GASTO_CUOTA;

  IF (:COD_GASTO IS NULL ) THEN
  BEGIN
    SELECT MAX(G.COD_GASTO)
    FROM DET_PERFIL_CAT_GASTOS D
    INNER JOIN GASTOS G ON G.COD_CAT_GASTO = D.COD_CAT_GASTO
    WHERE D.COD_PERFIL_IMP_FACT = :COD_PERFIL_IMP_FACT
    INTO :COD_GASTO;
  END

  IF (:COD_CATEGORIA_DESCUENTO IS NULL) THEN
  BEGIN
    SELECT MAX(D.COD_CAT_DESCUENTO)
    FROM DET_PERFIL_CAT_DESCUENTOS D
    WHERE D.COD_PERFIL_IMP_FACT = :COD_PERFIL_IMP_FACT
    INTO :COD_CATEGORIA_DESCUENTO;
  END


  /* ap-tarea-6768: la generacion de la NC por descuento se movio despues de la factura
     (ver "-- NC por descuento" mas abajo). */

  IF (:NOTA_DEBITO = 1) THEN
  BEGIN
      SELECT NRO_COMPROBANTE_ND_SAL, COD_TALONARIO_ND_SAL, COD_TIPO_COMPROBANTE_ND_SAL, ERROR, PASO
      FROM  PROC_PROCESAR_PAGOS_YF_GENND(:COD_TRANSACCION
          ,:COD_GASTO,:COD_TALONARIO_FC,:COD_TALONARIO_NC
          ,:COD_TALONARIO_ND,:COD_TIPO_COMPROBANTE_FC,:COD_TIPO_COMPROBANTE_NC
          ,:COD_TIPO_COMPROBANTE_ND,:FECHA,:COD_CLIENTE,:COD_USUARIO,:COD_CONFIGURACION
          ,:COD_PROPUESTA,:COD_MOVIMIENTO_FONDO,:COD_COBRADOR,:COD_CATEGORIA_EMISION
          ,:GENERA_NOTA_CRED,:COD_PERFIL_IMP_FACT, :COD_CAT_IVA, :COD_MOTIVO_ND)
      INTO  :NRO_COMPROBANTE_ND, :COD_TALONARIO_ND, :COD_TIPO_COMPROBANTE_ND, :ERROR, :PASO_INTERNO;
      PASO=10;

      IF (:ERROR IS NOT NULL) THEN
      BEGIN
          SUSPEND;
          EXIT;
      END
  END --Fin Nota de Debito--

    PUNITORIO_AUX_SAL = 0;
    GASTOS_AUX_SAL = 0;
    PUNITORIO_AUX_SAL = :PUNITORIO_AUX_TOT;
    GASTOS_AUX_SAL = :GASTOS_AUX_TOT;

    IF (:PAGO_PARCIAL = 1) THEN
    BEGIN
        NRO_FAC_CUOTA = NULL;
        COD_TALONARIO_CUOTA = NULL;

        FOR
          SELECT S.CODIGO, S.CUOTA, S.PAGO, S.TABLA,
             S.MONTO, S.CAPITAL, S.INTERES, S.PUNITORIO, S.TOTAL, S.CANCELA
             , S.DESCUENTO, S.COTIZACION, S.GASTOS,
              CAST(( CAST(COALESCE( S.CAPITAL,0)AS DOUBLE PRECISION) / CAST(S.TOTAL AS DOUBLE PRECISION)) AS DOUBLE PRECISION) ,
              CAST((CAST(COALESCE(S.INTERES,0)AS DOUBLE PRECISION) / CAST(S.TOTAL AS DOUBLE PRECISION)) AS DOUBLE PRECISION) ,
              CAST((CAST(COALESCE(S.PUNITORIO,0)AS DOUBLE PRECISION) / CAST(S.TOTAL AS DOUBLE PRECISION)) AS DOUBLE PRECISION ),
              CAST(( CAST(COALESCE( S.GASTOS,0)AS DOUBLE PRECISION) / CAST(S.TOTAL AS DOUBLE PRECISION)) AS DOUBLE PRECISION ),
              S.NRO_COMPROBANTE_FACTURACION, S.COD_TALONARIO_FACTURACION, S.COD_SEMI_PAGOS_MOSTRADOR
          FROM SEMI_PAGOS_MOSTRADOR S
          WHERE S.SELECCION = 1
          AND S.COD_TRANSACCION = :COD_TRANSACCION
          AND S.CANCELA < S.TOTAL
          INTO  :CODIGO, :CUOTA, :PAGO, :TABLA, :MONTO, :CAPITAL,
                :INTERES, :PUNITORIO, :TOTAL, :CANCELA
                , :DESCUENTO, :COTIZACION, :GASTOS,
                :PROP_CAPITAL, :PROP_INTERES, :PROP_PUNI, :PROP_GASTO_COB,
                :NRO_FAC_CUOTA, :COD_TALONARIO_CUOTA, :COD_SEMI_PAGOS_MOSTRADOR
        DO
        BEGIN

          IF (:CANCELA >= :GASTOS ) THEN
          BEGIN
              PROP_GASTO_TOT = 1;
          END
          ELSE
          BEGIN
            PROP_GASTO_TOT = cast(:CANCELA as DOUBLE PRECISION)/ cast(:GASTOS as DOUBLE PRECISION);
            GASTOS = :CANCELA;
          END

          PROP_PUNITORIOS = 0;

          IF ( (:CANCELA - :GASTOS) >= :PUNITORIO ) THEN
          BEGIN
              PROP_PUNITORIOS  = 1;
          END
          ELSE
          BEGIN
              PROP_PUNITORIOS = cast(( :CANCELA - :GASTOS  ) as DOUBLE PRECISION) / cast(:PUNITORIO as DOUBLE PRECISION);
              PUNITORIO  =  ( :CANCELA - :GASTOS )  ;
          END

          /* ap-tarea-6768-pago-parcial-descuento: el descuento siempre baja la cuota (va en la factura o en la
             NC), con cualquier GENERA_NOTA_CRED. El pago saldado cubre CANCELA - PUNITORIO - GASTOS + DESCUENTO
             del capital+interes y el pendiente nuevo queda por CAPITAL + INTERES + GASTOS + PUNITORIO - DESCUENTO
             - CANCELA. Sin descuento da lo mismo que la version anterior. */
          SALDO = :CAPITAL +:INTERES + :GASTOS +  :PUNITORIO - :DESCUENTO - :CANCELA;

          PROP_PAGO = CAST(( CAST(( :CANCELA- :PUNITORIO - :GASTOS + :DESCUENTO) AS DOUBLE PRECISION)
             / CAST((:CAPITAL +:INTERES ) AS DOUBLE PRECISION) ) AS DOUBLE PRECISION);

          IF (:TABLA = 'CUOTAS_PERIODICAS' ) THEN
          BEGIN
                   SELECT  MAX(C.PAGO) +1
                    FROM CUOTAS_PERIODICAS C
                    WHERE C.COD_CONFIGURACION = :CODIGO
                    AND C.CUOTA = :CUOTA
                    INTO :PAGO_NUEVO;

                  INSERT INTO CUOTAS_PERIODICAS(
                  COD_CONFIGURACION           ,           CUOTA                       ,
                  PAGO                        ,
          --          COD_TALONARIO_EMISION       ,          NRO_COMPROBANTE_EMISION     ,
                  COD_TALONARIO_FACTURACION   ,
                  NRO_COMPROBANTE_FACTURACION ,           FECHA_CUOTA                 ,
                  --FECHA_EMISION               ,
                  FECHA_VENCIMIENTO           ,
                  MONTO                       ,           PUNITORIO                   ,
                  GASTOS                      ,           DESCUENTO                   ,
                  FECHA_HASTA                   ,          OBSERVACIONES)

                SELECT C.COD_CONFIGURACION, C.CUOTA, :PAGO_NUEVO ,
                       C.COD_TALONARIO_FACTURACION, C.NRO_COMPROBANTE_FACTURACION,
                       C.FECHA_CUOTA,   C.FECHA_VENCIMIENTO, cast( cast( :SALDO as DOUBLE PRECISION) / cast(:COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION),
                       0,0,0, C.FECHA_HASTA ,C.OBSERVACIONES
                FROM CUOTAS_PERIODICAS C
                WHERE C.COD_CONFIGURACION = :CODIGO
                AND C.CUOTA = :CUOTA AND C.PAGO = :PAGO;

/*
cambio seaba 8-6-2018
                -- ESTO ME PARECE QUE ESTA MAL REVIZAR

                UPDATE CUOTAS_PERIODICAS C
                SET C.MONTO =

                cast(cast((:CANCELA - :PUNITORIO - :GASTOS + :DESCUENTO * :PROP_PAGO)as DOUBLE PRECISION)/
                cast( :COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION)
                WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                AND C.PAGO = :PAGO;
*/
                UPDATE CUOTAS_PERIODICAS C
                SET C.MONTO =
                cast(cast((:CANCELA - :PUNITORIO - :GASTOS + :DESCUENTO)as DOUBLE PRECISION)/
                cast( :COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION)
                WHERE C.COD_CONFIGURACION = :CODIGO AND C.CUOTA = :CUOTA
                AND C.PAGO = :PAGO;

            --No me Gusta Esto, pero por ahora no le encuentro otra forma
                UPDATE SEMI_PAGOS_MOSTRADOR S SET S.MONTO = cast(cast((:CANCELA - :PUNITORIO - :GASTOS + :DESCUENTO)as DOUBLE PRECISION)/
                cast( :COTIZACION as DOUBLE PRECISION) as DOUBLE PRECISION)
                WHERE S.COD_SEMI_PAGOS_MOSTRADOR=:COD_SEMI_PAGOS_MOSTRADOR;

          END
          ELSE
          BEGIN
              IF (:TABLA = 'DOCUMENTOS_FONDOS') THEN
              BEGIN
                  -- FALTA AQUI HACER PARA DOC DE FONDOS
              END
              ELSE
              BEGIN

                    SELECT  MAX(C.PAGO) +1
                    FROM CUOTAS C
                    WHERE C.COD_CREDITO = :CODIGO
                    AND C.CUOTA = :CUOTA
                    INTO :PAGO_NUEVO;

                  INSERT INTO CUOTAS (
                  COD_CREDITO                   ,  CUOTA                         ,
                  PAGO                          ,  COD_CREDITO_IMPUTACION        ,
                  COD_TALONARIO_FACTURACION     ,  NRO_COMPROBANTE_FACTURACION   ,
                  FECHA_VENCIMIENTO             ,  TASA_FINANCIACION             ,
                  SALDO_ANTERIOR                ,  MONTO                         ,
                  CAPITAL                       ,  INTERES                       ,
                  PUNITORIO                     ,  GASTOS                        ,
                  DESCUENTO                     ,  OBSERVACIONES
                )

                  SELECT   COD_CREDITO,  CUOTA,
                    :PAGO_NUEVO , COD_CREDITO_IMPUTACION,
                    COD_TALONARIO_FACTURACION,  NRO_COMPROBANTE_FACTURACION,
                    FECHA_VENCIMIENTO,  TASA_FINANCIACION,
                    c.SALDO_ANTERIOR -
                      (c.CAPITAL * :PROP_PAGO) +(c.INTERES * :PROP_PAGO),
                     c.MONTO    - ( c.MONTO * :PROP_PAGO),
                     c.CAPITAL  - ( c.CAPITAL * :PROP_PAGO),
                     c.INTERES -  ( c.INTERES * :PROP_PAGO),
                    0 , 0,
                    0, C.OBSERVACIONES
                  FROM CUOTAS C
                  WHERE C.COD_CREDITO = :CODIGO AND C.CUOTA = :CUOTA
                  AND C.PAGO = :PAGO;

                IF ((:PUNITORIO > 0 OR :GASTOS >0) AND
                    (( :NRO_FAC_CUOTA IS NOT NULL) or (COALESCE( :GENERA_NOTA_CRED,0) = 1))
                   ) THEN
                BEGIN
                      UPDATE CUOTAS C
                      SET C.INTERES = c.INTERES *  :PROP_PAGO ,
                      C.PUNITORIO = 0,
                      C.CAPITAL = c.CAPITAL *  :PROP_PAGO,
                      C.MONTO = c.MONTO *  :PROP_PAGO,
                      C.GASTOS = 0
                      WHERE C.COD_CREDITO = :CODIGO
                      AND C.CUOTA = :CUOTA
                      AND C.PAGO = :PAGO;
                END
                ELSE
                BEGIN
                      UPDATE CUOTAS C
                      SET C.INTERES =  c.INTERES * :PROP_PAGO ,
                      C.PUNITORIO = :PUNITORIO ,-- c.PUNITORIO *:PROP_PUNITORIOS ,
                      C.MONTO = c.MONTO * :PROP_PAGO,
                      C.CAPITAL = c.CAPITAL * :PROP_PAGO,
                      C.GASTOS = :GASTOS -- c.GASTOS  * :PROP_PAGO
                      WHERE C.COD_CREDITO = :CODIGO
                      AND C.CUOTA = :CUOTA
                      AND C.PAGO = :PAGO;
                END

              END
          END
          COD_SEMI_PAGOS_MOSTRADOR=NULL;
        END
    END  -- fin Pago parcial

    PASO=3;
    IF (:FACTURAR = 1) THEN
    BEGIN
      SELECT NRO_COMPROBANTE_FAC
      FROM PROC_CREAR_FACT_DE_TALON_TRANS (
           :COD_TALONARIO_FC ,
           :COD_TIPO_COMPROBANTE_FC ,
           :COD_USUARIO ,
           :FECHA ,
           :COD_PROPUESTA_CUOTAS ,
           :COD_CLIENTE ,
           NULL, NULL,:COD_MONEDA_CORRIENTE, :COD_TRANSACCION, :COD_CONFIGURACION )
      INTO :NRO_COMPROBANTE_FAC;

      PUNITORIO_AUX_SAL = 0;
      GASTOS_AUX_SAL = 0;
      IF (:PUNITORIO IS NULL) THEN
      BEGIN
        PUNITORIO = 0;
      END

      IF (:GASTOS  IS NULL) THEN
      BEGIN
        GASTOS  = 0;
      END

      PUNITORIO_AUX_SAL = :PUNITORIO;
      GASTOS_AUX_SAL = :GASTOS;

      /* change fl-tarea-7099-punitorio-gastos-en-cuota: sin nota de debito, DET_COMP toma el punitorio y los gastos de cada
         cuota de SEMI_PAGOS_MOSTRADOR con tope por su CANCELA (tope en NULL). En el cobro total PUNITORIO y
         GASTOS llegaban aca sin cargar (0) y DET_COMP los recortaba a 0: no se grababan en la cuota ni salian
         en la factura. Con nota de debito se mantiene el tope de siempre. */
      IF (COALESCE(:NOTA_DEBITO, 0) <> 1) THEN
      BEGIN
        PUNITORIO_AUX_SAL = NULL;
        GASTOS_AUX_SAL = NULL;
      END



---- se paso todo lo q estaba al proc
        SELECT RESULTADO, SALIDA, CODIGO, CUOTA, PAGO
            , MONTO, CANCELA, CAPITAL, INTERES, PUNITORIO
            , GASTOS, DESCUENTO, TOTAL
            , TABLA, COTIZACION, ERROR, COD_PLAN_VENTA, COD_DETALLE, TIPO_DETALLE
            , GASTOS_AUX_SAL, PUNITORIO_AUX_SAL,ERROR
        FROM PROC_PROCESAR_PAGOS_YF_DET_COMP (:COD_TRANSACCION, :PAGRUPAR_CUOTAS
            , :COD_TALONARIO_FC, :NRO_COMPROBANTE_FAC, :COD_PROPUESTA, :COD_CAT_IVA
            , :COD_GASTO, :COD_GASTO_CUOTA, :COD_CATEGORIA_DESCUENTO, :GASTOS_AUX_SAL, :PUNITORIO_AUX_SAL
            , :DESCUENTO_EN_NC)
        INTO :RESULTADO, :SALIDA, :CODIGO, :CUOTA, :PAGO
            , :MONTO, :CANCELA, :CAPITAL, :INTERES, :PUNITORIO
            , :GASTOS, :DESCUENTO, :TOTAL
            , :TABLA, :COTIZACION, :ERROR, :COD_PLAN_VENTA, :COD_DETALLE, :TIPO_DETALLE
            , :GASTOS_AUX_SAL, :PUNITORIO_AUX_SAL, :ERROR;

        IF (:RESULTADO =0) THEN
        BEGIN
            EXCEPTION EXC_IMPUTA_PLANES_CUOTAS;
            SUSPEND;
            EXIT;
        END

    END  --fin si hay que facturar

    -- NC por descuento (ap-tarea-6768: despues de la factura, para que toda cuota con descuento tenga
    -- factura de origen; antes de los cargos, que usan NRO_COMPROBANTE_NC)
    IF (:NOTA_CREDITO = 1) THEN
    BEGIN
        SELECT NRO_COMPROBANTE_NC_SAL, COD_TALONARIO_NC_SAL, COD_TIPO_COMPROBANTE_NC_SAL, ERROR
        FROM PROC_PROCESAR_PAGOS_YF_GENNC(:COD_TRANSACCION
            ,:COD_GASTO,:COD_CATEGORIA_DESCUENTO,:COD_TALONARIO_FC,:COD_TALONARIO_NC
            ,:COD_TALONARIO_ND,:COD_TIPO_COMPROBANTE_FC,:COD_TIPO_COMPROBANTE_NC
            ,:COD_TIPO_COMPROBANTE_ND,:FECHA,:COD_CLIENTE,:COD_USUARIO,:COD_CONFIGURACION
            ,:COD_PROPUESTA_CUOTAS,:COD_MOVIMIENTO_FONDO,:COD_COBRADOR,:COD_CATEGORIA_EMISION
            ,:GENERA_NOTA_CRED,:COD_PERFIL_IMP_FACT, :COD_CAT_IVA, :COD_MOTIVO_NC
            ,IIF(:FACTURAR = 1, :COD_TALONARIO_FC, NULL), IIF(:FACTURAR = 1, :NRO_COMPROBANTE_FAC, NULL)
            ,:DESCUENTO_EN_NC)
        INTO :NRO_COMPROBANTE_NC, :COD_TALONARIO_NC, :COD_TIPO_COMPROBANTE_NC, :ERROR;
        IF (:ERROR IS NOT NULL) THEN
        BEGIN
            SUSPEND;
            EXIT;
        END
        -- sin cuotas que vayan en NC (todo el descuento quedo en la factura) no se genero NC
        IF (:NRO_COMPROBANTE_NC IS NULL) THEN
          NOTA_CREDITO = 0;
    END


    PASO=4;
    PUNITORIO_AUX_SAL = 0;
    GASTOS_AUX_SAL = 0;
    PUNITORIO_AUX_SAL = :PUNITORIO_AUX_TOT;
    GASTOS_AUX_SAL = :GASTOS_AUX_TOT;

       -- ahora actualizo los cargos
    FOR
          SELECT   CODIGO  , CUOTA  , PAGO,  FECHA_PAGO , COD_MEDIO_COBRO ,
             MONTO  , COD_PROPUESTA   , CAPITAL , INTERES ,
             PUNITORIO      ,GASTOS   , DESCUENTO  ,
             TABLA  , INTERES_MORA , COD_TALONARIO_FACTURACION ,
             NRO_COMPROBANTE_FACTURACION ,COTIZACION   ,COD_MONEDA  ,
             COD_TIPOCOMP_FACT_ASOCIADA  , COD_TRANSACCION,
             s.NRO_COMPROBANTE_EMISION, s.COD_TALONARIO_EMISION,
             S.TIPO_COMPROBANTE_EMISION, S.TOTAL, S.CANCELA,
--             CAST((s.CANCELA / (s.CAPITAL +s.INTERES + s.GASTOS +  s.PUNITORIO - s.DESCUENTO) ) AS DOUBLE PRECISION)
             CAST((
             cast(
             (s.CANCELA - S.PUNITORIO)  as DOUBLE PRECISION) /
             cast((s.CAPITAL +s.INTERES + s.GASTOS   - s.DESCUENTO)   as DOUBLE PRECISION) ) AS DOUBLE PRECISION)


          FROM SEMI_PAGOS_MOSTRADOR S
          WHERE S.SELECCION = 1
          AND S.COD_TRANSACCION = :COD_TRANSACCION
          and (s.CAPITAL +s.INTERES + s.GASTOS   - s.DESCUENTO) <> 0  --Seba 14-7-2015 para q no tenga en cuenta los ceros
          INTO :CODIGO  , :CUOTA  , :PAGO,  :FECHA_PAGO , :COD_MEDIO_COBRO ,
             :MONTO  , :COD_PROPUESTA   , :CAPITAL , :INTERES ,
             :PUNITORIO      ,:GASTOS   , :DESCUENTO  ,
             :TABLA  , :INTERES_MORA , :COD_TALONARIO_FACTURACION ,
             :NRO_COMPROBANTE_FACTURACION ,:COTIZACION   ,:COD_MONEDA  ,
             :COD_TIPOCOMP_FACT_ASOCIADA  , :COD_TRANSACCION,
             :NRO_COMPROBANTE_EMISION , :COD_TALONARIO_EMISION,
             :TIPO_COMPROBANTE_EMISION, :TOTAL, :CANCELA , :PROP_PAGO
        DO
        BEGIN
          IF (:PUNITORIO > :PUNITORIO_AUX_SAL) THEN
          BEGIN
            PUNITORIO = :PUNITORIO_AUX_SAL;
            PUNITORIO_AUX_SAL= 0;
          END
          ELSE
          BEGIN
            PUNITORIO_AUX_SAL=:PUNITORIO_AUX_SAL - :PUNITORIO;
          END
          IF (:GASTOS > :GASTOS_AUX_SAL) THEN
          BEGIN
            GASTOS = :GASTOS_AUX_SAL;
            GASTOS_AUX_SAL= 0;
          END
          ELSE
          BEGIN
            GASTOS_AUX_SAL=:GASTOS_AUX_SAL - :GASTOS;
          END

          /* change fl-tarea-7099-punitorio-gastos-en-cuota: cuota sin factura previa en un cobro sin nota de debito, el
             punitorio y los gastos del cargo son los que cubre su CANCELA (mismo tope que DET_COMP y que el
             pago parcial: primero gastos, despues punitorio). */
          IF (COALESCE(:NOTA_DEBITO, 0) <> 1 AND :NRO_COMPROBANTE_FACTURACION IS NULL) THEN
          BEGIN
            IF (:GASTOS > :CANCELA) THEN
              GASTOS = :CANCELA;
            IF (:PUNITORIO > :CANCELA - :GASTOS) THEN
              PUNITORIO = :CANCELA - :GASTOS;
          END

          PROP_PAGO =  CAST(( CAST((:CANCELA - :PUNITORIO- :GASTOS) AS DOUBLE PRECISION) /
            CAST((:CAPITAL +:INTERES + - :DESCUENTO)  AS DOUBLE PRECISION)) AS DOUBLE PRECISION);

          IF ( (:NOTA_DEBITO = 1) AND ((:GASTOS + :PUNITORIO) > 0)  ) THEN
          BEGIN
            EXECUTE PROCEDURE CARGOS_ACTUALIZAR_COMPROBANTES(:COD_COBRADOR,
              :COD_TALONARIO_ND     , :NRO_COMPROBANTE_ND  ,
              :GASTOS+ :PUNITORIO, :FECHA, 1, :COD_CATEGORIA_EMISION);
          END

          IF ((:NOTA_CREDITO = 1) AND (:DESCUENTO > 0 )) THEN
          BEGIN
            EXECUTE PROCEDURE CARGOS_ACTUALIZAR_COMPROBANTES(:COD_COBRADOR,
            :COD_TALONARIO_NC     , :NRO_COMPROBANTE_NC  ,
               :DESCUENTO *-1 ,
              :FECHA, 1, :COD_CATEGORIA_EMISION);
          END

          IF (:NRO_COMPROBANTE_EMISION IS NULL) THEN
          BEGIN
            if (:NRO_COMPROBANTE_FAC is not null) then
            begin
              EXECUTE PROCEDURE CARGOS_ACTUALIZAR_COMPROBANTES(:COD_COBRADOR,
                :COD_TALONARIO_FC     ,                :NRO_COMPROBANTE_FAC
              ,   :CANCELA - :GASTOS - :PUNITORIO
               ,  :FECHA, 1, :COD_CATEGORIA_EMISION);
            END
            ELSE
            BEGIN
              EXECUTE PROCEDURE CARGOS_ACTUALIZAR_COMPROBANTES(:COD_COBRADOR,
                :COD_TALONARIO_FACTURACION    , :NRO_COMPROBANTE_FACTURACION
              ,   :CANCELA - :GASTOS - :PUNITORIO
               ,
              :FECHA, 1, :COD_CATEGORIA_EMISION);
            END


            IF (COALESCE(:NOTA_DEBITO, 0) <> 1) THEN /* fl-tarea-7099-punitorio-gastos-en-cuota */
            BEGIN
              IF (:GASTOS > 0) THEN
              BEGIN
               if (:NRO_COMPROBANTE_FAC is not null) then
               begin
                  EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                   :COD_TALONARIO_FC ,
                    :NRO_COMPROBANTE_FAC ,      :GASTOS ,'GASTO');
               end
               else
               begin
                  EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                    :COD_TALONARIO_FACTURACION  , :NRO_COMPROBANTE_FACTURACION
                    ,  :GASTOS ,'GASTO');
               end

              END

              IF (:PUNITORIO >0 ) THEN
              BEGIN
                EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                  COALESCE( :COD_TALONARIO_FC , :COD_TALONARIO_FACTURACION) ,
                  COALESCE( :NRO_COMPROBANTE_FAC , :NRO_COMPROBANTE_FACTURACION),
                  :PUNITORIO
                  ,'PUNITORIO');
              END
            END

            IF (:NOTA_CREDITO <> 1) THEN
            BEGIN
              IF (:DESCUENTO > 0) THEN
              BEGIN
                if (:NRO_COMPROBANTE_FAC is not null) then
                begin
                  EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                   :COD_TALONARIO_FC   ,  :NRO_COMPROBANTE_FAC ,
                  :DESCUENTO *-1 ,'DESCUENTO');
                end
                else
                begin
                  EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                    :COD_TALONARIO_FACTURACION   ,
                   :NRO_COMPROBANTE_FACTURACION
                  ,:DESCUENTO *-1 ,'DESCUENTO');
                end
              END
            END
          END
          ELSE
          BEGIN
            IF (:TIPO_COMPROBANTE_EMISION = 'Factura' ) then
            begin
              EXECUTE PROCEDURE CARGOS_ACTUALIZAR_COMPROBANTES(:COD_COBRADOR,
              :COD_TALONARIO_EMISION, :NRO_COMPROBANTE_EMISION,:CANCELA
              + :DESCUENTO - :GASTOS - :PUNITORIO,
              :FECHA, 1, :COD_CATEGORIA_EMISION);
            END
            ELSE
            BEGIN
              IF (:CANCELA < :TOTAL) THEN
              BEGIN
                 SELECT
                  COALESCE(
                    (SELECT FIRST 1 COD_MOTIVO_SALIDA_CARGO
                      FROM MOTIVOS_SALIDA_CARGOS
                      WHERE TIPO_SALIDA_CARGO='Imputación' and PREDETERMINADO=1),
                    (SELECT FIRST 1 COD_MOTIVO_SALIDA_CARGO
                      FROM MOTIVOS_SALIDA_CARGOS
                      WHERE TIPO_SALIDA_CARGO='Imputación'))
                 FROM RDB$DATABASE
                 INTO :COD_MOTIVO;

                 IF (:COD_MOTIVO IS NULL) THEN
                 BEGIN
                   ERROR = 'No hay creado un motivo de salida de cargo del tipo Imputación';
                   SUSPEND;
                   EXIT;
                 END

                EXECUTE PROCEDURE ANULAR_CUPONES_EMISION(
                :COD_TALONARIO_EMISION, :NRO_COMPROBANTE_EMISION,
                :FECHA, :COD_MOTIVO);

                 EXECUTE PROCEDURE CARGOS_ACTUALIZAR_COMPROBANTES(:COD_COBRADOR,
                :COD_TALONARIO_FC , :NRO_COMPROBANTE_FAC  ,:CANCELA+ :DESCUENTO
                  -    :GASTOS - :PUNITORIO ,
                :FECHA, :COD_MOTIVO
                , :COD_CATEGORIA_EMISION);

                IF (COALESCE(:NOTA_DEBITO, 0) <> 1) THEN /* fl-tarea-7099-punitorio-gastos-en-cuota */
                BEGIN
                  IF (:GASTOS > 0) THEN
                  BEGIN

                    if (:NRO_COMPROBANTE_FAC is not null) then
                    begin
                          EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                           :COD_TALONARIO_FC  ,
                            :NRO_COMPROBANTE_FAC
                          ,               :GASTOS , 'GASTO');
                    end
                    else
                    begin
                          EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                            :COD_TALONARIO_FACTURACION , :NRO_COMPROBANTE_FACTURACION
                          ,               :GASTOS , 'GASTO');
                    end
                  END

                  IF (:PUNITORIO >0 ) THEN
                  BEGIN
                    if (:NRO_COMPROBANTE_FAC is not null) then
                    begin
                      EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                        :COD_TALONARIO_FC   ,
                        :NRO_COMPROBANTE_FAC ,(:PUNITORIO  )
                       ,'PUNITORIO');
                    end
                    else
                    begin
                      EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                       :COD_TALONARIO_FACTURACION  ,
                       :NRO_COMPROBANTE_FACTURACION ,(:PUNITORIO  )
                       ,'PUNITORIO');
                    end
                  END
                END

                IF (:NOTA_CREDITO <> 1) THEN
                BEGIN
                  IF (:DESCUENTO > 0) THEN
                  BEGIN
                     EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                     COALESCE( :COD_TALONARIO_FC , :COD_TALONARIO_FACTURACION) ,
                     COALESCE( :NRO_COMPROBANTE_FAC , :NRO_COMPROBANTE_FACTURACION)
                     ,:DESCUENTO *-1 ,'DESCUENTO');
                  END
                END

              END
              ELSE
              BEGIN
                EXECUTE PROCEDURE CARGOS_ACTUALIZAR_COMPROBANTES(:COD_COBRADOR,
                :COD_TALONARIO_EMISION, :NRO_COMPROBANTE_EMISION,:CANCELA
                + :DESCUENTO - :GASTOS - :PUNITORIO
                ,
                :FECHA, 1, :COD_CATEGORIA_EMISION);

                IF (COALESCE(:NOTA_DEBITO, 0) <> 1) THEN /* fl-tarea-7099-punitorio-gastos-en-cuota */
                BEGIN
                  IF (:GASTOS > 0) THEN
                  BEGIN
                    EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                    :COD_TALONARIO_EMISION, :NRO_COMPROBANTE_EMISION,(
                                               :GASTOS
                    ),'GASTO');
                  END
                  IF (:PUNITORIO >0 ) THEN
                  BEGIN
                    EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                    :COD_TALONARIO_EMISION, :NRO_COMPROBANTE_EMISION,
                    (:PUNITORIO )
                    ,'PUNITORIO');
                  END
                END
                IF (:NOTA_CREDITO <> 1) THEN
                BEGIN
                  IF (:DESCUENTO > 0) THEN
                  BEGIN
                    EXECUTE PROCEDURE CARGAR_RECARGOS_DESCUENTOS(
                    :COD_TALONARIO_EMISION, :NRO_COMPROBANTE_EMISION,:DESCUENTO *-1 ,'DESCUENTO');
                  END
                END
              END
            END
          end
    END -- FIN CARGOS

    PASO=2;
    FOR --Imputo el Movimiento de fondo a las cuotas
      SELECT   CODIGO  , CUOTA  , PAGO,  FECHA_PAGO , COD_MEDIO_COBRO ,
         MONTO  , COD_PROPUESTA   , CAPITAL , INTERES ,
         PUNITORIO      ,GASTOS   , DESCUENTO  ,
         TABLA  , INTERES_MORA , COD_TALONARIO_FACTURACION ,
         NRO_COMPROBANTE_FACTURACION ,COTIZACION   ,COD_MONEDA  ,
         COD_TIPOCOMP_FACT_ASOCIADA  , COD_TRANSACCION,
         S.COD_MOVIMIENTO_FONDO_SALDO, S.COD_TALONARIO_NC_SALDO, S.NRO_COMPROBANTE_NC_SALDO
      FROM SEMI_PAGOS_MOSTRADOR S
      WHERE S.SELECCION = 1
      AND S.COD_TRANSACCION = :COD_TRANSACCION
      INTO :CODIGO  , :CUOTA  , :PAGO,  :FECHA_PAGO , :COD_MEDIO_COBRO ,
         :MONTO  , :COD_PROPUESTA   , :CAPITAL , :INTERES ,
         :PUNITORIO      ,:GASTOS   , :DESCUENTO  ,
         :TABLA  , :INTERES_MORA , :COD_TALONARIO_FACTURACION ,
         :NRO_COMPROBANTE_FACTURACION ,:COTIZACION   ,:COD_MONEDA  ,
         :COD_TIPOCOMP_FACT_ASOCIADA  , :COD_TRANSACCION,
         :COD_MOVIMIENTO_FONDO_SALDO, :COD_TALONARIO_NC_SALDO, :NRO_COMPROBANTE_NC_SALDO
    DO
    BEGIN
      PASO=1;
      IF (:TABLA = 'CUOTAS_PERIODICAS') THEN
      BEGIN
        IF (:NRO_COMPROBANTE_FACTURACION IS NULL) THEN
        BEGIN
          UPDATE CUOTAS_PERIODICAS C SET
            C.COD_MOVIMIENTO_FONDO = COALESCE(:COD_MOVIMIENTO_FONDO_SALDO, :COD_MOVIMIENTO_FONDO ),
            C.FECHA_PAGO = :FECHA, C.FECHA_RENDICION = :FECHA_RENDICION,
            C.NRO_COMPROBANTE_FACTURACION = :NRO_COMPROBANTE_FAC,
            C.COD_TALONARIO_FACTURACION = :COD_TALONARIO_FC,
            C.COD_TALONARIO_IMPUTACION = COALESCE(:COD_TALONARIO_NC_SALDO, :COD_TAL_IMPUTACION),
            C.NRO_COMPROBANTE_IMPUTACION = COALESCE( :NRO_COMPROBANTE_NC_SALDO, :NRO_COMPROBANTE_IMPU)
          WHERE C.COD_CONFIGURACION = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO;
        END
        ELSE
        BEGIN
          UPDATE CUOTAS_PERIODICAS C SET
            C.COD_MOVIMIENTO_FONDO = COALESCE(:COD_MOVIMIENTO_FONDO_SALDO, :COD_MOVIMIENTO_FONDO ),
            C.FECHA_PAGO = :FECHA, C.FECHA_RENDICION = :FECHA_RENDICION,
            C.COD_TALONARIO_IMPUTACION =  COALESCE(:COD_TALONARIO_NC_SALDO, :COD_TAL_IMPUTACION),
            C.NRO_COMPROBANTE_IMPUTACION = COALESCE( :NRO_COMPROBANTE_NC_SALDO, :NRO_COMPROBANTE_IMPU)
          WHERE C.COD_CONFIGURACION = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO;
        END
      END
      ELSE IF (:TABLA = 'DOCUMENTOS_FONDOS') THEN
      BEGIN
        -- FALTA AQUI HACER PARA DOC DE FONDOS
      END
      ELSE
      BEGIN
        IF (:NRO_COMPROBANTE_FACTURACION IS NULL) THEN
        BEGIN
          UPDATE CUOTAS C SET
            C.COD_MOVIMIENTO_FONDO =  COALESCE(:COD_MOVIMIENTO_FONDO_SALDO, :COD_MOVIMIENTO_FONDO ),
            C.FECHA_PAGO = :FECHA, C.FECHA_RENDICION = :FECHA_RENDICION,
            C.NRO_COMPROBANTE_FACTURACION = :NRO_COMPROBANTE_FAC,
            C.COD_TALONARIO_FACTURACION = :COD_TALONARIO_FC ,
            C.COD_TALONARIO_IMPUTACION = COALESCE(:COD_TALONARIO_NC_SALDO, :COD_TAL_IMPUTACION),
            C.NRO_COMPROBANTE_IMPUTACION = COALESCE( :NRO_COMPROBANTE_NC_SALDO, :NRO_COMPROBANTE_IMPU)
          WHERE C.COD_CREDITO = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO;
        END
        ELSE
        BEGIN
          UPDATE CUOTAS C SET
            C.COD_MOVIMIENTO_FONDO =  COALESCE(:COD_MOVIMIENTO_FONDO_SALDO, :COD_MOVIMIENTO_FONDO ),
            C.FECHA_PAGO = :FECHA, C.FECHA_RENDICION = :FECHA_RENDICION,
            C.COD_TALONARIO_IMPUTACION = COALESCE(:COD_TALONARIO_NC_SALDO, :COD_TAL_IMPUTACION),
            C.NRO_COMPROBANTE_IMPUTACION = COALESCE( :NRO_COMPROBANTE_NC_SALDO, :NRO_COMPROBANTE_IMPU)
          WHERE C.COD_CREDITO = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO ;
        END
      END
    END

    IF (:NOTA_CREDITO = 1 ) THEN
    BEGIN
      FOR
        SELECT S.TABLA, S.CODIGO, S.CUOTA, S.PAGO, S.PUNITORIO, S.COTIZACION
        FROM SEMI_PAGOS_MOSTRADOR S
        WHERE S.SELECCION = 1
        AND S.COD_TRANSACCION = :COD_TRANSACCION
        -- ap-tarea-6768: tambien las cuotas facturadas en esta corrida cuyo descuento fue a la NC
        AND (S.NRO_COMPROBANTE_FACTURACION IS NOT NULL OR (:DESCUENTO_EN_NC = 1 AND S.DESCUENTO > 0))
        INTO  :TABLA, :CODIGO, :CUOTA, :PAGO ,:PUNITORIO, :COTIZACION
      DO
      BEGIN
        IF (:TABLA = 'CUOTAS_PERIODICAS') THEN
        BEGIN
          UPDATE CUOTAS_PERIODICAS C
          SET  C.DESCUENTO = 0
          WHERE C.COD_CONFIGURACION = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO;
        END
        ELSE IF (:TABLA = 'DOCUMENTOS_FONDOS') THEN
        BEGIN
              -- FALTA AQUI HACER PARA DOC DE FONDOS
        END
        ELSE
        BEGIN
          UPDATE CUOTAS C
          SET C.DESCUENTO = 0
          WHERE C.COD_CREDITO = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO;
        END
      END
    END
    IF (:NOTA_DEBITO = 1 ) THEN
    BEGIN
      FOR
        SELECT  S.TABLA, S.CODIGO, S.CUOTA, S.PAGO, S.PUNITORIO, S.COTIZACION
        FROM SEMI_PAGOS_MOSTRADOR S
        WHERE S.SELECCION = 1
        AND S.COD_TRANSACCION = :COD_TRANSACCION
        AND S.NRO_COMPROBANTE_FACTURACION IS NOT NULL
        INTO :TABLA, :CODIGO, :CUOTA, :PAGO ,:PUNITORIO, :COTIZACION
      DO
      BEGIN
        IF (:TABLA = 'CUOTAS_PERIODICAS') THEN
        BEGIN
          UPDATE CUOTAS_PERIODICAS C
          SET  C.GASTOS = 0, C.PUNITORIO = 0
          WHERE C.COD_CONFIGURACION = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO;
        END
        ELSE IF (:TABLA = 'DOCUMENTOS_FONDOS') THEN
        BEGIN
          -- FALTA AQUI HACER PARA DOC DE FONDOS
        END
        ELSE
        BEGIN
          UPDATE CUOTAS C
          SET  C.GASTOS = 0, C.PUNITORIO = 0
          WHERE C.COD_CREDITO  = :CODIGO
          AND C.CUOTA = :CUOTA
          AND C.PAGO = :PAGO;
        END
      END
    END
    RESULTADO = 1;

    -- Reactivacion del titular retirado que quedo al dia (change dm-ticket-69531-pagos-titulares-retirados)
    FOR
      SELECT DISTINCT S.CODIGO
      FROM SEMI_PAGOS_MOSTRADOR S
      WHERE S.SELECCION = 1
      AND S.COD_TRANSACCION = :COD_TRANSACCION
      AND S.TABLA = 'CUOTAS_PERIODICAS'
      INTO :CODIGO
    DO
    BEGIN
      EXECUTE PROCEDURE PRV_REACTIVAR_CONFIG_AL_DIA(:CODIGO, :FECHA);
    END

   IF ((:NRO_COMPROBANTE_RENDICION IS NOT NULL) AND (:COD_TALONARIO_RENDICION IS NOT NULL )) THEN
   BEGIN
     FOR
       SELECT DISTINCT 'CUOTAS', C.COD_TALONARIO_EMISION, C.NRO_COMPROBANTE_EMISION , C.COD_TALONARIO_FACTURACION , C.NRO_COMPROBANTE_FACTURACION, SUM(C.TOTAL)
       FROM CUOTAS C
       WHERE C.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
       GROUP BY C.COD_TALONARIO_EMISION, C.NRO_COMPROBANTE_EMISION , C.COD_TALONARIO_FACTURACION , C.NRO_COMPROBANTE_FACTURACION
       UNION
       SELECT DISTINCT  'CUOTAS_PERIODICAS' , C.COD_TALONARIO_EMISION, C.NRO_COMPROBANTE_EMISION ,
        C.COD_TALONARIO_FACTURACION , C.NRO_COMPROBANTE_FACTURACION, SUM(C.TOTAL)
       FROM CUOTAS_PERIODICAS C
       WHERE C.COD_MOVIMIENTO_FONDO = :COD_MOVIMIENTO_FONDO
       GROUP BY C.COD_TALONARIO_EMISION, C.NRO_COMPROBANTE_EMISION , C.COD_TALONARIO_FACTURACION ,
        C.NRO_COMPROBANTE_FACTURACION
       INTO :TABLA , :COD_TALONARIO_EMISIONR, :NRO_COMPROBANTE_EMISIONR,
        :COD_TALONARIO_FACTURACIONR ,:NRO_COMPROBANTE_FACTURACIONR   , :MONTO_REND
     DO
     BEGIN
       ORDEN_REND = 0;
       SELECT MAX(ORDEN) AS MAXIMO
       FROM DET_CTA_CTE_COBRADORES
       WHERE COD_TALONARIO=:COD_TALONARIO_RENDICION
       AND NRO_COMPROBANTE= :NRO_COMPROBANTE_RENDICION
       INTO :ORDEN_REND;

       ORDEN_REND = COALESCE ( :ORDEN_REND,0)+1;
       EXECUTE PROCEDURE ACTUALIZAR_HIST_COMPROBANTES(:TABLA, :COD_TALONARIO_RENDICION,
         :NRO_COMPROBANTE_RENDICION,              :ORDEN_REND,
         IIF( :COD_TALONARIO_EMISIONR IS NOT NULL, :COD_TALONARIO_EMISIONR , :COD_TALONARIO_FACTURACIONR),
         IIF( :COD_TALONARIO_EMISIONR IS NOT NULL, :NRO_COMPROBANTE_EMISIONR , :NRO_COMPROBANTE_FACTURACIONR),
         NULL,:MONTO_REND, :COD_MOVIMIENTO_FONDO);

     END
   END

  SUSPEND;
END^

SET TERM ; ^
