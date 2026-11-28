-- Change: apt-tarea-7016-isr-contratos-cedidos | Task: 2.1 | Base: tepic-prod | Modo: firebird-clientes | Aplicado: 2026-11-27
/*
  Change: apt-tarea-7016-isr-contratos-cedidos | Tarea JKmate #7016 | Ticket JKmate #72215
  Base destino: tepic-prod (excepcion trabajo-en-tepic-prod). 1 sentencia: CREATE OR ALTER PROCEDURE
  PROC_CONSULTA_ISR_TEPIC. Requiere ok del desarrollador.
  Parte de aplicados/20261127-apt-tarea-7014-isr-articulo-y-agrupacion-01-sp.sql (version vigente,
  cambio r; largo del cuerpo 30.454 = RDB$PROCEDURE_SOURCE en tepic-prod el 2026-11-27).
  Cambio s (tarea 7016): contratos cedidos en JakeMate (ultimo tramite de HIST_CONTRATOS_CLIENTES con
  motivo ES_TRANFERENCIA_CONTRATO = 1 y fecha <= FECHA_HASTA): CESION = nombre del nuevo titular
  (ORDEN 1), ESTATUS_PRODUCTOS_CESION = estatus de otorgamiento actual + fecha de otorgamiento,
  ESTATUS_OTORGAMIENTO = 'Otorgado'. Las cesiones de Intelisis no cambian.
  Misma firma y mismas columnas: solo cambian CESION, ESTATUS_PRODUCTOS_CESION y ESTATUS_OTORGAMIENTO
  de los contratos cedidos en JakeMate.
  Inverso: rollback/apt-tarea-7016-isr-contratos-cedidos-01-sp-rollback.sql.
  Ejecucion por MCP: enviar el CREATE OR ALTER PROCEDURE ... END sin SET TERM.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_CONSULTA_ISR_TEPIC (
  FECHA_HASTA DATE,
  FECHA_CORTE DATE
)
RETURNS (
  CONTRATO                   VARCHAR(20),
  CESION                     VARCHAR(50),
  ESTATUS_PRODUCTOS_CESION   VARCHAR(50),
  FACTURA_CFDI               VARCHAR(100),
  TIPO_CONTRATO              VARCHAR(1000),
  CATEGORIA                  VARCHAR(1000),
  FECHA_DE_VENTA             DATE,
  CLIENTE                    VARCHAR(100),
  NOMBRE_DEL_CLIENTE         VARCHAR(100),
  PLAZO                      VARCHAR(20),
  TIPO_CLIENTE               VARCHAR(50),
  ESTATUS                    VARCHAR(50),
  FECHACANCELACION           DATE,
  ULT_FECHA_DE_VENC_PAGA     DATE,
  FECHA_DE_VENCI_ULT_PAGARE  DATE,
  FECHA_ULTIMO_ABONO         DATE,
  PRECIO_DE_VENTA_SIN_IVA    DOUBLE PRECISION,
  IVA                        DOUBLE PRECISION,
  TOTAL_DEL_PRODUCTO         DOUBLE PRECISION,
  SALDO_TOTAL                DOUBLE PRECISION,
  PERIODO_PAGO               VARCHAR(30),
  ANTIGUEDAD_DE_DIAS         INTEGER,
  ESTATUS_OTORGAMIENTO       VARCHAR(50),
  ESTATUS_OTORGAMIENTO2      VARCHAR(50),
  FECHA_DE_OTORGAMIENTO      DATE,
  SUCURSAL                   VARCHAR(50),
  RUTA                       VARCHAR(50),
  FORMAPAGOTIPO              VARCHAR(50),
  ABONOS_SIN_IVA_ANT         DOUBLE PRECISION,
  IVA_ANT                    DOUBLE PRECISION,
  ABONOS_TOTAL_ANT           DOUBLE PRECISION,
  ABONOS_SIN_IVA_ANIO_ACT    DOUBLE PRECISION,
  IVA_ANIO_ACT               DOUBLE PRECISION,
  ABONOS_TOTAL_ANIO_ACT      DOUBLE PRECISION,
  BONIFICACIONES_ANIO_ANT    DOUBLE PRECISION,
  BONIFICACIONES_ANIO_ACT    DOUBLE PRECISION,
  DEVOLUCIONCONTRATOSINIVA   DOUBLE PRECISION,
  DEVOLUCIONCONTRATOIVA      DOUBLE PRECISION,
  IMPORTECANCELACIONSINIVA   DOUBLE PRECISION,
  IMPORTECANCELACIONIVA      DOUBLE PRECISION,
  COD_CONTRATO               INTEGER,
  FECHA_BAJA                 DATE,
  ESTADO                     VARCHAR(50),
  FECHA                      DATE,
  COD_CREDITO                INTEGER,
  NRO_COMPROBANTE            VARCHAR(15),
  COD_TALONARIO              INTEGER,
  NETO                       DOUBLE PRECISION,
  EXENTO                     DOUBLE PRECISION,
  COD_CLIENTE                INTEGER,
  PRIMER_FECHA_VENCIMIENTO   DATE,
  COD_PROPUESTA              INTEGER,
  PROPUESTA                  INTEGER,
  MOV                        CHAR(20),
  MOVID                      VARCHAR(20)
)
AS
/*
  Nombre: PROC_CONSULTA_ISR_TEPIC
  Descripcion: Reporte de ISR por contrato (una fila por contrato con credito) al FECHA_HASTA, con
               abonos del periodo anterior (hasta FECHA_CORTE) y del actual. Reemplaza a
               PROC_COBROS_ACT. Copia de la copia validada v10 del cruce ISR
               (apt-isr-intelsis-cruce-importes), igual al Excel de Intelisis al 31/12/2025.
               Reglas de ventas migradas (< 01/01/2026): a) sin Factura JDSJ 1022; b) sin contado
               (PLAZO 0 y <= 3 cuotas; desde el cambio p, para todas las ventas); c) 1013 excluida salvo 5 propuestas; d) 8 propuestas
               omitidas por Intelisis; e) cancelacion/devolucion de MIG_VENTA /10000 por articulo;
               q) fecha de baja/cancelacion de la ultima cancelacion CONCLUIDO del articulo;
               r) para todas las ventas: TIPO_CONTRATO = articulos del comprobante del contrato y
               CATEGORIA = sus agrupaciones (ARTICULOS -> SUBGRUPOS -> AGRUPACIONES), como Intelisis;
               f/g) abonos = lo cobrado en Intelisis (ISR_ABONOS_MIG) por fecha del movimiento;
               h) bonificaciones = Notas Credito de Intelisis; i) saldo al corte; k) CFDI del
               modulo VTAS; m) CFDI de la venta del articulo del contrato (ATAU-5000 de JK =
               ATAU-4820 de Intelisis); n) 4 contratos de contado de $1 sin credito, productos de
               propuestas financiadas (129644, 129819, 134083, 137194), con saldo 0. Para todas las ventas: j/l) resta los ajustes de ISR_AJUSTES del
               ejercicio de FECHA_HASTA.
               s) cesiones de JakeMate (ultimo tramite con motivo de transferencia hasta FECHA_HASTA):
               CESION = nuevo titular, ESTATUS_PRODUCTOS_CESION = estatus de otorgamiento actual +
               fecha de otorgamiento, ESTATUS_OTORGAMIENTO = 'Otorgado'.
               Pendiente: descontar los ajustes de SALDO_TOTAL de E en los abonos de E+1.
  Ultima modificacion: 2026-11-27 (apt-tarea-7016-isr-contratos-cedidos)
*/
DECLARE VARIABLE COD_SUCURSAL INTEGER;
  DECLARE VARIABLE FECHA_DESDE_CONT DATE ;
  DECLARE VARIABLE FECHA_HASTA_CONT DATE ;
  DECLARE VARIABLE COD_CONDICION_VENTA INTEGER;
  DECLARE VARIABLE FECHA_CUOTA_1 DATE;
  DECLARE VARIABLE FECHA_CUOTA_2 DATE;
  DECLARE VARIABLE CANT_DIAS_PER_PAGO INTEGER;
  DECLARE VARIABLE FECHA_DESDE_ANT DATE ;
  DECLARE VARIABLE FECHA_HASTA_ANT DATE ;
  DECLARE VARIABLE FECHA_DESDE_ACT DATE ;
  DECLARE VARIABLE FECHA_HASTA_ACT DATE ;
  DECLARE VARIABLE COEF_IVA DOUBLE PRECISION ;
  DECLARE VARIABLE CANT_CUOTAS INTEGER; -- contado en ventas migradas (grupo B1)
  DECLARE VARIABLE ARTICULO_CONTRATO VARCHAR(50); -- articulo del contrato para cancelacion/devolucion migradas
  DECLARE VARIABLE AJ_SALDO DOUBLE PRECISION; -- ajustes del ejercicio (ISR_AJUSTES)
  DECLARE VARIABLE AJ_CANC_SIN_IVA DOUBLE PRECISION;
  DECLARE VARIABLE AJ_CANC_IVA DOUBLE PRECISION;
  DECLARE VARIABLE AJ_DEV_SIN_IVA DOUBLE PRECISION;
  DECLARE VARIABLE AJ_DEV_IVA DOUBLE PRECISION;
  DECLARE VARIABLE AJ_AB_ANT DOUBLE PRECISION; -- ajustes de abonos, IVA, precio y bonificaciones
  DECLARE VARIABLE AJ_AB_SI_ANT DOUBLE PRECISION;
  DECLARE VARIABLE AJ_IVA_ANT DOUBLE PRECISION;
  DECLARE VARIABLE AJ_AB_ACT DOUBLE PRECISION;
  DECLARE VARIABLE AJ_AB_SI_ACT DOUBLE PRECISION;
  DECLARE VARIABLE AJ_IVA_ACT DOUBLE PRECISION;
  DECLARE VARIABLE AJ_BON_ANT DOUBLE PRECISION;
  DECLARE VARIABLE AJ_BON_ACT DOUBLE PRECISION;
  DECLARE VARIABLE AJ_PRECIO DOUBLE PRECISION;
  DECLARE VARIABLE AJ_IVA DOUBLE PRECISION;
  DECLARE VARIABLE AJ_TOTAL DOUBLE PRECISION;
  DECLARE VARIABLE BAJA_CONTRATO DATE; -- cambio o
  DECLARE VARIABLE PRIMER_SERVICIO DATE; -- cambio o
  DECLARE VARIABLE BAJA_MIG DATE; -- cambio q
  DECLARE VARIABLE COD_CAMBIO_CESION INTEGER; -- cambio s
