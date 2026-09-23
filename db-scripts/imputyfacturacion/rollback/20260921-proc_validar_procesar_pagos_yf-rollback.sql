-- ROLLBACK / RESPALDO -- change openspec/changes/ap-imputyfacturacion-tipo-comp-cobro-relacionado
-- RESPALDO PREVENTIVO -- este procedure quedo FUERA del alcance del change, asi que no hay ningun
-- script en aplicados/ que le corresponda. No es el rollback de nada: es el estado previo guardado
-- por si acaso, con fecha propia. Ver db-scripts/README.md, seccion "Casos que suelen confundir".
-- Cuerpo ORIGINAL de PROC_VALIDAR_PROCESAR_PAGOS_YF, extraido de HONDURAS (HON64.FDB) el 2026-09-21
-- con: isql -ch ISO8859_1 -x  (extraccion byte-exacta, sin transliterar).
--
-- Para que sirve: si el ALTER PROCEDURE del change se aplica y hay que volver atras, se ejecuta
-- ESTE script y el procedure queda exactamente como estaba antes del change.
--
-- ############################################################################
-- # ENCODING -- LEER ANTES DE EJECUTAR
-- # La base HONDURAS es ISO8859_1 y este archivo esta guardado en ISO-8859-1
-- # (latin-1), NO en UTF-8. Contiene 29 literales acentuados, de los cuales
-- # CUATRO se COMPARAN contra datos de la tabla TIPOS_COMPRO_USU_ASIG:
-- #     T.TIPO_COMPROBANTE = 'Nota de debito'   (x2, con acento en la e)
-- #     T.TIPO_COMPROBANTE = 'Nota de credito'  (x2, con acento en la e)
-- # Si se ejecuta con una conexion en charset UTF8, o si se reguarda el archivo
-- # como UTF-8, esos literales cambian de bytes, dejan de matchear y se rompe
-- # la generacion de Notas de Debito y de Credito.
-- # Ejecutar SIEMPRE con charset de conexion ISO8859_1 (o NONE), por ejemplo:
-- #     isql -user SYSDBA -password <pass> -ch ISO8859_1 -i <este archivo> <base>
-- # Los otros 25 literales acentuados son mensajes de error ('Configuracion'),
-- # solo cosmeticos.
-- ############################################################################
--
-- Terminador de sentencia: ^ (el archivo lo trae al final, como lo genera isql -x).

SET TERM ^ ;

ALTER PROCEDURE PROC_VALIDAR_PROCESAR_PAGOS_YF (COD_TRANSACCION INTEGER,
COD_GASTO INTEGER,
COD_CATEGORIA_DESCUENTO INTEGER,
COD_TALONARIO_FC_ENT INTEGER,
COD_TALONARIO_NC_ENT INTEGER,
COD_TALONARIO_ND_ENT INTEGER,
COD_TIPO_COMPROBANTE_FC_ENT INTEGER,
COD_TIPO_COMPROBANTE_NC_ENT INTEGER,
COD_TIPO_COMPROBANTE_ND_ENT INTEGER,
FECHA DATE,
COD_CLIENTE INTEGER,
COD_USUARIO INTEGER,
COD_COBRADOR_ENT INTEGER,
COD_CATEGORIA_EMISION_ENT INTEGER,
GENERA_NOTA_CRED INTEGER,
NRO_COMPROBANTE_ORI VARCHAR(15) CHARACTER SET ISO8859_1,
PCOD_PERFIL_IMPUTACION INTEGER)
RETURNS (COD_RECEPTOR INTEGER,
COD_TALONARIO_FC INTEGER,
COD_TALONARIO_NC INTEGER,
COD_TALONARIO_ND INTEGER,
COD_TIPO_COMPROBANTE_FC INTEGER,
COD_TIPO_COMPROBANTE_NC INTEGER,
COD_TIPO_COMPROBANTE_ND INTEGER,
COD_COBRADOR INTEGER,
COD_ZONA_COBRANZA INTEGER,
COD_CATEGORIA_EMISION INTEGER,
NRO_COMPROBANTE_FAC VARCHAR(15) CHARACTER SET ISO8859_1,
ERROR VARCHAR(1000) CHARACTER SET ISO8859_1,
TIPO_ERROR VARCHAR(100) CHARACTER SET ISO8859_1,
TABLA VARCHAR(50) CHARACTER SET ISO8859_1)
AS 
DECLARE VARIABLE HAY_ERROR VARCHAR(100);
  DECLARE VARIABLE CODIGO INTEGER;
  DECLARE VARIABLE COD_MEDIO_COBRO INTEGER;
  DECLARE VARIABLE COD_TIPO_AUX INTEGER;

  DECLARE VARIABLE FACTURAR INTEGER;
  DECLARE VARIABLE NOTA_DEBITO INTEGER;
  DECLARE VARIABLE NOTA_CREDITO INTEGER;

  DECLARE VARIABLE COD_CAT_IVA INTEGER;

  DECLARE VARIABLE COD_EMPRESA INTEGER;
  DECLARE VARIABLE COD_EMPRESA1 INTEGER;
  DECLARE VARIABLE CANTIDAD INTEGER;

  DECLARE VARIABLE PRENUMERADO INTEGER;

  DECLARE VARIABLE COD_GASTO_CUOTA VARCHAR(50);
  DECLARE VARIABLE COD_ARTICULO_NOTA_CREDITO VARCHAR(50);
  DECLARE VARIABLE PUNITORIO NUMERIC(18,3);
