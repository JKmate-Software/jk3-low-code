/*
  Change: apt-isr-intelsis-cruce-importes (design D6, task 4.3 - iteracion 2 de importes)
  Base destino: tepic-prod (firebird-clientes, base: "tepic-prod"). NO es un script de db-scripts/.
  Requiere ok explicito del desarrollador. 1 sentencia: CREATE OR ALTER PROCEDURE TMP_PROC_COBROS_ACT.
  Reemplaza la v9 (19-tmp-proc-cobros-act-v9.sql, fuente de 21.401 caracteres).
  Inverso: volver a aplicar la sentencia de 19-tmp-proc-cobros-act-v9.sql.
  Requiere TMP_ABONOS_MIG_MOV (13-tmp-abonos-mig-mov.sql, v2) y TMP_ISR_AJUSTES
  (18-tmp-isr-ajustes.sql y 20-tmp-isr-ajustes-residuales.sql). Antes de 99-tmp-drop, dropear el SP
  antes que las tablas.
  Cambio de la v10:
    l) El bloque de ajustes (cambio j) aplica tambien los conceptos ABONOS_TOTAL_ANT,
       ABONOS_SIN_IVA_ANT, IVA_ANT, ABONOS_TOTAL_ANIO_ACT, ABONOS_SIN_IVA_ANIO_ACT, IVA_ANIO_ACT,
       BONIFICACIONES_ANIO_ANT, BONIFICACIONES_ANIO_ACT, PRECIO_DE_VENTA_SIN_IVA, IVA y
       TOTAL_DEL_PRODUCTO. Cada concepto se resta de su columna al final del calculo (no se
       recalculan IVA ni sin IVA a partir del total ajustado: cada columna tiene su propio ajuste).
       Para los 12 contratos residuales de la corrida 14 (20-tmp-isr-ajustes-residuales.sql).
  Cambios de la v9 (se mantienen):
    j) Ajustes por contrato del ejercicio de FECHA_HASTA (TMP_ISR_AJUSTES, cargados una sola vez desde
       la corrida 13): se restan de SALDO_TOTAL, IMPORTECANCELACIONSINIVA/IVA y
       DEVOLUCIONCONTRATOSINIVA/IVA. Decision del desarrollador / Contabilidad 2026-11-21 (respetar el
       Excel de Intelisis en 2025: saldo con pagos de enero 2026; cancelaciones y devoluciones de las
       situaciones A y B informadas solo en Abonos). No aplica a los contratos de la situacion C.
       (El descuento de los ajustes de saldo en los abonos del ejercicio siguiente queda para el
       change definitivo: esta copia solo calcula abonos de ventas migradas desde Intelisis.)
    k) FACTURA_CFDI: el join MIG_CFD.MODULOID = MIG_VENTA.ID filtra MODULO = 'VTAS'. Sin el filtro
       tomaba un CFDI de 2018 de otro movimiento con el mismo MODULOID en el modulo CXC (CEN7290,
       PVA2579, MA11428 y las otras 12 filas repetidas del Excel).
  Se mantiene de la v8 (solo ventas migradas, FECHA < 01/01/2026):
    i) SALDO_TOTAL al corte (FECHA_HASTA) y no a hoy: TOTAL_DEL_PRODUCTO - ABONOS_TOTAL_ANT -
       ABONOS_TOTAL_ANIO_ACT - BONIFICACIONES_ANIO_ANT - BONIFICACIONES_ANIO_ACT (abonos y
       bonificaciones de la v6/v7). Antes sumaba CUOTAS.MONTO sin FECHA_RENDICION ni FECHA_PAGO, asi
       que los pagos y cancelaciones hechos en JK en 2026 bajaban el saldo.
       Decision del desarrollador (2026-11-21), aun sin saber como arma el saldo el Excel (queda una
       diferencia a confirmar, ver "Causa 5" del documento de diferencias).
       Simulado contra el Excel en la corrida 10 (renglones con diferencia >= $1): 5.994 -> 3.259.
  Se mantiene de la v7 (solo ventas migradas, FECHA < 01/01/2026):
    h) BONIFICACIONES_ANIO_ANT y BONIFICACIONES_ANIO_ACT salen de las Notas Credito de Intelisis que
       aplican los documentos 'Documento' del credito, por FECHAEMISION de la NC, en vez de
       CUOTAS.DESCUENTO por FECHA_RENDICION (mismo corrimiento de anio que los abonos, y DESCUENTO
       con 2 decimales). Es la misma NC que la v6 resta de los abonos.
       Simulado contra el Excel en la corrida 9 (contratos con diferencia >= $1, antes -> despues):
       BONIFICACIONES_ANIO_ANT 2.070 -> 1; BONIFICACIONES_ANIO_ACT 866 -> 10; 0 nuevas. Quedan
       CEN6267 (fila SIN_PAR), CEN6475 y 4 pares PVA con el importe cruzado entre sus contratos.
  Se mantiene de la v6:
    g) ABONOS_TOTAL_ANT y ABONOS_TOTAL_ANIO_ACT salen de lo cobrado en Intelisis y no de CUOTAS: por
       cada documento 'Documento' de la propuesta vinculado al credito, Cobro + Aplicacion - Nota
       Credito (CONCLUIDO), por FECHAEMISION del movimiento en el periodo (caso 3 del documento de
       diferencias: la migracion dejo un solo PAGO con la fecha del ultimo cobro, o el cobro parcial
       con la fecha de emision). Decision del desarrollador 2026-11-20 (opcion A). Pisa el cambio f
       (las NC ya netean la bonificacion). IVA_* y ABONOS_SIN_IVA_* se calculan despues, sobre este
       valor. BONIFICACIONES_* siguen saliendo de CUOTAS.
       Solo documentos tipo 'Documento' (no FacturaCEst, Factura JDSJ, cargos): simulado con y sin ellos.
       Simulado contra el Excel en la corrida 8 (contratos con diferencia >= $1, antes -> despues):
       ABONOS_TOTAL_ANT 4.459 -> 11; ABONOS_TOTAL_ANIO_ACT 3.204 -> 29.
       BR2013 (credito 114951): ANT 6.412,93 / ACT 112,07, igual que el Excel.
  Se mantiene de la v5 (pisado por g en los abonos, sigue vigente el criterio):
    f) ABONOS_TOTAL_ANT y ABONOS_TOTAL_ANIO_ACT se informan netos de bonificacion: SUM(MONTO) -
       SUM(DESCUENTO) de las cuotas rendidas en el periodo, como el Excel de Intelisis (decision del
       desarrollador 2026-11-20). IVA_* y ABONOS_SIN_IVA_* se calculan despues, asi que quedan sobre
       el neto. BONIFICACIONES_* no cambian. Ej. CEN4232 (credito 118268): abonos del anio anterior
       8.865,45 -> 8.482,10 (Excel 8.482,0339).
       Simulado contra el Excel en la corrida 7 (renglones con diferencia >= $1, antes -> despues):
       ABONOS_TOTAL_ANT 10.028 -> 4.459; ABONOS_TOTAL_ANIO_ACT 5.340 -> 3.204.
  Se mantiene de la v4:
    e) IMPORTECANCELACIONSINIVA/IVA y DEVOLUCIONCONTRATOSINIVA/IVA salian del FIRST 1 de MIG_VENTA de
       la propuesta: 1) MIG_VENTA.IMPORTE/IMPUESTOS estan cargados x10.000 (NUMERIC(18,4) con el
       importe en diezmilesimos: 350749000.0000 = $35.074,90), y 2) todos los contratos JK de la
       propuesta recibian el mismo movimiento. Ahora cada contrato suma, dividido por 10.000, los
       movimientos CONCLUIDO de su propio articulo (MIG_VENTA.VVICSFCONTRATODARTICULO = articulo del
       comprobante del contrato); si no hay ninguno, los de su familia (5 primeros caracteres) cuyo
       articulo no es exactamente el de otro contrato de la propuesta (articulos recodificados en la
       migracion, p. ej. ATAU-4820 -> ATAU-5000). FECHA_BAJA sigue saliendo del FIRST 1 de antes.
       Decision del desarrollador (2026-11-20): no se corrige MIG_VENTA (otros SPs ya dividen por
       10000); se documenta en el cuerpo del SP y con COMMENT ON COLUMN (06-mig-venta-comentarios.sql).
       Simulado contra el Excel en la corrida 5 (renglones con diferencia, antes -> despues):
       cancelacion sin IVA 4.654 -> 59, IVA 3.837 -> 56; devolucion sin IVA 222 -> 36, IVA 169 -> 35.
  Se mantiene de la v3 (apt-isr-intelsis-cruce-cobros-act, cambios solo en el WHERE del FOR SELECT):
    c) Necesidad Inmediata (1013) sigue excluida, salvo las propuestas 121641, 122710, 122913, 124303
       y 126413 (CEN6859, CEN6866, CEN6894, CEN6946, PVA2426), ventas migradas (< 01/01/2026).
       Decision de contabilidad (2026-11-20): en JakeMate estan bien clasificadas y en Intelisis se
       incluyeron por error, pero como ya se pago el impuesto deben aparecer en el reporte. No se
       tocan los datos de los contratos. El contrato 140588 ($1, sin credito) no sale: el SP solo
       devuelve contratos con credito.
    d) Se excluyen las propuestas 94493, 95277, 95504, 99451, 104314, 107243, 115412 y 116913 (MA5459,
       MA5748, MA5828, CEN4518, PVA1438, MA7947, MA9401, CEN6404), ventas migradas (< 01/01/2026).
       Decision de contabilidad (2026-11-20): en JakeMate estan bien e Intelisis las omitio por
       error, pero el ISR ya se informo al gobierno sin ellas, asi que el reporte las omite.
  Se mantiene de la v2 (que reemplazaba a 05-tmp-proc-cobros-act.sql):
    a) Factura JDSJ (1022) se excluye solo en ventas migradas (C.FECHA < 01/01/2026) - grupo A.
    b) Contado: PLAZO = '0' solo no alcanza (la condicion de venta 1 migrada da 0 tambien en
       creditos de 52+ cuotas: 18 contratos BR y PVA salieron por error en la corrida 2). Ahora, solo
       en ventas migradas (FECHA < 01/01/2026), se excluye si PLAZO = '0' Y el credito tiene 3 cuotas
       activas o menos - grupo B1. Medido sobre la corrida 2: deja afuera solo PVA1275 y PVA900
       (Excel plazo 1, 1-2 cuotas), indistinguibles del contado del B1.
  Motivo de limitar a < 2026 (desarrollador, 2026-11-20): hasta el 31/12/2025 las ventas son
  migradas de Intelisis; desde 2026 se hacen en JakeMate y no deberian necesitar ajustes. Es el mismo
  criterio del IF (:FECHA < '01/01/2026') que ya tiene PROC_COBROS_ACT.
  Ejecucion por MCP: enviar el CREATE OR ALTER PROCEDURE ... END sin SET TERM.
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE TMP_PROC_COBROS_ACT (
  FECHA_HASTA DATE,
  FECHA_CORTE DATE
)
RETURNS (
  CONTRATO                   VARCHAR(20),
  CESION                     VARCHAR(50),
  ESTATUS_PRODUCTOS_CESION   VARCHAR(50),
  FACTURA_CFDI               VARCHAR(100),
  TIPO_CONTRATO              VARCHAR(50),
  CATEGORIA                  VARCHAR(50),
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
  DECLARE VARIABLE TMP_CANT_CUOTAS INTEGER; -- TMP: contado en ventas migradas (grupo B1)
  DECLARE VARIABLE TMP_ARTICULO VARCHAR(50); -- TMP v4: articulo del contrato para cancelacion/devolucion migradas
  DECLARE VARIABLE TMP_AJ_SALDO DOUBLE PRECISION; -- TMP v9: ajustes del ejercicio (TMP_ISR_AJUSTES)
  DECLARE VARIABLE TMP_AJ_CANC_SIN_IVA DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_CANC_IVA DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_DEV_SIN_IVA DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_DEV_IVA DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_AB_ANT DOUBLE PRECISION; -- TMP v10: ajustes de abonos, IVA, precio y bonificaciones
  DECLARE VARIABLE TMP_AJ_AB_SI_ANT DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_IVA_ANT DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_AB_ACT DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_AB_SI_ACT DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_IVA_ACT DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_BON_ANT DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_BON_ACT DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_PRECIO DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_IVA DOUBLE PRECISION;
  DECLARE VARIABLE TMP_AJ_TOTAL DOUBLE PRECISION;
BEGIN
  FECHA_DESDE_ANT ='01/01/1900' ;
  FECHA_HASTA_ANT = :FECHA_CORTE;
  FECHA_DESDE_ACT = :FECHA_CORTE+1;
  FECHA_HASTA_ACT = :FECHA_HASTA;-- cast( '12/31/' ||EXTRACT(YEAR FROM :FECHA_HASTA)     AS DATE);
  FECHA_DESDE_CONT = '01/01/2021';
  FECHA_HASTA_CONT = :FECHA_HASTA;

  FOR
    SELECT P.COD_PROPUESTA, P.LEGAJO, C.COD_CONTRATO, C.FECHA_BAJA, E.ESTADO ,
    C.FECHA, tT.NOMBRE, t.NOMBRE, c.COD_CONDICION_VENTA    , c.FECHA_BAJA  ,
    C.COD_SUCURSAL      , c.COD_TALONARIO, c.NRO_COMPROBANTE ,
    (SELECT E.DESCRIPCION FROM ESTADOS_OTORGAMIENTOS E WHERE  E.COD_ESTADO_OTORGAMIENTO = C.COD_ESTADO_OTORGAMIENTO)
    FROM CONTRATOS C
    INNER JOIN TIPOS_CONTRATOS T ON T.COD_TIPO_CONTRATO = C.COD_TIPO_CONTRATO
    INNER JOIN PROPUESTA P ON P.COD_PROPUESTA = C.COD_PROPUESTA
    inner join TIPOS_PROPUESTAS tt on tt.COD_TIPO_PROPUESTA  = p.COD_TIPO_PROPUESTA
    INNER JOIN ESTADOS_CONTRATOS E ON E.COD_ESTADO_CONTRATO = C.COD_ESTADO_CONTRATO
    WHERE           (TT.COD_TIPO_PROPUESTA <> 1013
         OR (C.COD_PROPUESTA IN (121641, 122710, 122913, 124303, 126413) AND C.FECHA < '01/01/2026')) -- TMP: 1013 incluidas en Intelisis con ISR pagado (contabilidad)
    AND NOT (C.COD_PROPUESTA IN (94493, 95277, 95504, 99451, 104314, 107243, 115412, 116913) AND C.FECHA < '01/01/2026') -- TMP: omitidas por Intelisis, ya informadas sin ellas (contabilidad)
    AND c.FECHA BETWEEN :FECHA_DESDE_CONT AND :FECHA_HASTA_CONT
    AND TT.COD_TIPO_PROPUESTA <> 1016 -- PREGUNTAR SI LAS DE CESION DE DERECHO ENTRAN
    AND NOT (TT.COD_TIPO_PROPUESTA = 1022 AND C.FECHA < '01/01/2026') -- TMP: Factura JDSJ migrada no viene de Intelisis (grupo A)
    INTO :COD_PROPUESTA, :PROPUESTA, :COD_CONTRATO, :FECHA_BAJA, :ESTADO ,
    :FECHA,:TIPO_CONTRATO,:CATEGORIA, :COD_CONDICION_VENTA,:FECHACANCELACION ,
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

    SELECT FIRST 1 MC.MOV, MC.MOVID
    FROM MIG_CONTRATO MC
    WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
    INTO :MOV, :MOVID;

    IF (:FECHA < '01/01/2026') THEN
    BEGIN
      -- Estos datos los busco directamente en las tablas originales del sistema anterior

      SELECT FIRST 1 MC.VICSFTIPOCLIENTE
      FROM MIG_CONTRATO MC
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
      INTO :CATEGORIA;

      SELECT FIRST 1 CAST(MV.FECHAEMISION AS DATE)
      FROM MIG_CONTRATO MC
      INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
      INTO :FECHA_BAJA;
      FECHACANCELACION = :FECHA_BAJA;

      /* TMP v4 (cambio e): importes de cancelacion y devolucion por articulo del contrato.
         ATENCION: los importes de MIG_VENTA (IMPORTE, IMPUESTOS, SALDO, PRECIOTOTAL, etc.) se migraron de
         Intelisis inflados x10.000 (diezmilesimos: 350749000.0000 = $35.074,90). Se dejan asi en la tabla
         (decision 2026-11-20) y se dividen por 10000 al leerlos, como ya hacen MIG_CUOTAS_PERIODICAS,
         MIG_CUOTAS_3, MIG_COMISIONES_TEPIC y JKMT_DAR_DESCU_X_CUOTA_PER. */
      TMP_ARTICULO = NULL;
      SELECT FIRST 1 D.COD_ARTICULO
      FROM DET_COMPROBANTES D
      WHERE D.COD_TALONARIO = :COD_TALONARIO AND D.NRO_COMPROBANTE = :NRO_COMPROBANTE
      INTO :TMP_ARTICULO;

      SELECT SUM(MV.IMPORTE) / 10000, SUM(MV.IMPUESTOS) / 10000
      FROM MIG_CONTRATO MC
      INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
      WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
        AND MV.ESTATUS = 'CONCLUIDO'
        AND MV.VVICSFCONTRATODARTICULO = :TMP_ARTICULO
      INTO :IMPORTECANCELACIONSINIVA, :IMPORTECANCELACIONIVA;

      IF (:IMPORTECANCELACIONSINIVA IS NULL AND :IMPORTECANCELACIONIVA IS NULL) THEN
        SELECT SUM(MV.IMPORTE) / 10000, SUM(MV.IMPUESTOS) / 10000
        FROM MIG_CONTRATO MC
        INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
        WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
          AND MV.ESTATUS = 'CONCLUIDO'
          AND LEFT(MV.VVICSFCONTRATODARTICULO, 5) = LEFT(:TMP_ARTICULO, 5)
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
        AND MV.VVICSFCONTRATODARTICULO = :TMP_ARTICULO
      INTO :DEVOLUCIONCONTRATOSINIVA, :DEVOLUCIONCONTRATOIVA;

      IF (:DEVOLUCIONCONTRATOSINIVA IS NULL AND :DEVOLUCIONCONTRATOIVA IS NULL) THEN
        SELECT SUM(MV.IMPORTE) / 10000, SUM(MV.IMPUESTOS) / 10000
        FROM MIG_CONTRATO MC
        INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Devolucion Contrato')
        WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
          AND MV.ESTATUS = 'CONCLUIDO'
          AND LEFT(MV.VVICSFCONTRATODARTICULO, 5) = LEFT(:TMP_ARTICULO, 5)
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
      INNER JOIN MIG_CFD C ON C.MODULOID = MV.ID AND C.MODULO = 'VTAS' -- TMP v9 (cambio k)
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


    IF (   :COD_CREDITO IS NOT NULL) THEN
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

        -- TMP v5 (cambio f): ventas migradas, abonos netos de bonificacion (como el Excel de Intelisis)
        IF (:FECHA < '01/01/2026' AND :ABONOS_TOTAL_ANT IS NOT NULL) THEN
          ABONOS_TOTAL_ANT = :ABONOS_TOTAL_ANT - COALESCE(:BONIFICACIONES_ANIO_ANT, 0);

        -- TMP v6 (cambio g): ventas migradas, abonos = lo cobrado en Intelisis por fecha del movimiento
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(IIF(M.MOV = 'Nota Credito', -M.IMPORTE, M.IMPORTE)), 0)
          FROM TMP_ABONOS_MIG_MOV M
          WHERE M.COD_CREDITO = :COD_CREDITO
            AND M.FECHA_MOV BETWEEN :FECHA_DESDE_ANT AND :FECHA_HASTA_ANT
            AND M.MOV IN ('Cobro', 'Aplicacion', 'Nota Credito')
            AND M.MOV_DOC = 'Documento'
          INTO :ABONOS_TOTAL_ANT;

        -- TMP v7 (cambio h): ventas migradas, bonificaciones = Notas Credito de Intelisis por fecha de la NC
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(M.IMPORTE), 0)
          FROM TMP_ABONOS_MIG_MOV M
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

        -- TMP v5 (cambio f): ventas migradas, abonos netos de bonificacion (como el Excel de Intelisis)
        IF (:FECHA < '01/01/2026' AND :ABONOS_TOTAL_ANIO_ACT IS NOT NULL) THEN
          ABONOS_TOTAL_ANIO_ACT = :ABONOS_TOTAL_ANIO_ACT - COALESCE(:BONIFICACIONES_ANIO_ACT, 0);

        -- TMP v6 (cambio g): ventas migradas, abonos = lo cobrado en Intelisis por fecha del movimiento
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(IIF(M.MOV = 'Nota Credito', -M.IMPORTE, M.IMPORTE)), 0)
          FROM TMP_ABONOS_MIG_MOV M
          WHERE M.COD_CREDITO = :COD_CREDITO
            AND M.FECHA_MOV BETWEEN :FECHA_DESDE_ACT AND :FECHA_HASTA_ACT
            AND M.MOV IN ('Cobro', 'Aplicacion', 'Nota Credito')
            AND M.MOV_DOC = 'Documento'
          INTO :ABONOS_TOTAL_ANIO_ACT;

        -- TMP v7 (cambio h): ventas migradas, bonificaciones = Notas Credito de Intelisis por fecha de la NC
        IF (:FECHA < '01/01/2026') THEN
          SELECT COALESCE(SUM(M.IMPORTE), 0)
          FROM TMP_ABONOS_MIG_MOV M
          WHERE M.COD_CREDITO = :COD_CREDITO
            AND M.FECHA_MOV BETWEEN :FECHA_DESDE_ACT AND :FECHA_HASTA_ACT
            AND M.MOV = 'Nota Credito'
            AND M.MOV_DOC = 'Documento'
          INTO :BONIFICACIONES_ANIO_ACT;

        IVA_ANIO_ACT = CAST(CAST(:ABONOS_TOTAL_ANIO_ACT AS DOUBLE PRECISION ) * CAST(:COEF_IVA AS DOUBLE PRECISION )AS DOUBLE PRECISION );
        ABONOS_SIN_IVA_ANIO_ACT = :ABONOS_TOTAL_ANIO_ACT - :IVA_ANIO_ACT;

        -- TMP v8 (cambio i): ventas migradas, saldo al corte = total - abonos - bonificaciones de los dos periodos
        IF (:FECHA < '01/01/2026') THEN
          SALDO_TOTAL = :TOTAL_DEL_PRODUCTO - COALESCE(:ABONOS_TOTAL_ANT, 0) - COALESCE(:ABONOS_TOTAL_ANIO_ACT, 0)
            - COALESCE(:BONIFICACIONES_ANIO_ANT, 0) - COALESCE(:BONIFICACIONES_ANIO_ACT, 0);

        -- TMP v9 (cambio j): ajustes por contrato del ejercicio (respetar el Excel de Intelisis en 2025)
        TMP_AJ_SALDO = NULL;
        TMP_AJ_CANC_SIN_IVA = NULL;
        TMP_AJ_CANC_IVA = NULL;
        TMP_AJ_DEV_SIN_IVA = NULL;
        TMP_AJ_DEV_IVA = NULL;
        SELECT SUM(IIF(A.CONCEPTO = 'SALDO_TOTAL', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'IMPORTECANCELACIONSINIVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'IMPORTECANCELACIONIVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'DEVOLUCIONCONTRATOSINIVA', A.IMPORTE, 0)),
          SUM(IIF(A.CONCEPTO = 'DEVOLUCIONCONTRATOIVA', A.IMPORTE, 0))
        FROM TMP_ISR_AJUSTES A
        WHERE A.COD_CONTRATO = :COD_CONTRATO AND A.EJERCICIO = EXTRACT(YEAR FROM :FECHA_HASTA)
        INTO :TMP_AJ_SALDO, :TMP_AJ_CANC_SIN_IVA, :TMP_AJ_CANC_IVA, :TMP_AJ_DEV_SIN_IVA, :TMP_AJ_DEV_IVA;
        SALDO_TOTAL = COALESCE(:SALDO_TOTAL, 0) - COALESCE(:TMP_AJ_SALDO, 0);
        IMPORTECANCELACIONSINIVA = :IMPORTECANCELACIONSINIVA - COALESCE(:TMP_AJ_CANC_SIN_IVA, 0);
        IMPORTECANCELACIONIVA = :IMPORTECANCELACIONIVA - COALESCE(:TMP_AJ_CANC_IVA, 0);
        DEVOLUCIONCONTRATOSINIVA = :DEVOLUCIONCONTRATOSINIVA - COALESCE(:TMP_AJ_DEV_SIN_IVA, 0);
        DEVOLUCIONCONTRATOIVA = :DEVOLUCIONCONTRATOIVA - COALESCE(:TMP_AJ_DEV_IVA, 0);

        -- TMP v10 (cambio l): ajustes de abonos, IVA, precio y bonificaciones (contratos residuales)
        TMP_AJ_AB_ANT = NULL;
        TMP_AJ_AB_SI_ANT = NULL;
        TMP_AJ_IVA_ANT = NULL;
        TMP_AJ_AB_ACT = NULL;
        TMP_AJ_AB_SI_ACT = NULL;
        TMP_AJ_IVA_ACT = NULL;
        TMP_AJ_BON_ANT = NULL;
        TMP_AJ_BON_ACT = NULL;
        TMP_AJ_PRECIO = NULL;
        TMP_AJ_IVA = NULL;
        TMP_AJ_TOTAL = NULL;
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
        FROM TMP_ISR_AJUSTES A
        WHERE A.COD_CONTRATO = :COD_CONTRATO AND A.EJERCICIO = EXTRACT(YEAR FROM :FECHA_HASTA)
        INTO :TMP_AJ_AB_ANT, :TMP_AJ_AB_SI_ANT, :TMP_AJ_IVA_ANT, :TMP_AJ_AB_ACT, :TMP_AJ_AB_SI_ACT,
          :TMP_AJ_IVA_ACT, :TMP_AJ_BON_ANT, :TMP_AJ_BON_ACT, :TMP_AJ_PRECIO, :TMP_AJ_IVA, :TMP_AJ_TOTAL;
        ABONOS_TOTAL_ANT = COALESCE(:ABONOS_TOTAL_ANT, 0) - COALESCE(:TMP_AJ_AB_ANT, 0);
        ABONOS_SIN_IVA_ANT = COALESCE(:ABONOS_SIN_IVA_ANT, 0) - COALESCE(:TMP_AJ_AB_SI_ANT, 0);
        IVA_ANT = COALESCE(:IVA_ANT, 0) - COALESCE(:TMP_AJ_IVA_ANT, 0);
        ABONOS_TOTAL_ANIO_ACT = COALESCE(:ABONOS_TOTAL_ANIO_ACT, 0) - COALESCE(:TMP_AJ_AB_ACT, 0);
        ABONOS_SIN_IVA_ANIO_ACT = COALESCE(:ABONOS_SIN_IVA_ANIO_ACT, 0) - COALESCE(:TMP_AJ_AB_SI_ACT, 0);
        IVA_ANIO_ACT = COALESCE(:IVA_ANIO_ACT, 0) - COALESCE(:TMP_AJ_IVA_ACT, 0);
        BONIFICACIONES_ANIO_ANT = COALESCE(:BONIFICACIONES_ANIO_ANT, 0) - COALESCE(:TMP_AJ_BON_ANT, 0);
        BONIFICACIONES_ANIO_ACT = COALESCE(:BONIFICACIONES_ANIO_ACT, 0) - COALESCE(:TMP_AJ_BON_ACT, 0);
        PRECIO_DE_VENTA_SIN_IVA = COALESCE(:PRECIO_DE_VENTA_SIN_IVA, 0) - COALESCE(:TMP_AJ_PRECIO, 0);
        IVA = COALESCE(:IVA, 0) - COALESCE(:TMP_AJ_IVA, 0);
        TOTAL_DEL_PRODUCTO = COALESCE(:TOTAL_DEL_PRODUCTO, 0) - COALESCE(:TMP_AJ_TOTAL, 0);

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


      -- TMP: ventas migradas (< 2026) de contado = PLAZO 0 y credito con 3 cuotas activas o menos (grupo B1).
      -- PLAZO 0 solo no alcanza: la condicion de venta 1 migrada da 0 tambien en creditos de 52+ cuotas.
      TMP_CANT_CUOTAS = NULL;
      IF (:FECHA < '01/01/2026') THEN
        select count(*)
        from cuotas c
        where c.COD_CREDITO = :COD_CREDITO and c.ANULADO <> 1
        and c.CUOTA >0
        PLAN (C INDEX (FK_CUOTAS2))
        into :TMP_CANT_CUOTAS;

      IF (:FECHA >= '01/01/2026' OR COALESCE(TRIM(:PLAZO), '') <> '0' OR :TMP_CANT_CUOTAS > 3) THEN
      suspend;
    END
  END
END^

SET TERM ; ^