BEGIN
  FECHA_DESDE_ANT ='01/01/1900' ;
  FECHA_HASTA_ANT = :FECHA_CORTE;
  FECHA_DESDE_ACT = :FECHA_CORTE+1;
  FECHA_HASTA_ACT = :FECHA_HASTA;-- cast( '12/31/' ||EXTRACT(YEAR FROM :FECHA_HASTA)     AS DATE);
  FECHA_DESDE_CONT = '01/01/2021';
  FECHA_HASTA_CONT = :FECHA_HASTA;

  FOR
    SELECT P.COD_PROPUESTA, P.LEGAJO, C.COD_CONTRATO, C.FECHA_BAJA, E.ESTADO ,
    C.FECHA, c.COD_CONDICION_VENTA    , c.FECHA_BAJA  , -- cambio r: sin tT.NOMBRE / t.NOMBRE
    C.COD_SUCURSAL      , c.COD_TALONARIO, c.NRO_COMPROBANTE ,
    (SELECT E.DESCRIPCION FROM ESTADOS_OTORGAMIENTOS E WHERE  E.COD_ESTADO_OTORGAMIENTO = C.COD_ESTADO_OTORGAMIENTO)
    FROM CONTRATOS C
    INNER JOIN TIPOS_CONTRATOS T ON T.COD_TIPO_CONTRATO = C.COD_TIPO_CONTRATO
    INNER JOIN PROPUESTA P ON P.COD_PROPUESTA = C.COD_PROPUESTA
    inner join TIPOS_PROPUESTAS tt on tt.COD_TIPO_PROPUESTA  = p.COD_TIPO_PROPUESTA
    INNER JOIN ESTADOS_CONTRATOS E ON E.COD_ESTADO_CONTRATO = C.COD_ESTADO_CONTRATO
    WHERE           (TT.COD_TIPO_PROPUESTA <> 1013
         OR (C.COD_PROPUESTA IN (121641, 122710, 122913, 124303, 126413) AND C.FECHA < '01/01/2026')) -- 1013 incluidas en Intelisis con ISR pagado (contabilidad)
    AND NOT (C.COD_PROPUESTA IN (94493, 95277, 95504, 99451, 104314, 107243, 115412, 116913) AND C.FECHA < '01/01/2026') -- omitidas por Intelisis, ya informadas sin ellas (contabilidad)
    AND c.FECHA BETWEEN :FECHA_DESDE_CONT AND :FECHA_HASTA_CONT
    AND TT.COD_TIPO_PROPUESTA <> 1016 -- PREGUNTAR SI LAS DE CESION DE DERECHO ENTRAN
    AND NOT (TT.COD_TIPO_PROPUESTA = 1022 AND C.FECHA < '01/01/2026') -- Factura JDSJ migrada no viene de Intelisis (grupo A)
    INTO :COD_PROPUESTA, :PROPUESTA, :COD_CONTRATO, :FECHA_BAJA, :ESTADO ,
    :FECHA, :COD_CONDICION_VENTA,:FECHACANCELACION ,
     :COD_SUCURSAL, :COD_TALONARIO, :NRO_COMPROBANTE, :ESTATUS_OTORGAMIENTO
  DO
  BEGIN
    FECHA_DE_VENTA = NULL;
    FECHA_DE_OTORGAMIENTO = NULL;
    MOV = NULL;
    MOVID = NULL;
    IMPORTECANCELACIONSINIVA = NULL;
    IMPORTECANCELACIONIVA = NULL;
    DEVOLUCIONCONTRATOSINIVA = NULL;
    DEVOLUCIONCONTRATOIVA = NULL;
    CESION = NULL;
    ESTATUS_PRODUCTOS_CESION = NULL;
    FACTURA_CFDI = NULL;

    /* cambio r (tarea 7014): como el Excel de Intelisis, TIPO_CONTRATO = articulos del comprobante
       del contrato (DET_COMPROBANTES, distintos, ordenados por codigo, separados por ', ') y
       CATEGORIA = agrupaciones de esos articulos (ARTICULOS -> SUBGRUPOS -> AGRUPACIONES), sin
       repetir, en el orden del primer articulo de cada una. Antes: nombre del tipo de propuesta y
       del tipo de contrato (en migradas, CATEGORIA = MIG_CONTRATO.VICSFTIPOCLIENTE). */
    TIPO_CONTRATO = NULL;
    CATEGORIA = NULL;

    SELECT CAST(LEFT(LIST(X.COD_ARTICULO, ', '), 1000) AS VARCHAR(1000))
    FROM (SELECT DISTINCT D.COD_ARTICULO
          FROM DET_COMPROBANTES D
          WHERE D.COD_TALONARIO = :COD_TALONARIO AND D.NRO_COMPROBANTE = :NRO_COMPROBANTE
            AND D.COD_ARTICULO IS NOT NULL
          ORDER BY D.COD_ARTICULO) X
    INTO :TIPO_CONTRATO;

    SELECT CAST(LEFT(LIST(X.DESCRIPCION, ', '), 1000) AS VARCHAR(1000))
    FROM (SELECT AG.DESCRIPCION, MIN(D.COD_ARTICULO) PRIMER_ARTICULO
          FROM DET_COMPROBANTES D
          INNER JOIN ARTICULOS A ON A.COD_ARTICULO = D.COD_ARTICULO
          INNER JOIN SUBGRUPOS S ON S.COD_SUBGRUPO = A.COD_SUBGRUPO
          INNER JOIN AGRUPACIONES AG ON AG.COD_AGRUPACION = S.COD_AGRUPACION
          WHERE D.COD_TALONARIO = :COD_TALONARIO AND D.NRO_COMPROBANTE = :NRO_COMPROBANTE
          GROUP BY AG.DESCRIPCION
          ORDER BY 2) X
    INTO :CATEGORIA;

    SELECT FIRST 1 MC.MOV, MC.MOVID
    FROM MIG_CONTRATO MC
    WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
    INTO :MOV, :MOVID;

    IF (:FECHA < '01/01/2026') THEN
    BEGIN
      -- Estos datos los busco directamente en las tablas originales del sistema anterior

      ARTICULO_CONTRATO = NULL;
      SELECT FIRST 1 D.COD_ARTICULO
      FROM DET_COMPROBANTES D
      WHERE D.COD_TALONARIO = :COD_TALONARIO AND D.NRO_COMPROBANTE = :NRO_COMPROBANTE
      INTO :ARTICULO_CONTRATO;

      /* cambio q (tarea 7008): fecha de baja/cancelacion por articulo del contrato, misma regla que los
         importes del cambio e: solo cancelaciones CONCLUIDO, articulo exacto y, si no hay, mismo prefijo
         de 5 sin otro contrato de la propuesta con ese articulo exacto. Varias: la ultima. Sin ninguna
         queda CONTRATOS.FECHA_BAJA (valor del cursor). Antes era la primera cancelacion de la propuesta,
         de cualquier articulo y estatus, y se copiaba a todos sus contratos (ej. propuesta 98128). */
      BAJA_MIG = NULL;
      SELECT MAX(CAST(MV.FECHAEMISION AS DATE))
      FROM MIG_CONTRATO MC
      INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
        AND MV.ESTATUS = 'CONCLUIDO'
        AND MV.VVICSFCONTRATODARTICULO = :ARTICULO_CONTRATO
      INTO :BAJA_MIG;

      IF (:BAJA_MIG IS NULL) THEN
        SELECT MAX(CAST(MV.FECHAEMISION AS DATE))
        FROM MIG_CONTRATO MC
        INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
        WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
          AND MV.ESTATUS = 'CONCLUIDO'
          AND LEFT(MV.VVICSFCONTRATODARTICULO, 5) = LEFT(:ARTICULO_CONTRATO, 5)
          AND NOT EXISTS (SELECT 1 FROM CONTRATOS C2
                          INNER JOIN DET_COMPROBANTES D2 ON D2.COD_TALONARIO = C2.COD_TALONARIO AND D2.NRO_COMPROBANTE = C2.NRO_COMPROBANTE
                          WHERE C2.COD_PROPUESTA = :COD_PROPUESTA AND C2.COD_CONTRATO <> :COD_CONTRATO
                          AND D2.COD_ARTICULO = MV.VVICSFCONTRATODARTICULO)
        INTO :BAJA_MIG;

      IF (:BAJA_MIG IS NOT NULL) THEN
      BEGIN
        FECHA_BAJA = :BAJA_MIG;
        FECHACANCELACION = :BAJA_MIG;
      END

      /* cambio e: importes de cancelacion y devolucion por articulo del contrato.
         ATENCION: los importes de MIG_VENTA (IMPORTE, IMPUESTOS, SALDO, PRECIOTOTAL, etc.) se migraron de
         Intelisis inflados x10.000 (diezmilesimos: 350749000.0000 = $35.074,90). Se dejan asi en la tabla
         (decision 2026-11-20) y se dividen por 10000 al leerlos, como ya hacen MIG_CUOTAS_PERIODICAS,
         MIG_CUOTAS_3, MIG_COMISIONES_TEPIC y JKMT_DAR_DESCU_X_CUOTA_PER. */

      SELECT SUM(MV.IMPORTE) / 10000, SUM(MV.IMPUESTOS) / 10000
      FROM MIG_CONTRATO MC
      INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
        AND MV.ESTATUS = 'CONCLUIDO'
        AND MV.VVICSFCONTRATODARTICULO = :ARTICULO_CONTRATO
      INTO :IMPORTECANCELACIONSINIVA, :IMPORTECANCELACIONIVA;

      IF (:IMPORTECANCELACIONSINIVA IS NULL AND :IMPORTECANCELACIONIVA IS NULL) THEN
        SELECT SUM(MV.IMPORTE) / 10000, SUM(MV.IMPUESTOS) / 10000
        FROM MIG_CONTRATO MC
        INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
        WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
          AND MV.ESTATUS = 'CONCLUIDO'
          AND LEFT(MV.VVICSFCONTRATODARTICULO, 5) = LEFT(:ARTICULO_CONTRATO, 5)
          AND NOT EXISTS (SELECT 1 FROM CONTRATOS C2
                          INNER JOIN DET_COMPROBANTES D2 ON D2.COD_TALONARIO = C2.COD_TALONARIO AND D2.NRO_COMPROBANTE = C2.NRO_COMPROBANTE
                          WHERE C2.COD_PROPUESTA = :COD_PROPUESTA AND C2.COD_CONTRATO <> :COD_CONTRATO
                          AND D2.COD_ARTICULO = MV.VVICSFCONTRATODARTICULO)
        INTO :IMPORTECANCELACIONSINIVA, :IMPORTECANCELACIONIVA;

      SELECT SUM(MV.IMPORTE) / 10000, SUM(MV.IMPUESTOS) / 10000
      FROM MIG_CONTRATO MC
      INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Devolucion Contrato')
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
        AND MV.ESTATUS = 'CONCLUIDO'
        AND MV.VVICSFCONTRATODARTICULO = :ARTICULO_CONTRATO
      INTO :DEVOLUCIONCONTRATOSINIVA, :DEVOLUCIONCONTRATOIVA;

      IF (:DEVOLUCIONCONTRATOSINIVA IS NULL AND :DEVOLUCIONCONTRATOIVA IS NULL) THEN
        SELECT SUM(MV.IMPORTE) / 10000, SUM(MV.IMPUESTOS) / 10000
        FROM MIG_CONTRATO MC
        INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Devolucion Contrato')
        WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
          AND MV.ESTATUS = 'CONCLUIDO'
          AND LEFT(MV.VVICSFCONTRATODARTICULO, 5) = LEFT(:ARTICULO_CONTRATO, 5)
          AND NOT EXISTS (SELECT 1 FROM CONTRATOS C2
                          INNER JOIN DET_COMPROBANTES D2 ON D2.COD_TALONARIO = C2.COD_TALONARIO AND D2.NRO_COMPROBANTE = C2.NRO_COMPROBANTE
                          WHERE C2.COD_PROPUESTA = :COD_PROPUESTA AND C2.COD_CONTRATO <> :COD_CONTRATO
                          AND D2.COD_ARTICULO = MV.VVICSFCONTRATODARTICULO)
        INTO :DEVOLUCIONCONTRATOSINIVA, :DEVOLUCIONCONTRATOIVA;

      SELECT FIRST 1 MD.CONTRATO, S.ESTATUS
      FROM MIG_CONTRATO MC
      INNER JOIN MIG_CONTRATO MD ON MD.ID = MC.IDCONTRATOCD
      LEFT OUTER JOIN MIG_VICSFCONTRATOD S ON S.ID = MD.ID
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
      INTO :CESION, :ESTATUS_PRODUCTOS_CESION;
      
      SELECT FIRST 1 C.UUID, MV.FECHAEMISION
      FROM MIG_CONTRATO MC
      INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Financiamiento')
        AND MV.VVICSFCONTRATODARTICULO = IIF(:ARTICULO_CONTRATO = 'ATAU-5000', 'ATAU-4820', :ARTICULO_CONTRATO) -- cambio m
      INNER JOIN MIG_CFD C ON C.MODULOID = MV.ID AND C.MODULO = 'VTAS' -- cambio k
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
      INTO :FACTURA_CFDI, :FECHA_DE_VENTA;

      SELECT FIRST 1 MD.FECHACAMBIO
      FROM MIG_VICSFCONTROLDEVENGADOS MD
      INNER JOIN MIG_CONTRATO MC ON MC.ID = MD.CONTRATOID
      INNER JOIN CONTRATOS C ON C.COD_PROPUESTA = MC.COD_PROPUESTA
      INNER JOIN DET_COMPROBANTES D ON D.COD_TALONARIO = C.COD_TALONARIO AND D.NRO_COMPROBANTE = C.NRO_COMPROBANTE AND LEFT(D.COD_ARTICULO, 5) = LEFT(MD.ARTICULO, 5)
      WHERE C.COD_CONTRATO = :COD_CONTRATO
      AND MD.ACCION = 'Devengado'
      INTO :FECHA_DE_OTORGAMIENTO;
    END
    ELSE
    BEGIN
      SELECT CO.TOTAL - CO.IVA, CO.IVA
      FROM CONTRATOS C
      INNER JOIN COMPROBANTES CO ON CO.COD_TALONARIO = C.COD_TALONARIO_NC_BAJA AND CO.NRO_COMPROBANTE = C.NRO_COMPROBANTE_NC_BAJA
      WHERE C.COD_CONTRATO = :COD_CONTRATO
      INTO :IMPORTECANCELACIONSINIVA, :IMPORTECANCELACIONIVA;

      SELECT CO.TOTAL - CO.IVA, CO.IVA
      FROM CONTRATOS C
      INNER JOIN COMPROBANTES CO ON CO.COD_TALONARIO = C.COD_TALONARIO_NC_DEV AND CO.NRO_COMPROBANTE = C.NRO_COMPROBANTE_NC_DEV
      WHERE C.COD_CONTRATO = :COD_CONTRATO
      INTO :DEVOLUCIONCONTRATOSINIVA, :DEVOLUCIONCONTRATOIVA;
    END

    IMPORTECANCELACIONSINIVA = COALESCE(:IMPORTECANCELACIONSINIVA, 0);
    IMPORTECANCELACIONIVA = COALESCE(:IMPORTECANCELACIONIVA, 0);
    DEVOLUCIONCONTRATOSINIVA = COALESCE(:DEVOLUCIONCONTRATOSINIVA, 0);
    DEVOLUCIONCONTRATOIVA = COALESCE(:DEVOLUCIONCONTRATOIVA, 0);

    CONTRATO = :COD_CONTRATO;
    COD_CREDITO= NULL;

    SELECT C.COD_CREDITO
    FROM PROC_CREDITO_DE_CONTRATO(:COD_CONTRATO) C
    INTO :COD_CREDITO ;


    IF (   :COD_CREDITO IS NOT NULL
        OR :COD_CONTRATO IN (129644, 129819, 134083, 137194)) THEN -- cambio n: productos de $1 sin credito que Intelisis informa
    BEGIN
      NETO = 0;
      TOTAL_DEL_PRODUCTO= 0;
      IVA = 0;
      EXENTO= 0;
      COD_CLIENTE = null;

      SELECT c.COD_CLIENTE, COALESCE(:FECHA_DE_VENTA, C.FECHA), COALESCE(:FACTURA_CFDI,
        (SELECT FIRST 1 CC.UUID FROM COMPROBANTES_ADIC_FE_MEXICO CC WHERE CC.COD_TALONARIO = C.COD_TALONARIO AND CC.NRO_COMPROBANTE= C.NRO_COMPROBANTE)),
        C.NETO - C.DESCUENTO_NETO + C.RECARGO_NETO, C.TOTAL, C.IVA,
      C.NO_GRAVADO + C.EXENTO + C.RECARGO_NO_GRAVADO + C.RECARGO_EXENTO- C.DESCUENTO_NO_GRAVADO- C.DESCUENTO_EXENTO
      FROM COMPROBANTES C
      WHERE C.COD_TALONARIO = :COD_TALONARIO AND C.NRO_COMPROBANTE = :NRO_COMPROBANTE
      INTO :COD_CLIENTE, :FECHA_DE_VENTA, :FACTURA_CFDI, :NETO, :TOTAL_DEL_PRODUCTO, :IVA , :EXENTO;

      NETO = COALESCE (:NETO,0);
      TOTAL_DEL_PRODUCTO= COALESCE (:TOTAL_DEL_PRODUCTO,0);
      IVA = COALESCE (:IVA,0);
      EXENTO= COALESCE (:EXENTO,0);

      PRECIO_DE_VENTA_SIN_IVA= :NETO + :EXENTO;

      IF (:TOTAL_DEL_PRODUCTO >0 ) THEN
      BEGIN
        COEF_IVA  = CAST(CAST(:IVA  AS DOUBLE PRECISION )/ CAST(:TOTAL_DEL_PRODUCTO AS DOUBLE PRECISION ) AS DOUBLE PRECISION );
      END
      ELSE
      BEGIN
        COEF_IVA= 0;
      END

      cliente = null;
      NOMBRE_DEL_CLIENTE= null;


      select cl.NOMBRE, COALESCE  (cl.LEGAJO_EXTRA , cl.COD_CLIENTE ), ca.CATEGORIA
      from clientes cl
      left outer join CAT_CLIENTES ca on ca.COD_CAT_CLIENTE = cl.COD_CAT_CLIENTE
      where cl.COD_CLIENTE = :COD_CLIENTE
      into :NOMBRE_DEL_CLIENTE, :CLIENTE , :TIPO_CLIENTE;

      COD_CONDICION_VENTA = null;
      FECHA_CUOTA_1 = null;
      FECHA_CUOTA_2 = null;
      RUTA = null;

      if(:COD_CREDITO is not null ) then
      begin
        select COALESCE (c.COD_CONDICION_VENTA, :COD_CONDICION_VENTA) ,
         (select first 1 cc.FECHA_VENCIMIENTO
        from cuotas cc
        where cc.COD_CREDITO= c.COD_CREDITO
        and cc.CUOTA = 2)  ,
         (select first 1 cc.FECHA_VENCIMIENTO
        from cuotas cc
        where cc.COD_CREDITO= c.COD_CREDITO
        and cc.CUOTA = 1) ,
        ( select  l.ZONA_COBRANZA
          from LUGAR_COBRO_SEGUN_MEDIO(c.COD_MEDIO_COBRO) l),
        ( select  l.NOMBRE_MODALIDAD
          from LUGAR_COBRO_SEGUN_MEDIO(c.COD_MEDIO_COBRO) l),
          COALESCE (C.COD_SUCURSAL , :COD_SUCURSAL)
        from creditos c
        where c.COD_CREDITO = :COD_CREDITO
        into :COD_CONDICION_VENTA, :FECHA_CUOTA_2, :FECHA_CUOTA_1 ,:RUTA,
        :FORMAPAGOTIPO, :COD_SUCURSAL;
      end

      PLAZO= null;
      select c.CANT_PERIODOS_EN_MESES
      from CONDICIONES_VENTAS c
      where c.COD_CONDICION_VENTA = :COD_CONDICION_VENTA
      into :PLAZO;

      if(:PLAZO is null and :COD_CREDITO is not null) then
      begin
        select count(DISTINCT c.CUOTA)
        from cuotas c
        where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
        and c.CUOTA >0
        PLAN (C INDEX (FK_CUOTAS2))
        into :PLAZO;
      end
      ESTATUS = :ESTADO;

      ULT_FECHA_DE_VENC_PAGA= null;
      FECHA_DE_VENCI_ULT_PAGARE= null;
      FECHA_ULTIMO_ABONO= null;
      SALDO_TOTAL = 0;
      PRIMER_FECHA_VENCIMIENTO = NULL;
      ANTIGUEDAD_DE_DIAS= 0;

      ABONOS_TOTAL_ANT= 0;
      ABONOS_SIN_IVA_ANT= 0;
      ABONOS_SIN_IVA_ANIO_ACT= 0;
      ABONOS_TOTAL_ANIO_ACT= 0;
      IVA_ANT = 0;
      IVA_ANIO_ACT= 0;
      BONIFICACIONES_ANIO_ANT = 0;
      BONIFICACIONES_ANIO_ACT = 0;