BEGIN
  IF ( (:PCOD_PERFIL_IMPUTACION IS NULL) OR (:PCOD_PERFIL_IMPUTACION < 0)) THEN
  BEGIN
      TIPO_ERROR= 'Falta Perfil';
      ERROR=      'Debe seleccionar un perfil de imputacion';
      SUSPEND;
      EXIT;
  END

  FACTURAR = NULL;
  NOTA_CREDITO = NULL;
  NOTA_DEBITO = NULL;
  ERROR = '';
  TIPO_ERROR = '';

  SELECT P.COD_ARTICULO_GASTOS_COBRANZA, P.COD_ARTICULO_NOTA_CREDITO
  FROM PERFIL_IMPUT_FACT P
  WHERE P.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
  INTO :COD_GASTO_CUOTA, :COD_ARTICULO_NOTA_CREDITO;

---Control de cuotas de la misma empresa
  SELECT MAX(S.COD_EMPRESA),MIN(S.COD_EMPRESA)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
--  AND S.NRO_COMPROBANTE_FACTURACION IS NULL NO IMPORTA SI ESTA FACTURADO O NO solo importasi se debe cobrar
  INTO :COD_EMPRESA, :COD_EMPRESA1;
  IF (:COD_EMPRESA <> :COD_EMPRESA1) THEN
  BEGIN
    TIPO_ERROR= 'Grilla Cuotas';
    ERROR=      'Se han seleccionado cuotas de diferentes empresas, para esto debe procesar';
    SUSPEND;
    EXIT;
  END

  SELECT CAST( SUBSTRING(LIST(S.CUOTA) FROM 1 FOR 100) AS VARCHAR(100))
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND S.CANCELA > S.MONTO - S.DESCUENTO + S.PUNITORIO
  INTO :HAY_ERROR;
  IF (:COD_EMPRESA <> :COD_EMPRESA1) THEN
  BEGIN
    TIPO_ERROR= 'Grilla Cuotas';
    ERROR=   'El monto a cancelar es mayor al monto menos el descuento mas el recargo de las cuotas ' || :HAY_ERROR;
    SUSPEND;
    EXIT;
  END

--control cuota sandwich
  HAY_ERROR = '';
  SELECT CAST( SUBSTRING(LIST(S.CUOTA) FROM 1 FOR 100) AS VARCHAR(100))
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
--  AND S.CANCELA <  (S.MONTO - S.DESCUENTO + S.PUNITORIO + S.GA)
  AND (S.CANCELA -  (S.MONTO - S.DESCUENTO + S.PUNITORIO + S.GASTOS)) < -0.1  --si cumple esto es pago parcial
  AND
    (
      exists (    ---varifica q no quiera pagar una cuota posterior  seba 14-7-2015
       select SS.CUOTA
       FROM SEMI_PAGOS_MOSTRADOR SS
       WHERE SS.SELECCION = 1
       AND SS.COD_TRANSACCION = :COD_TRANSACCION
       AND SS.CUOTA > S.CUOTA
       AND S.CODIGO=SS.CODIGO
      )
      OR
      exists (   ---varifica q no quiera pagar una pago posterior para la misma cuota  seba 14-7-2015
       select SS.CUOTA
       FROM SEMI_PAGOS_MOSTRADOR SS
       WHERE SS.SELECCION = 1
       AND SS.COD_TRANSACCION = :COD_TRANSACCION
       AND SS.CUOTA = S.CUOTA
       AND SS.PAGO > S.PAGO
       AND S.CODIGO=SS.CODIGO
      )
     )
  INTO :HAY_ERROR;

  IF (:HAY_ERROR <> '') THEN
  BEGIN
    TIPO_ERROR = 'Grilla Cuotas';
    ERROR =   'Las cuotas siguientes tienen cuotas anteriores sin cancelar: ' || :HAY_ERROR;
    SUSPEND;
    EXIT;
  END

  SELECT SUM(S.PUNITORIO)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  INTO :PUNITORIO;

  IF (:PUNITORIO > 0 AND :COD_GASTO IS NULL) THEN
  BEGIN
    TIPO_ERROR = 'Grilla Cuotas';
    ERROR= 'FALTA EL PARAMETRO COD_GASTO ';
    SUSPEND;
    EXIT;
  END

--busco la Cat iva del cliente
  SELECT CL.COD_CAT_IVA
  FROM CLIENTES CL
  INNER JOIN CAT_IVA C ON C.COD_CAT_IVA = CL.COD_CAT_IVA
  WHERE CL.COD_CLIENTE = :COD_CLIENTE
  INTO :COD_CAT_IVA;

--Busco Receptor
  COD_RECEPTOR = NULL;
  SELECT D.COD_RECEPTOR FROM DET_PERFIL_RECEPTOR D WHERE D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
  INTO :COD_RECEPTOR;
  IF (:COD_RECEPTOR IS NULL) THEN
  BEGIN
    SELECT FIRST 1 R.COD_RECEPTOR
    FROM RECEPTORES R
    WHERE R.COD_USUARIO = :COD_USUARIO
    INTO :COD_RECEPTOR;

    IF (:COD_RECEPTOR IS NULL) THEN
    BEGIN
        SELECT FIRST 1 R.COD_RECEPTOR
        FROM RECEPTORES R
        INTO :COD_RECEPTOR;
    END
  END

--Busco Cat Emision
  IF (:COD_CATEGORIA_EMISION_ENT IS NULL) THEN
  BEGIN
    SELECT FIRST 1 COD_CAT_PERIODO_EMISION
    FROM CAT_PERIODOS_EMISIONES CP
    INTO :COD_CATEGORIA_EMISION;
  END

  SELECT MAX(1)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND S.NRO_COMPROBANTE_FACTURACION IS NULL
  INTO :FACTURAR;  --Aca se verifica si hace falta facturar

  SELECT MAX(1)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND (( S.NRO_COMPROBANTE_FACTURACION IS NOT NULL) OR (COALESCE( :GENERA_NOTA_CRED,0) = 1))
  AND S.DESCUENTO >0
  INTO :NOTA_CREDITO; --Aca se verifica si hace falta una NC

  SELECT MAX(1)
  FROM SEMI_PAGOS_MOSTRADOR S
  WHERE S.SELECCION = 1
  AND S.COD_TRANSACCION = :COD_TRANSACCION
  AND (( S.NRO_COMPROBANTE_FACTURACION IS NOT NULL) or (COALESCE( :GENERA_NOTA_CRED,0) = 1))
  AND (S.PUNITORIO > 0 OR S.GASTOS > 0)
  INTO :NOTA_DEBITO;  --Aca se verifica si hace falta una ND

  IF (:FACTURAR = 1) THEN
  BEGIN
    IF (EXISTS( SELECT 1
      FROM SEMI_PAGOS_MOSTRADOR S
      WHERE S.SELECCION = 1
      AND S.COD_TRANSACCION = :COD_TRANSACCION
      AND S.NRO_COMPROBANTE_FACTURACION IS NULL
      AND S.TABLA = 'CUOTAS_PERIODICAS'
      AND NOT EXISTS (SELECT 1 FROM CUOTAS_PERIODICAS_SERVICIOS CS
        WHERE CS.COD_CONFIGURACION = S.CODIGO
        AND CS.IMPORTE > 0))) THEN
    BEGIN
      TIPO_ERROR= 'Configuración';
      ERROR=      'En una cuenta tipo Cuota Periodica no están configurados los servicios a facturar';
      SUSPEND;
      EXIT;
    END

    IF (:COD_TIPO_COMPROBANTE_FC_ENT IS NULL) THEN
    BEGIN
      --caso comprobante facturacion nulo
      CANTIDAD = 0;

      SELECT COUNT(*)
      FROM TIPOS_COMPRO_USU_ASIG T
      INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
        AND TM.MODULO = 'MOD_VENTAS'
      INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
        AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
      WHERE T.COD_USUARIO = :COD_USUARIO
        AND T.TIPO_COMPROBANTE = 'Factura'
        AND T.COD_EMPRESA = :COD_EMPRESA
      INTO :CANTIDAD;
      IF(:CANTIDAD > 1) THEN
      BEGIN
        SELECT FIRST 1 M.TABLA, M.CODIGO
        FROM SEMI_PAGOS_MOSTRADOR M
        WHERE m.SELECCION = 1
        AND m.COD_TRANSACCION = :COD_TRANSACCION
        AND M.COD_TIPOCOMP_FACT_ASOCIADA IS NULL
        INTO :TABLA, :CODIGO;

        COD_TIPO_AUX= NULL;
        IF (:TABLA = 'CUOTAS_PERIODICAS') THEN
        BEGIN
            SELECT CC.COD_TIPO_COMPROBANTE_FACTURA
            FROM CONFIG_CUOTAS_PERIODICAS CC
            WHERE CC.COD_CONFIGURACION = :CODIGO
            INTO :COD_TIPO_AUX;
        END
        ELSE
        BEGIN
            SELECT CC.COD_TIPO_COMPROBANTE_FACTURA
            FROM CREDITOS CC
            WHERE CC.COD_CREDITO = :CODIGO
            INTO :COD_TIPO_AUX;
        END
        IF(:COD_TIPO_AUX IS NOT NULL) THEN
        BEGIN
            CANTIDAD = 1;
        END
        ELSE
        BEGIN
          SELECT COUNT(1)
          FROM TIPOS_COMPRO_USU_ASIG TC
          INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE
            AND TM.MODULO = 'MOD_VENTAS'
          INNER JOIN DET_PERFIL_TIPOS_COMP DC ON TC.COD_TIPO_COMPROBANTE = DC.COD_TIPO_COMPROBANTE
            AND DC.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
          INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE
          INNER JOIN TALONARIOS_ACTIVOS(:FECHA) T ON T.COD_TALONARIO = TI.COD_TALONARIO
          INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
            AND TL.COD_CAT_IVA = :COD_CAT_IVA
          INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO = D.COD_TALONARIO
            AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
          WHERE TC.COD_USUARIO = :COD_USUARIO
            AND TC.TIPO_COMPROBANTE = 'Factura'
            AND TC.COD_EMPRESA = :COD_EMPRESA
          INTO :CANTIDAD;

          IF (CANTIDAD = 1) THEN
          BEGIN
            PRENUMERADO= 0;
            SELECT FIRST 1 1,  TC.COD_TIPO_COMPROBANTE, T.COD_TALONARIO, T.PRENUMERADO
            FROM TIPOS_COMPRO_USU_ASIG TC
            INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE
              AND TM.MODULO = 'MOD_VENTAS'
            INNER JOIN DET_PERFIL_TIPOS_COMP DC ON TC.COD_TIPO_COMPROBANTE = DC.COD_TIPO_COMPROBANTE
              AND DC.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
            INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE
            INNER JOIN TALONARIOS_ACTIVOS(:FECHA) T ON T.COD_TALONARIO = TI.COD_TALONARIO
            INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
              AND TL.COD_CAT_IVA = :COD_CAT_IVA
            INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO = D.COD_TALONARIO
              AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
            WHERE TC.COD_USUARIO = :COD_USUARIO
              AND TC.TIPO_COMPROBANTE = 'Factura'
              AND TC.COD_EMPRESA = :COD_EMPRESA
            INTO :CANTIDAD, :COD_TIPO_COMPROBANTE_FC, :COD_TALONARIO_FC, :PRENUMERADO;

            IF ((:PRENUMERADO = 0) AND (COALESCE( :NRO_COMPROBANTE_ORI,'') = '' )) THEN
            BEGIN
                TIPO_ERROR= 'Configuración';
                ERROR=      'El talonario es manual y no esta configurado el nro de comprobante.';
                SUSPEND;
                EXIT;
            END

          END
        END
      END


      IF (:CANTIDAD=1 ) THEN
      BEGIN
          COD_TIPO_COMPROBANTE_FC= null;

          SELECT D.COD_TIPO_COMPROBANTE
          FROM TIPOS_COMPRO_USU_ASIG T
          INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
            AND TM.MODULO = 'MOD_VENTAS'
          INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
            AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
          WHERE T.COD_USUARIO = :COD_USUARIO
            AND T.TIPO_COMPROBANTE = 'Factura'
            AND T.COD_EMPRESA = :COD_EMPRESA
            AND T.COD_TIPO_COMPROBANTE = :COD_TIPO_AUX
          INTO :COD_TIPO_COMPROBANTE_FC;

          IF (:COD_TIPO_COMPROBANTE_FC IS NULL) THEN
          BEGIN
            SELECT TC.COD_TIPO_COMPROBANTE
            FROM TIPOS_COMPRO_USU_ASIG TC
            INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE
              AND TM.MODULO = 'MOD_VENTAS'
            INNER JOIN DET_PERFIL_TIPOS_COMP DC ON TC.COD_TIPO_COMPROBANTE = DC.COD_TIPO_COMPROBANTE
              AND DC.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
            INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE
            INNER JOIN TALONARIOS_ACTIVOS(:FECHA) T ON T.COD_TALONARIO = TI.COD_TALONARIO
            INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
              AND TL.COD_CAT_IVA = :COD_CAT_IVA
            INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO = D.COD_TALONARIO
              AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
            WHERE TC.COD_USUARIO = :COD_USUARIO
              AND TC.TIPO_COMPROBANTE = 'Factura'
              AND TC.COD_EMPRESA = :COD_EMPRESA
            INTO :COD_TIPO_COMPROBANTE_FC;
          end

          CANTIDAD = 0;
          SELECT COUNT(*)
          FROM TALONARIOS_ACTIVOS(:FECHA) T
          INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
          INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
          INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
          WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
          AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_FC
          INTO :CANTIDAD;

          PRENUMERADO= 0;
          IF(:CANTIDAD = 1) THEN
          BEGIN
              SELECT T.COD_TALONARIO, T.PRENUMERADO
              FROM TALONARIOS_ACTIVOS(:FECHA) T
              INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
              INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
              INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
              WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
              AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_FC
              INTO :COD_TALONARIO_FC, :PRENUMERADO;

              IF ((:PRENUMERADO = 0) AND (COALESCE( :NRO_COMPROBANTE_ORI,'') = '' )) THEN
              BEGIN
                  TIPO_ERROR= 'Configuración';
                  ERROR=      'El talonario es manual y no esta configurado el nro de comprobante.';
                  SUSPEND;
                  EXIT;
              END
          END
      END
      ELSE
      BEGIN
        IF (:CANTIDAD = 0) THEN
        BEGIN
            TIPO_ERROR= 'Configuración';
            ERROR=      'No existe talonario o tipo de comprobante de Facturación seleccionado.';
            SUSPEND;
            EXIT;
        END
        ELSE
        BEGIN
            TIPO_ERROR= 'Configuración';
            ERROR=      'Hay mas de un talonario o tipo de comprobante de Facturación probable.';
            SUSPEND;
            EXIT;
        END
      END
    END
    ELSE
    BEGIN
      --caso comprobante facturacion No nulo
      HAY_ERROR = 0;
      SELECT MAX(1)
      FROM TIPOS_COMPRO_USU_ASIG T
      INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
        AND TM.MODULO = 'MOD_VENTAS'
      WHERE T.COD_USUARIO = :COD_USUARIO
        AND T.COD_EMPRESA = :COD_EMPRESA
        AND T.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_FC_ENT
      INTO :HAY_ERROR;
      IF(:HAY_ERROR IS NULL) THEN
      BEGIN
          HAY_ERROR = 0;
      END

      IF (:HAY_ERROR = 0) THEN
      BEGIN
          TIPO_ERROR= 'Configuración';
          ERROR=      'El tipo de comprobante no es de la empresa ';
          SUSPEND;
          EXIT;
      END

      SELECT FIRST 1 1 FROM DET_PERFIL_TIPOS_COMP D WHERE D.COD_TIPO_COMPROBANTE=:COD_TIPO_COMPROBANTE_FC_ENT
      INTO :HAY_ERROR;
      IF(:HAY_ERROR IS NULL) THEN
      BEGIN
          HAY_ERROR = 0;
      END

      IF (:HAY_ERROR = 0) THEN
      BEGIN
          TIPO_ERROR= 'Configuración';
          ERROR=      'El tipo de comprobante no pertenece al perfil seleccionado';
          SUSPEND;
          EXIT;
      END

      IF (:COD_TALONARIO_FC_ENT IS NOT NULL) THEN
      BEGIN
        HAY_ERROR = 0;

        SELECT T.COD_TALONARIO
        FROM TALONARIOS_ACTIVOS(:FECHA) T
        INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
        INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
        INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
        WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
          AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_FC_ENT
          AND T.COD_TALONARIO = :COD_TALONARIO_FC_ENT
        INTO :HAY_ERROR;

        IF(:HAY_ERROR IS NULL) THEN
        BEGIN
          HAY_ERROR = 0;
        END

        IF (:HAY_ERROR = 0  ) then
        BEGIN
            TIPO_ERROR= 'Configuración';
            ERROR=      'El talonario de comprobante no es de la empresa o el que corresponde';
            SUSPEND;
            EXIT;
        END
      END
      ELSE
      BEGIN
          CANTIDAD = 0;
          SELECT COUNT(*)
          FROM TALONARIOS_ACTIVOS(:FECHA) T
          INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
          INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
          INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
          WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
          AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_FC_ENT
          INTO :CANTIDAD;

          PRENUMERADO= 0;

          IF(:CANTIDAD = 1) THEN
          BEGIN
              SELECT T.COD_TALONARIO, T.PRENUMERADO
              FROM TALONARIOS_ACTIVOS(:FECHA) T
              INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
              INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
              INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
              WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
              AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_FC_ENT
              INTO :COD_TALONARIO_FC, :PRENUMERADO;

              IF ((:PRENUMERADO = 1) AND (COALESCE( :NRO_COMPROBANTE_ORI,'') = '' )) THEN
              BEGIN
                  TIPO_ERROR= 'Configuración';
                  ERROR=      'El talonario es manual y no esta configurado el nro de comprobante.';
                  SUSPEND;
                  EXIT;
              END
          END
      END
    END
  END
  ELSE
  BEGIN
    SELECT MAX(M.COD_TIPOCOMP_FACT_ASOCIADA)
    FROM SEMI_PAGOS_MOSTRADOR M
    WHERE M.COD_TRANSACCION = :COD_TRANSACCION
    AND M.SELECCION = 1
    INTO :COD_TIPO_COMPROBANTE_FC;
  END

    IF(:NOTA_DEBITO=1) THEN
    BEGIN
        IF (:COD_TIPO_COMPROBANTE_ND_ENT IS NULL) THEN
        BEGIN
          --caso comprobante facturacion nulo
            CANTIDAD = 0;
                SELECT COUNT(*)
                FROM TIPOS_COMPRO_USU_ASIG T
                INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
                  AND TM.MODULO = 'MOD_VENTAS'
                INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
                  AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
                WHERE T.COD_USUARIO = :COD_USUARIO
                  AND T.TIPO_COMPROBANTE = 'Nota de débito'
                  AND T.COD_EMPRESA = :COD_EMPRESA
                INTO :CANTIDAD;

                IF(:CANTIDAD=1 ) THEN
                BEGIN
                    SELECT D.COD_TIPO_COMPROBANTE
                    FROM TIPOS_COMPRO_USU_ASIG T
                    INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
                      AND TM.MODULO = 'MOD_VENTAS'
                    INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
                      AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
                    WHERE T.COD_USUARIO = :COD_USUARIO
                      AND T.TIPO_COMPROBANTE = 'Nota de débito'
                      AND T.COD_EMPRESA = :COD_EMPRESA
                    INTO :COD_TIPO_COMPROBANTE_ND  ;


                    CANTIDAD = 0;
                    SELECT COUNT(*)
                    FROM TALONARIOS_ACTIVOS(:FECHA) T
                    INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
                    INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
                    INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
                    WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
                    AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_ND
                    INTO :CANTIDAD;

                    PRENUMERADO= 0;
                    IF(:CANTIDAD = 1) THEN
                    BEGIN
                        SELECT T.COD_TALONARIO, T.PRENUMERADO
                        FROM TALONARIOS_ACTIVOS(:FECHA) T
                        INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
                        INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
                        INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
                        WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
                        AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_ND
                        INTO :COD_TALONARIO_ND, :PRENUMERADO;

                        IF ((:PRENUMERADO = 0) AND (COALESCE( :NRO_COMPROBANTE_ORI,'') = '' )) THEN
                        BEGIN
                            TIPO_ERROR= 'Configuración';
                            ERROR=      'El talonario ND es manual y no esta configurado el nro de comprobante.';
                            SUSPEND;
                            EXIT;
                        END
                    END
                    ELSE
                    BEGIN
                        IF (:CANTIDAD = 0) THEN
                        BEGIN
                            TIPO_ERROR= 'Configuración';
                            ERROR=      'No existe talonario de Nota de Debito seleccionado.';
                            SUSPEND;
                            EXIT;
                        END
                        ELSE
                        BEGIN
                            TIPO_ERROR= 'Configuración';
                            ERROR=      'Hay mas de un talonario de Nota de Debito probable.';
                            SUSPEND;
                            EXIT;
                        END
                    END
                END
                ELSE
                BEGIN
                      IF (:CANTIDAD = 0) THEN
                      BEGIN
                        TIPO_ERROR= 'Configuración';
                        ERROR=      'No existe Tipo de comprobante de Nota de Debito seleccionado.';
                        SUSPEND;
                        EXIT;
                      END
                      ELSE
                      BEGIN
                        TIPO_ERROR= 'Configuración';
                        ERROR=      'Hay mas de un Tipo de comprobante de Nota de Debito probable.';
                        SUSPEND;
                        EXIT;
                      END
                END
        END
        ELSE
        BEGIN
                HAY_ERROR = 0;
                    SELECT MAX(1)
                    FROM TIPOS_COMPRO_USU_ASIG T
                    INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
                      AND TM.MODULO = 'MOD_VENTAS'
                    INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
                    WHERE T.COD_USUARIO = :COD_USUARIO
                      AND T.COD_EMPRESA = :COD_EMPRESA
                      AND T.COD_TIPO_COMPROBANTE =:COD_TIPO_COMPROBANTE_ND_ENT
                    INTO :HAY_ERROR;
                    IF(:HAY_ERROR IS NULL) THEN
                    BEGIN
                        HAY_ERROR = 0;
                    END

                    IF (:HAY_ERROR = 0) THEN
                    BEGIN
                        TIPO_ERROR= 'Configuración';
                        ERROR=      'El tipo de comprobante ND no es de la empresa ';
                        SUSPEND;
                        EXIT;
                    END
                    COD_TIPO_COMPROBANTE_ND = :COD_TIPO_COMPROBANTE_ND_ENT;


                IF (:COD_TALONARIO_ND_ENT IS NOT NULL) THEN
                BEGIN
                    HAY_ERROR = 0;

                    SELECT T.COD_TALONARIO
                    FROM TALONARIOS_ACTIVOS(:FECHA) T
                    INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
                    INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
                    INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
                    WHERE TL.COD_CAT_IVA = :COD_CAT_IVA AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_ND_ENT
                            AND T.COD_TALONARIO = :COD_TALONARIO_ND_ENT
                    INTO :HAY_ERROR;

                    IF(:HAY_ERROR IS NULL) THEN
                    BEGIN
                      HAY_ERROR = 0;
                    END

                    IF (:HAY_ERROR = 0  ) THEN
                    BEGIN
                        TIPO_ERROR= 'Configuración';
                        ERROR=      'El talonario de comprobante no es de la empresa o el que corresponde';
                        SUSPEND;
                        EXIT;
                    END

                    COD_TALONARIO_ND=  :COD_TALONARIO_ND_ENT ;
                END
          END
    END --- fin necesita nota debito

    IF(:NOTA_CREDITO=1) THEN
    BEGIN

        if (:COD_TIPO_COMPROBANTE_NC_ENT IS NULL) THEN
        BEGIN
          --caso comprobante facturacion nulo
            CANTIDAD = 0;
                SELECT COUNT(*)
                FROM TIPOS_COMPRO_USU_ASIG T
                INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
                  AND TM.MODULO = 'MOD_VENTAS'
                INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
                  AND D.COD_PERFIL_IMP_FACT = :PCOD_PERFIL_IMPUTACION
                WHERE T.COD_USUARIO = :COD_USUARIO
                  AND T.TIPO_COMPROBANTE = 'Nota de crédito'
                  AND T.COD_EMPRESA = :COD_EMPRESA
                INTO :CANTIDAD;

                IF(:CANTIDAD=1 ) THEN
                BEGIN
                    SELECT D.COD_TIPO_COMPROBANTE
                    FROM TIPOS_COMPRO_USU_ASIG T
                    INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
                      AND TM.MODULO = 'MOD_VENTAS'
                    INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
                      AND D.COD_PERFIL_IMP_FACT= :PCOD_PERFIL_IMPUTACION
                    WHERE T.COD_USUARIO = :COD_USUARIO
                      AND T.TIPO_COMPROBANTE = 'Nota de crédito'
                      AND T.COD_EMPRESA = :COD_EMPRESA
                    INTO :COD_TIPO_COMPROBANTE_NC;


                    CANTIDAD = 0;
                    SELECT COUNT(*)
                    FROM TALONARIOS_ACTIVOS(:FECHA) T
                    INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
                    INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
                    INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
                    WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
                    AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_NC
                    INTO :CANTIDAD;

                    PRENUMERADO= 0;
                    IF(:CANTIDAD = 1) THEN
                    BEGIN
                        SELECT T.COD_TALONARIO, T.PRENUMERADO
                        FROM TALONARIOS_ACTIVOS(:FECHA) T
                        INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
                        INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
                        INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
                        WHERE TL.COD_CAT_IVA = :COD_CAT_IVA
                        AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_NC
                        INTO :COD_TALONARIO_NC, :PRENUMERADO;

                        IF ((:PRENUMERADO = 0) AND (COALESCE( :NRO_COMPROBANTE_ORI,'') = '' )) THEN
                        BEGIN
                            TIPO_ERROR= 'Configuración';
                            ERROR=      'El talonario NC es manual y no esta configurado el nro de comprobante.';
                            SUSPEND;
                            EXIT;
                        END
                    END
                    ELSE
                    BEGIN
                        IF (:CANTIDAD = 0) THEN
                        BEGIN
                            TIPO_ERROR= 'Configuración';
                            ERROR=      'No existe talonario de Nota de Credito seleccionado.';
                            SUSPEND;
                            EXIT;
                        END
                        ELSE
                        BEGIN
                            TIPO_ERROR= 'Configuración';
                            ERROR=      'Hay mas de un talonario de Nota de Credito probable.';
                            SUSPEND;
                            EXIT;
                        END
                    END
                END
                ELSE
                BEGIN
                      IF (:CANTIDAD = 0) THEN
                      BEGIN
                        TIPO_ERROR= 'Configuración';
                        ERROR=      'No existe Tipo de comprobante de Nota de Credito seleccionado.';
                        SUSPEND;
                        EXIT;
                      END
                      ELSE
                      BEGIN
                        TIPO_ERROR= 'Configuración';
                        ERROR=      'Hay mas de un Tipo de comprobante de Nota de Credito probable.';
                        SUSPEND;
                        EXIT;
                      END
                END
        END
        ELSE
        BEGIN
            HAY_ERROR = 0;
            SELECT MAX(1)
            FROM TIPOS_COMPRO_USU_ASIG T
            INNER JOIN TIPOS_COMPROBANTES_MODULOS TM ON TM.COD_TIPO_COMPROBANTE = T.COD_TIPO_COMPROBANTE
              AND TM.MODULO = 'MOD_VENTAS'
            INNER JOIN DET_PERFIL_TIPOS_COMP D ON T.COD_TIPO_COMPROBANTE = D.COD_TIPO_COMPROBANTE
            WHERE T.COD_USUARIO = :COD_USUARIO
              AND T.COD_EMPRESA = :COD_EMPRESA
              AND T.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_NC_ENT
            INTO :HAY_ERROR;
            IF(:HAY_ERROR IS NULL) THEN
            BEGIN
                HAY_ERROR = 0;
            END

            IF (:HAY_ERROR = 0) THEN
            BEGIN
                TIPO_ERROR= 'Configuración';
                ERROR=      'El tipo de comprobante NC no es de la empresa ';
                SUSPEND;
                EXIT;
            END

            COD_TIPO_COMPROBANTE_NC= :COD_TIPO_COMPROBANTE_NC_ENT;

            IF (:COD_TALONARIO_NC_ENT IS NOT NULL) THEN
            BEGIN
                HAY_ERROR = 0;

                SELECT FIRST 1 T.COD_TALONARIO
                FROM TALONARIOS_ACTIVOS(:FECHA) T
                INNER JOIN TALONARIOS_TIPOS_COMPROBANTES TI ON TI.COD_TALONARIO= T.COD_TALONARIO
                INNER JOIN TALONARIOS_ALICUOTAS TL ON TL.COD_TALONARIO = T.COD_TALONARIO
                INNER JOIN DET_PERFIL_TALONARIO D ON T.COD_TALONARIO=D.COD_TALONARIO AND D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
                WHERE TL.COD_CAT_IVA = :COD_CAT_IVA AND TI.COD_TIPO_COMPROBANTE = :COD_TIPO_COMPROBANTE_NC_ENT
                        AND T.COD_TALONARIO = :COD_TALONARIO_NC_ENT
                INTO :HAY_ERROR;

                IF(:HAY_ERROR IS NULL) THEN
                BEGIN
                  HAY_ERROR = 0;
                END

                IF (:HAY_ERROR = 0  ) THEN
                BEGIN
                    TIPO_ERROR= 'Configuración';
                    ERROR=      'El talonario de comprobante NC no es de la empresa o el que corresponde';
                    SUSPEND;
                    EXIT;
                END
                COD_TALONARIO_NC=:COD_TALONARIO_NC_ENT ;
            END
          END

          IF (:COD_ARTICULO_NOTA_CREDITO IS NULL) THEN
          BEGIN
            TIPO_ERROR= 'Configuración';
            ERROR= 'FALTA EL PARAMETRO COD_ARTICULO_NOTA_CREDITO';
            SUSPEND;
            EXIT;
          END
    END  --Fin necesta NC



  IF (:COD_COBRADOR_ENT IS NULL) THEN
  BEGIN
        /*SELECT D.COD_COBRADOR
        FROM DET_PERFIL_COBRADORES D
        WHERE D.COD_PERFIL_IMP_FACT=:PCOD_PERFIL_IMPUTACION
        INTO :COD_COBRADOR;*/

        COD_MEDIO_COBRO = NULL;

        SELECT MAX(S.COD_MEDIO_COBRO)
        FROM SEMI_PAGOS_MOSTRADOR S
        WHERE S.SELECCION = 1
        AND S.COD_TRANSACCION = :COD_TRANSACCION
        AND S.COD_MEDIO_COBRO IS NOT NULL
        INTO :COD_MEDIO_COBRO ;

        IF(:COD_MEDIO_COBRO IS NOT NULL) THEN
        BEGIN
            SELECT Z.COD_ZONA_COBRANZA,
            COALESCE(M.COD_COBRADOR_ASIGNADO,Z.COD_COBRADOR) AS COD_COBRADOR
            FROM MEDIOS_COBROS   M
            INNER JOIN ZONA_COBRANZA Z ON M.COD_ZONA_COBRANZA=Z.COD_ZONA_COBRANZA
            WHERE COD_MEDIO_COBRO=:COD_MEDIO_COBRO
            INTO :COD_ZONA_COBRANZA , :COD_COBRADOR;
        END
        ELSE
        BEGIN
            TIPO_ERROR= 'Configuración';
            ERROR=      'Falta Seleccionar la zona y cobrador';
            SUSPEND;
            EXIT;
        END
  END

  IF ((:COD_TALONARIO_FC_ENT IS NOT NULL) OR (:COD_TALONARIO_FC_ENT >0)) THEN
  BEGIN
    COD_TALONARIO_FC = :COD_TALONARIO_FC_ENT;
  END

  IF((:COD_TIPO_COMPROBANTE_FC_ENT IS NOT NULL) OR (:COD_TIPO_COMPROBANTE_FC_ENT >0)) THEN
  BEGIN
    COD_TIPO_COMPROBANTE_FC = :COD_TIPO_COMPROBANTE_FC_ENT;
  END

  IF((:COD_COBRADOR_ENT IS NOT NULL) OR (:COD_COBRADOR_ENT > 0)) THEN
  BEGIN
   COD_COBRADOR = :COD_COBRADOR_ENT;
  END

  SUSPEND;
END ^

SET TERM ; ^