--      if(:COD_CREDITO is not null) then
--      begin

        select min(c.FECHA_VENCIMIENTO) , max(c.FECHA_VENCIMIENTO) , max(c.FECHA_RENDICION )
        from cuotas c
        where c.COD_CREDITO = :COD_CREDITO
        and c.ANULADO <> 1
        PLAN (C INDEX (FK_CUOTAS2))
        into :PRIMER_FECHA_VENCIMIENTO , :FECHA_DE_VENCI_ULT_PAGARE, :FECHA_ULTIMO_ABONO;

        select sum(c.MONTO)
        from cuotas c
        where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
        and c.FECHA_RENDICION is null and c.FECHA_PAGO is null
        PLAN (C INDEX (FK_CUOTAS2))
        into :SALDO_TOTAL;


        select MAX(c.FECHA_VENCIMIENTO)
        from cuotas c
        where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
        and (c.FECHA_RENDICION is NOT null OR c.FECHA_PAGO is NOT null)
        PLAN (C INDEX (FK_CUOTAS2))
        into :ULT_FECHA_DE_VENC_PAGA;


  --      select sum(c.MONTO)
  --      from cuotas c
  --      where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
  --      and c.FECHA_RENDICION is null and c.FECHA_PAGO is null
  --      PLAN (C INDEX (FK_CUOTAS2))
  --      into :SALDO_TOTAL;

        select sum(c.MONTO), SUM(C.DESCUENTO)
        from cuotas c
        where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
        and c.FECHA_RENDICION BETWEEN :FECHA_DESDE_ANT AND :FECHA_HASTA_ANT
        PLAN (C INDEX (FK_CUOTAS2))
        into :ABONOS_TOTAL_ANT ,:BONIFICACIONES_ANIO_ANT;

        -- cambio f: ventas migradas, abonos netos de bonificacion (como el Excel de Intelisis)
        IF (:FECHA < '01/01/2026' AND :ABONOS_TOTAL_ANT IS NOT NULL) THEN
          ABONOS_TOTAL_ANT = :ABONOS_TOTAL_ANT - COALESCE(:BONIFICACIONES_ANIO_ANT, 0);

        -- cambio g: ventas migradas, abonos = lo cobrado en Intelisis por fecha del movimiento
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(IIF(M.MOV = 'Nota Credito', -M.IMPORTE, M.IMPORTE)), 0)
          FROM ISR_ABONOS_MIG M
          WHERE M.COD_CREDITO = :COD_CREDITO
            AND M.FECHA_MOV BETWEEN :FECHA_DESDE_ANT AND :FECHA_HASTA_ANT
            AND M.MOV IN ('Cobro', 'Aplicacion', 'Nota Credito')
            AND M.MOV_DOC = 'Documento'
          INTO :ABONOS_TOTAL_ANT;

        -- cambio h: ventas migradas, bonificaciones = Notas Credito de Intelisis por fecha de la NC
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(M.IMPORTE), 0)
          FROM ISR_ABONOS_MIG M
          WHERE M.COD_CREDITO = :COD_CREDITO
            AND M.FECHA_MOV BETWEEN :FECHA_DESDE_ANT AND :FECHA_HASTA_ANT
            AND M.MOV = 'Nota Credito'
            AND M.MOV_DOC = 'Documento'
          INTO :BONIFICACIONES_ANIO_ANT;

  --      select sum(c.MONTO) , SUM(C.DESCUENTO)
  --      from cuotas c
  --      where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
  --      and c.FECHA_RENDICION BETWEEN :FECHA_DESDE_ANT AND :FECHA_HASTA_ANT
  --      PLAN (C INDEX (FK_CUOTAS2))
  --      into :ABONOS_TOTAL_ANT, :BONIFICACIONES_ANIO_ACT;

        IVA_ANT = CAST(CAST(:ABONOS_TOTAL_ANT AS DOUBLE PRECISION ) * CAST(:COEF_IVA AS DOUBLE PRECISION )AS DOUBLE PRECISION );
        ABONOS_SIN_IVA_ANT = :ABONOS_TOTAL_ANT - :IVA_ANT;


        select sum(c.MONTO)    , SUM(C.DESCUENTO)
        from cuotas c
        where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
        and c.FECHA_RENDICION BETWEEN :FECHA_DESDE_ACT AND :FECHA_HASTA_ACT
        PLAN (C INDEX (FK_CUOTAS2))
        into :ABONOS_TOTAL_ANIO_ACT , :BONIFICACIONES_ANIO_ACT;

        -- cambio f: ventas migradas, abonos netos de bonificacion (como el Excel de Intelisis)
        IF (:FECHA < '01/01/2026' AND :ABONOS_TOTAL_ANIO_ACT IS NOT NULL) THEN
          ABONOS_TOTAL_ANIO_ACT = :ABONOS_TOTAL_ANIO_ACT - COALESCE(:BONIFICACIONES_ANIO_ACT, 0);

        -- cambio g: ventas migradas, abonos = lo cobrado en Intelisis por fecha del movimiento
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(IIF(M.MOV = 'Nota Credito', -M.IMPORTE, M.IMPORTE)), 0)
          FROM ISR_ABONOS_MIG M
          WHERE M.COD_CREDITO = :COD_CREDITO
            AND M.FECHA_MOV BETWEEN :FECHA_DESDE_ACT AND :FECHA_HASTA_ACT
            AND M.MOV IN ('Cobro', 'Aplicacion', 'Nota Credito')
            AND M.MOV_DOC = 'Documento'
          INTO :ABONOS_TOTAL_ANIO_ACT;

        -- cambio h: ventas migradas, bonificaciones = Notas Credito de Intelisis por fecha de la NC
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(M.IMPORTE), 0)
          FROM ISR_ABONOS_MIG M
          WHERE M.COD_CREDITO = :COD_CREDITO
            AND M.FECHA_MOV BETWEEN :FECHA_DESDE_ACT AND :FECHA_HASTA_ACT
            AND M.MOV = 'Nota Credito'
            AND M.MOV_DOC = 'Documento'
          INTO :BONIFICACIONES_ANIO_ACT;

        IVA_ANIO_ACT = CAST(CAST(:ABONOS_TOTAL_ANIO_ACT AS DOUBLE PRECISION ) * CAST(:COEF_IVA AS DOUBLE PRECISION )AS DOUBLE PRECISION );
        ABONOS_SIN_IVA_ANIO_ACT = :ABONOS_TOTAL_ANIO_ACT - :IVA_ANIO_ACT;

        -- cambio i: ventas migradas, saldo al corte = total - abonos - bonificaciones de los dos periodos
        IF (:FECHA < '01/01/2026') THEN
          SALDO_TOTAL = :TOTAL_DEL_PRODUCTO - COALESCE(:ABONOS_TOTAL_ANT, 0) - COALESCE(:ABONOS_TOTAL_ANIO_ACT, 0)
            - COALESCE(:BONIFICACIONES_ANIO_ANT, 0) - COALESCE(:BONIFICACIONES_ANIO_ACT, 0);

        -- cambio n: los contratos de contado sin credito estan pagados
        IF (:COD_CREDITO IS NULL) THEN
          SALDO_TOTAL = 0;

        -- cambio j: ajustes por contrato del ejercicio (respetar el Excel de Intelisis en 2025)
        AJ_SALDO = NULL;
        AJ_CANC_SIN_IVA = NULL;
        AJ_CANC_IVA = NULL;
        AJ_DEV_SIN_IVA = NULL;
        AJ_DEV_IVA = NULL;
        SELECT SUM(IIF(A.CONCEPTO = 'SALDO_TOTAL', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'IMPORTECANCELACIONSINIVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'IMPORTECANCELACIONIVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'DEVOLUCIONCONTRATOSINIVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'DEVOLUCIONCONTRATOIVA', A.IMPORTE, 0))
        FROM ISR_AJUSTES A
        WHERE A.COD_CONTRATO = :COD_CONTRATO AND A.EJERCICIO = EXTRACT(YEAR FROM :FECHA_HASTA)
        INTO :AJ_SALDO, :AJ_CANC_SIN_IVA, :AJ_CANC_IVA, :AJ_DEV_SIN_IVA, :AJ_DEV_IVA;
        SALDO_TOTAL = COALESCE(:SALDO_TOTAL, 0) - COALESCE(:AJ_SALDO, 0);
        IMPORTECANCELACIONSINIVA = :IMPORTECANCELACIONSINIVA - COALESCE(:AJ_CANC_SIN_IVA, 0);
        IMPORTECANCELACIONIVA = :IMPORTECANCELACIONIVA - COALESCE(:AJ_CANC_IVA, 0);
        DEVOLUCIONCONTRATOSINIVA = :DEVOLUCIONCONTRATOSINIVA - COALESCE(:AJ_DEV_SIN_IVA, 0);
        DEVOLUCIONCONTRATOIVA = :DEVOLUCIONCONTRATOIVA - COALESCE(:AJ_DEV_IVA, 0);

        -- cambio l: ajustes de abonos, IVA, precio y bonificaciones (contratos residuales)
        AJ_AB_ANT = NULL;
        AJ_AB_SI_ANT = NULL;
        AJ_IVA_ANT = NULL;
        AJ_AB_ACT = NULL;
        AJ_AB_SI_ACT = NULL;
        AJ_IVA_ACT = NULL;
        AJ_BON_ANT = NULL;
        AJ_BON_ACT = NULL;
        AJ_PRECIO = NULL;
        AJ_IVA = NULL;
        AJ_TOTAL = NULL;
        SELECT SUM(IIF(A.CONCEPTO = 'ABONOS_TOTAL_ANT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'ABONOS_SIN_IVA_ANT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'IVA_ANT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'ABONOS_TOTAL_ANIO_ACT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'ABONOS_SIN_IVA_ANIO_ACT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'IVA_ANIO_ACT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'BONIFICACIONES_ANIO_ANT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'BONIFICACIONES_ANIO_ACT', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'PRECIO_DE_VENTA_SIN_IVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'IVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'TOTAL_DEL_PRODUCTO', A.IMPORTE, 0))
        FROM ISR_AJUSTES A
        WHERE A.COD_CONTRATO = :COD_CONTRATO AND A.EJERCICIO = EXTRACT(YEAR FROM :FECHA_HASTA)
        INTO :AJ_AB_ANT, :AJ_AB_SI_ANT, :AJ_IVA_ANT, :AJ_AB_ACT, :AJ_AB_SI_ACT,
          :AJ_IVA_ACT, :AJ_BON_ANT, :AJ_BON_ACT, :AJ_PRECIO, :AJ_IVA, :AJ_TOTAL;
        ABONOS_TOTAL_ANT = COALESCE(:ABONOS_TOTAL_ANT, 0) - COALESCE(:AJ_AB_ANT, 0);
        ABONOS_SIN_IVA_ANT = COALESCE(:ABONOS_SIN_IVA_ANT, 0) - COALESCE(:AJ_AB_SI_ANT, 0);
        IVA_ANT = COALESCE(:IVA_ANT, 0) - COALESCE(:AJ_IVA_ANT, 0);
        ABONOS_TOTAL_ANIO_ACT = COALESCE(:ABONOS_TOTAL_ANIO_ACT, 0) - COALESCE(:AJ_AB_ACT, 0);
        ABONOS_SIN_IVA_ANIO_ACT = COALESCE(:ABONOS_SIN_IVA_ANIO_ACT, 0) - COALESCE(:AJ_AB_SI_ACT, 0);
        IVA_ANIO_ACT = COALESCE(:IVA_ANIO_ACT, 0) - COALESCE(:AJ_IVA_ACT, 0);
        BONIFICACIONES_ANIO_ANT = COALESCE(:BONIFICACIONES_ANIO_ANT, 0) - COALESCE(:AJ_BON_ANT, 0);
        BONIFICACIONES_ANIO_ACT = COALESCE(:BONIFICACIONES_ANIO_ACT, 0) - COALESCE(:AJ_BON_ACT, 0);
        PRECIO_DE_VENTA_SIN_IVA = COALESCE(:PRECIO_DE_VENTA_SIN_IVA, 0) - COALESCE(:AJ_PRECIO, 0);
        IVA = COALESCE(:IVA, 0) - COALESCE(:AJ_IVA, 0);
        TOTAL_DEL_PRODUCTO = COALESCE(:TOTAL_DEL_PRODUCTO, 0) - COALESCE(:AJ_TOTAL, 0);

        ANTIGUEDAD_DE_DIAS = (:FECHA_HASTA - :FECHA_DE_VENTA );

        PERIODO_PAGO = 'Mes';

        if(:FECHA_CUOTA_1 is not null and :FECHA_CUOTA_2 is not null) then
        begin

          CANT_DIAS_PER_PAGO = (:FECHA_CUOTA_2 - :FECHA_CUOTA_1);
          if(:CANT_DIAS_PER_PAGO BETWEEN 6 and 8 ) then
          begin
            PERIODO_PAGO = 'Semanal';
          end
          if(:CANT_DIAS_PER_PAGO BETWEEN 13 and 17 ) then
          begin
            PERIODO_PAGO = 'Quincenal';
          end
          if(:CANT_DIAS_PER_PAGO BETWEEN 27 and 33 ) then
          begin
            PERIODO_PAGO = 'Mes';
--          end
        end
      end

      SUCURSAL = '';
      SELECT S.NOMBRE
      FROM SUCURSALES S
      WHERE S.COD_SUCURSAL  = :COD_SUCURSAL
      INTO :SUCURSAL;

      SELECT COALESCE(:FECHA_DE_OTORGAMIENTO, MIN(S.FECHA))
      FROM SERVICIO_SEPELIO S
      INNER JOIN SERVICIOS_SEPELIOS_CONTRATOS SS ON SS.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
      WHERE SS.COD_CONTRATO = :COD_CONTRATO
      INTO :FECHA_DE_OTORGAMIENTO;

      IF(:FECHA_DE_OTORGAMIENTO IS NULL) THEN
      BEGIN
          ESTATUS_OTORGAMIENTO2 = 'No Otorgado';
      END
      ELSE
      BEGIN
          ESTATUS_OTORGAMIENTO2 = 'Otorgado';
      END

      /* cambio o (tarea 6937): estatus de otorgamiento a la fecha de corte.
         Cancelado hasta FECHA_HASTA = 'Otorgado'; primer servicio posterior a FECHA_HASTA = 'No Otorgado';
         si no, la descripcion de ESTADOS_OTORGAMIENTOS sin CR/LF. Sin servicios conserva su estatus. */
      BAJA_CONTRATO = NULL;
      SELECT C.FECHA_BAJA
      FROM CONTRATOS C
      WHERE C.COD_CONTRATO = :COD_CONTRATO
      INTO :BAJA_CONTRATO;

      PRIMER_SERVICIO = NULL;
      SELECT MIN(S.FECHA)
      FROM SERVICIO_SEPELIO S
      INNER JOIN SERVICIOS_SEPELIOS_CONTRATOS SS ON SS.COD_SERVICIO_SEPELIO = S.COD_SERVICIO_SEPELIO
      WHERE SS.COD_CONTRATO = :COD_CONTRATO
      INTO :PRIMER_SERVICIO;

      ESTATUS_OTORGAMIENTO = TRIM(REPLACE(REPLACE(:ESTATUS_OTORGAMIENTO, ASCII_CHAR(13), ''), ASCII_CHAR(10), ''));
      IF (:ESTADO = 'CANCELADO' AND (:BAJA_CONTRATO IS NULL OR :BAJA_CONTRATO <= :FECHA_HASTA)) THEN
        ESTATUS_OTORGAMIENTO = 'Otorgado';
      ELSE IF (:PRIMER_SERVICIO > :FECHA_HASTA) THEN
        ESTATUS_OTORGAMIENTO = 'No Otorgado';

      /* cambio s (tarea 7016): contratos cedidos en JakeMate. Se toma el ultimo tramite de cambio de
         titular con motivo de transferencia (MOTIVOS_CAMBIOS_TITULARES.ES_TRANFERENCIA_CONTRATO = 1:
         cesion voluntaria o juicio intestamentario) con fecha <= FECHA_HASTA; los posteriores se ignoran.
         - CESION: nombre del titular insertado en ORDEN 1 en ese tramite; si el tramite no inserto
           ORDEN 1 (reordenamientos), el titular actual en ORDEN 1 de CONTRATOS_CLIENTES.
         - ESTATUS_PRODUCTOS_CESION: estatus de otorgamiento actual del contrato + ' ' + fecha de
           otorgamiento dd/mm/aaaa (sin fecha, solo el estatus).
         - ESTATUS_OTORGAMIENTO: 'Otorgado'.
         Pisa los datos de cesion de Intelisis (todas las cesiones de JakeMate son de 2026 en adelante). */
      COD_CAMBIO_CESION = NULL;
      SELECT FIRST 1 CT.COD_CAMBIO_TITULAR
      FROM HIST_CONTRATOS_CLIENTES H
      INNER JOIN CAMBIOS_TITULARES CT ON CT.COD_CAMBIO_TITULAR = H.COD_CAMBIO_TITULAR
      INNER JOIN MOTIVOS_CAMBIOS_TITULARES M ON M.COD_MOTIVO_CAMBIO_TITULAR = H.COD_MOTIVO_CAMBIO_TITULAR
      WHERE H.COD_CONTRATO = :COD_CONTRATO
        AND M.ES_TRANFERENCIA_CONTRATO = 1
        AND CAST(CT.FECHA_HORA AS DATE) <= :FECHA_HASTA
      ORDER BY CT.FECHA_HORA DESC, CT.COD_CAMBIO_TITULAR DESC
      INTO :COD_CAMBIO_CESION;

      IF (:COD_CAMBIO_CESION IS NOT NULL) THEN
      BEGIN
        CESION = NULL;
        SELECT FIRST 1 LEFT(TRIM(CL.NOMBRE), 50)
        FROM HIST_CONTRATOS_CLIENTES H
        INNER JOIN CLIENTES CL ON CL.COD_CLIENTE = H.COD_CLIENTE
        WHERE H.COD_CAMBIO_TITULAR = :COD_CAMBIO_CESION
          AND H.COD_CONTRATO = :COD_CONTRATO
          AND H.ORDEN = 1
          AND H.TIPO_CAMBIO STARTING WITH 'Inser' -- 'Insercion' con tilde; se evita el literal acentuado
        ORDER BY H.COD_HISTORIAL DESC
        INTO :CESION;

        IF (:CESION IS NULL) THEN
          SELECT FIRST 1 LEFT(TRIM(CL.NOMBRE), 50)
          FROM CONTRATOS_CLIENTES CC
          INNER JOIN CLIENTES CL ON CL.COD_CLIENTE = CC.COD_CLIENTE
          WHERE CC.COD_CONTRATO = :COD_CONTRATO
            AND CC.ORDEN = 1
          INTO :CESION;

        ESTATUS_PRODUCTOS_CESION = NULL;
        SELECT TRIM(REPLACE(REPLACE(E.DESCRIPCION, ASCII_CHAR(13), ''), ASCII_CHAR(10), ''))
        FROM CONTRATOS C
        INNER JOIN ESTADOS_OTORGAMIENTOS E ON E.COD_ESTADO_OTORGAMIENTO = C.COD_ESTADO_OTORGAMIENTO
        WHERE C.COD_CONTRATO = :COD_CONTRATO
        INTO :ESTATUS_PRODUCTOS_CESION;

        IF (:FECHA_DE_OTORGAMIENTO IS NOT NULL) THEN
          ESTATUS_PRODUCTOS_CESION = LEFT(TRIM(COALESCE(:ESTATUS_PRODUCTOS_CESION, '') || ' ' ||
            LPAD(EXTRACT(DAY FROM :FECHA_DE_OTORGAMIENTO), 2, '0') || '/' ||
            LPAD(EXTRACT(MONTH FROM :FECHA_DE_OTORGAMIENTO), 2, '0') || '/' ||
            EXTRACT(YEAR FROM :FECHA_DE_OTORGAMIENTO)), 50);

        ESTATUS_OTORGAMIENTO = 'Otorgado';
      END


      -- ventas de contado = PLAZO 0 y credito con 3 cuotas activas o menos (grupo B1): no entran al reporte.
      -- PLAZO 0 solo no alcanza: la condicion de venta 1 migrada da 0 tambien en creditos de 52+ cuotas.
      -- cambio p (tarea 6951): vale tambien para las ventas de 2026 en adelante (antes solo < 01/01/2026).
      CANT_CUOTAS = NULL;
      select count(*)
      from cuotas c
      where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
      and c.CUOTA >0
      PLAN (C INDEX (FK_CUOTAS2))
      into :CANT_CUOTAS;

      IF (COALESCE(TRIM(:PLAZO), '') <> '0' OR :CANT_CUOTAS > 3
          OR :COD_CREDITO IS NULL) THEN -- cambio n: solo llegan aca sin credito los 4 contratos de la excepcion
      suspend;
    END
  END
END^

SET TERM ; ^
