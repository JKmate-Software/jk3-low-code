/* ==========================================================================
   Change OpenSpec: amo-alta-masiva-mantenimiento-criptas (tarea JKmate 6199, TK 69365)
   Formulario:      abm/mantenimiento_criptas (111741704)
   Script 3 de 3.   Requiere PRV_GET_CRIPTA_INI_MANT (script 1) ya aplicado.
   Webservice:      PROC_INS_MANT_CRIPTAS_MASIVO (se crea con crear_webservice_desde_procedure).

   Triggers revisados (2026-09-30, DESARROLLO) sobre las tablas que escribe:
   - CONFIG_CUOTAS_PERIODICAS: CRE_CONFIG_CUOTAS_PERIODICAS, TR_CONFIG_CUOTAS_PER_ALTA
     (FECHA_HORA_CARGA). Mismo camino que PROC_INSERT_CONFIG_MANT.
   - CUOTAS_PERIODICAS: TR_CUOTAS_PERIODICAS_ID (ID_UNICO_CUOTA), TR_CUOTAS_PER_INS_SUC (solo con
     FECHA_PAGO/FECHA_RENDICION, que aca van NULL).
   - PRE_CONTRATOS_ARTICULOS: TR_PRE_CONTRATOS_ARTICULOS_BI (AFTER UPDATE). Si el detalle no tiene
     LEGAJO_PROPUESTA y el precontrato tiene FECHA_VALIDO, invoca PROC_SET_PRECONTRATO_PROPUESTA,
     que genera la propuesta del precontrato. Para no disparar ese efecto al grabar
     FECHA_INICIO_MANTENCION, esa situacion se excluye con motivo antes de escribir (ver V_LEGAJO).
   ========================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_MANT_CRIPTAS_MASIVO (
    P_COD_PLANTILLA          INTEGER,
    P_FECHA_INICIO           DATE,
    P_INICIAR_ANIO_SIGUIENTE SMALLINT,
    P_COD_USUARIO            INTEGER,
    P_LINEAS                 BLOB SUB_TYPE 1
)
RETURNS (
    COD_PARCELA       INTEGER,
    COD_PROPUESTA     INTEGER,
    UBICACION         VARCHAR(20),
    CONTRATO          INTEGER,
    COD_CONFIGURACION INTEGER,
    PROCESADA         SMALLINT,
    RESULTADO         SMALLINT,
    MENSAJE_ERROR     VARCHAR(500)
)
AS
/* Nombre: PROC_INS_MANT_CRIPTAS_MASIVO
   Descripcion: alta masiva del inicio de mantenimiento de criptas desde el formulario web
     abm/mantenimiento_criptas (111741704). Recibe la cabecera de la tanda como parametros y las
     lineas en P_LINEAS, una por renglon, con el formato COD_PARCELA;COD_PROPUESTA;PRIMER_CARGO
     (importe con punto decimal). Los renglones vacios se ignoran.
     Cada linea se procesa en su propio bloque con WHEN ANY: si falla, se deshace solo lo que
     escribio esa linea y las demas siguen (design.md, Decision 4). Antes de escribir, cada linea
     se revalida con PRV_GET_CRIPTA_INI_MANT (misma regla que la busqueda).
     Por cada linea procesada, con F = fecha de inicio normalizada al dia 1 y A = 01/01 del anio
     siguiente al de F (design.md, Decision 5):
       - CONFIG_CUOTAS_PERIODICAS con los datos de la plantilla y la categoria, a nombre del
         titular, FECHA_INICIO = PRIMER_CUOTA = A, COD_MEDIO_COBRO NULL, IMPORTE = precio anual de
         lista y USAR_PRECIOS_CATEGORIA = 0. La fuente del precio es siempre la lista de precios
         del articulo (primer cargo, IMPORTE, CUOTAS_PERIODICAS_SERVICIOS y
         CONFIG_CUOTAS_PER_FECHAIMPORTE). Se graba 0 y no el valor de la plantilla (1 en todas las
         de mantenimiento) porque con 1 el proceso anual (GENERAR_CUOTAS_PERIODICAS) cobraria las
         cuotas siguientes con SUM(CAT_CUOTAS_SERVICIOS.IMPORTE); con 0 cobra el precio de lista
         de CONFIG_CUOTAS_PER_FECHAIMPORTE (design.md, Decision 5);
       - CUOTAS_PERIODICAS_SERVICIOS: una fila por articulo de la categoria con su precio de lista;
       - CONFIG_CUOTAS_PER_FECHAIMPORTE: (COD_CONFIGURACION, A, precio anual);
       - CUOTAS_PERIODICAS: cuota 1, pago 1, del F al 31/12 del anio de F, vence el 31/12, por el
         primer cargo, sin comprobante. No se genera con P_INICIAR_ANIO_SIGUIENTE = 1;
       - PRE_CONTRATOS_ARTICULOS.FECHA_INICIO_MANTENCION = F (o A con P_INICIAR_ANIO_SIGUIENTE);
       - MENSAJES_CLIENTES: aviso 'Alta masiva de mantenimiento de cripta (configuracion N)'.
     Devuelve una fila por linea con PROCESADA = 1 y RESULTADO = 1, o PROCESADA = 0 y
     RESULTADO = 0 con el motivo en MENSAJE_ERROR. Si falla la cabecera, devuelve una sola fila
     con RESULTADO = 0 y no procesa ninguna linea.
   Ultima modificacion: 2026-09-30 -- change amo-alta-masiva-mantenimiento-criptas: el aviso de
     MENSAJES_CLIENTES ya no usa la columna COD_CONFIGURACION (no existe en Tepic); el codigo va
     en el texto. Anterior: 2026-09-30, alta. */

  /* Cabecera */
  DECLARE VARIABLE V_FECHA            DATE;
  DECLARE VARIABLE V_FECHA_ANIO_SIG   DATE;
  DECLARE VARIABLE V_INICIAR_SIG      SMALLINT;
  DECLARE VARIABLE V_PLANTILLA_VALIDA SMALLINT;
  DECLARE VARIABLE V_MOTIVO           VARCHAR(200);

  /* Plantilla y categoria (se leen una sola vez para toda la tanda) */
  DECLARE VARIABLE COD_TIPO_COMPROBANTE_EMISION   INTEGER;
  DECLARE VARIABLE COD_TALONARIO_EMISION          INTEGER;
  DECLARE VARIABLE COD_TIPO_COMPROBANTE_FACTURA   INTEGER;
  DECLARE VARIABLE COD_TALONARIO_FACTURACION      INTEGER;
  DECLARE VARIABLE COD_MONEDA                     INTEGER;
  DECLARE VARIABLE COD_LISTA_PRECIO_ARTICULO      INTEGER;
  DECLARE VARIABLE MAX_EMISIONES_PENDIENTES       INTEGER;
  DECLARE VARIABLE MAX_FACTURACIONES_PENDIENTES   INTEGER;
  DECLARE VARIABLE ES_EMISION_FACTURACION         INTEGER;
  DECLARE VARIABLE RESTRINGIR_DEUDA_SUMARIZADA    INTEGER;
  DECLARE VARIABLE RESTRINGIR_DEUDA_DETALLADA     INTEGER;
  DECLARE VARIABLE RESTRINGIR_OMISION_DEUDA       INTEGER;
  DECLARE VARIABLE NOTIFICAR_DEUDA                INTEGER;
  DECLARE VARIABLE PERIODO_CUOTA                  INTEGER;
  DECLARE VARIABLE TIEMPO_PERIODO_CUOTA           CHAR(3);
  DECLARE VARIABLE PERIODO_EMISION                INTEGER;
  DECLARE VARIABLE TIEMPO_PERIODO_EMISION         CHAR(3);
  DECLARE VARIABLE INTERES_MORA                   NUMERIC(9, 3);
  DECLARE VARIABLE TIEMPO_INTERES                 CHAR(3);
  DECLARE VARIABLE TIPO_INTERES                   VARCHAR(9);
  DECLARE VARIABLE TIEMPO_PERIODO_INTERES         VARCHAR(9);
  DECLARE VARIABLE PRIMER_VENCIMIENTO             INTEGER;
  DECLARE VARIABLE VENCIMIENTO_DIA_HABIL          INTEGER;
  DECLARE VARIABLE TIEMPO_PERIODO_VENCIMIENTO     VARCHAR(9);
  DECLARE VARIABLE COD_CAT_CUOTA_PERIODICA        INTEGER;
  DECLARE VARIABLE COD_COMERCIALIZADORA           INTEGER;
  DECLARE VARIABLE REDONDEO_FIN_MES               INTEGER;
  DECLARE VARIABLE OMITIR_GASTOS_DESCUENTOS_ZONAS INTEGER;
  DECLARE VARIABLE COD_ESTADO_DEUDA               INTEGER;
  DECLARE VARIABLE PERIODO_RENOVACION             INTEGER;
  DECLARE VARIABLE TIEMPO_PERIODO_CUOTA_RENOV     VARCHAR(40);
  DECLARE VARIABLE COD_ENTIDAD_XDEF               INTEGER;
  DECLARE VARIABLE V_FECHA_BAJA                   DATE;

  /* Parseo del BLOB */
  DECLARE VARIABLE V_LARGO   INTEGER;
  DECLARE VARIABLE V_POS     INTEGER;
  DECLARE VARIABLE V_FIN     INTEGER;
  DECLARE VARIABLE V_LINEA   VARCHAR(1000);
  DECLARE VARIABLE V_SEP1    INTEGER;
  DECLARE VARIABLE V_SEP2    INTEGER;
  DECLARE VARIABLE V_TXT_PAR VARCHAR(50);
  DECLARE VARIABLE V_TXT_PRO VARCHAR(50);
  DECLARE VARIABLE V_TXT_IMP VARCHAR(50);

  /* Linea */
  DECLARE VARIABLE V_PRIMER_CARGO   DECIMAL(18, 3);
  DECLARE VARIABLE V_PRECIO_ANUAL   DECIMAL(18, 3);
  DECLARE VARIABLE V_COD_CLIENTE    INTEGER;
  DECLARE VARIABLE V_ES_CANDIDATA   SMALLINT;
  DECLARE VARIABLE V_PUEDE_GENERAR  SMALLINT;
  DECLARE VARIABLE V_COD_PRE_CONT   INTEGER;
  DECLARE VARIABLE V_ORDEN_PRE_CONT INTEGER;
  DECLARE VARIABLE V_LEGAJO         INTEGER;
  DECLARE VARIABLE V_FECHA_VALIDO   DATE;
  DECLARE VARIABLE V_FECHA_INI_MANT DATE;
  DECLARE VARIABLE V_COD_SERVICIO   VARCHAR(50);
  DECLARE VARIABLE V_PRECIO_SERV    DOUBLE PRECISION;
  DECLARE VARIABLE V_LEGAJO_PARCELA VARCHAR(20);
BEGIN
  COD_PARCELA = NULL;
  COD_PROPUESTA = NULL;
  UBICACION = NULL;
  CONTRATO = NULL;
  COD_CONFIGURACION = NULL;
  PROCESADA = 0;
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  /* ------------------------------------------------------------------ */
  /* Validaciones de cabecera: si falla alguna, no se procesa ninguna    */
  /* linea.                                                              */
  /* ------------------------------------------------------------------ */

  IF (:P_COD_PLANTILLA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar la plantilla de cuota periodica.';
    SUSPEND;
    EXIT;
  END

  IF (:P_FECHA_INICIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar la fecha de inicio.';
    SUSPEND;
    EXIT;
  END

  IF (:P_COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar el usuario que genera el alta.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM USUARIOS U WHERE U.COD_USUARIO = :P_COD_USUARIO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El usuario ' || :P_COD_USUARIO || ' no existe.';
    SUSPEND;
    EXIT;
  END

  V_LARGO = COALESCE(CHAR_LENGTH(:P_LINEAS), 0);
  IF (:V_LARGO = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'No se envio ninguna linea para procesar.';
    SUSPEND;
    EXIT;
  END

  /* Plantilla: inexistente, sin categoria, no anual o con la lista no vigente. */
  SELECT R.PLANTILLA_VALIDA, R.MOTIVO
  FROM PRV_GET_CRIPTA_INI_MANT(:P_COD_PLANTILLA, :P_FECHA_INICIO, NULL, NULL) R
  INTO :V_PLANTILLA_VALIDA, :V_MOTIVO;

  IF (:V_PLANTILLA_VALIDA = 0) THEN
  BEGIN
    MENSAJE_ERROR = :V_MOTIVO;
    SUSPEND;
    EXIT;
  END

  V_INICIAR_SIG = COALESCE(:P_INICIAR_ANIO_SIGUIENTE, 0);
  V_FECHA = :P_FECHA_INICIO - EXTRACT(DAY FROM :P_FECHA_INICIO) + 1;
  V_FECHA_ANIO_SIG = CAST((EXTRACT(YEAR FROM :V_FECHA) + 1) || '-01-01' AS DATE);
  V_FECHA_INI_MANT = IIF(:V_INICIAR_SIG = 1, :V_FECHA_ANIO_SIG, :V_FECHA);

  /* Datos de la plantilla y la categoria: mismas columnas que PROC_INSERT_CONFIG_MANT. */
  SELECT FIRST 1
    P.COD_TIPO_COMPROBANTE_EMISION,   P.COD_TALONARIO_EMISION,
    P.COD_TIPO_COMPROBANTE_FACTURA,   P.COD_TALONARIO_FACTURACION,
    P.COD_MONEDA,                     P.COD_LISTA_PRECIO_ARTICULO,
    P.MAX_EMISIONES_PENDIENTES,       P.MAX_FACTURACIONES_PENDIENTES,
    P.ES_EMISION_FACTURACION,         P.RESTRINGIR_DEUDA_SUMARIZADA,
    P.RESTRINGIR_DEUDA_DETALLADA,     P.RESTRINGIR_OMISION_DEUDA,
    P.NOTIFICAR_DEUDA,                P.PERIODO_CUOTA,
    P.TIEMPO_PERIODO_CUOTA,           P.PERIODO_EMISION,
    P.TIEMPO_PERIODO_EMISION,         P.INTERES_MORA,
    P.TIEMPO_INTERES,                 P.TIPO_INTERES,
    P.TIEMPO_PERIODO_INTERES,         P.PRIMER_VENCIMIENTO,
    P.VENCIMIENTO_DIA_HABIL,          P.TIEMPO_PERIODO_VENCIMIENTO,
    P.COD_CAT_CUOTA_PERIODICA,        P.COD_COMERCIALIZADORA,
    P.REDONDEO_FIN_MES,               P.OMITIR_GASTOS_DESCUENTOS_ZONAS,
    P.COD_ESTADO_DEUDA,               P.PERIODO_RENOVACION,
    P.TIEMPO_PERIODO_CUOTA_RENOV
  FROM PLANTILLAS_CUOTAS_PERIODICAS P
  WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = :P_COD_PLANTILLA
  INTO
    :COD_TIPO_COMPROBANTE_EMISION,   :COD_TALONARIO_EMISION,
    :COD_TIPO_COMPROBANTE_FACTURA,   :COD_TALONARIO_FACTURACION,
    :COD_MONEDA,                     :COD_LISTA_PRECIO_ARTICULO,
    :MAX_EMISIONES_PENDIENTES,       :MAX_FACTURACIONES_PENDIENTES,
    :ES_EMISION_FACTURACION,         :RESTRINGIR_DEUDA_SUMARIZADA,
    :RESTRINGIR_DEUDA_DETALLADA,     :RESTRINGIR_OMISION_DEUDA,
    :NOTIFICAR_DEUDA,                :PERIODO_CUOTA,
    :TIEMPO_PERIODO_CUOTA,           :PERIODO_EMISION,
    :TIEMPO_PERIODO_EMISION,         :INTERES_MORA,
    :TIEMPO_INTERES,                 :TIPO_INTERES,
    :TIEMPO_PERIODO_INTERES,         :PRIMER_VENCIMIENTO,
    :VENCIMIENTO_DIA_HABIL,          :TIEMPO_PERIODO_VENCIMIENTO,
    :COD_CAT_CUOTA_PERIODICA,        :COD_COMERCIALIZADORA,
    :REDONDEO_FIN_MES,               :OMITIR_GASTOS_DESCUENTOS_ZONAS,
    :COD_ESTADO_DEUDA,               :PERIODO_RENOVACION,
    :TIEMPO_PERIODO_CUOTA_RENOV;

  SELECT C.COD_ENTIDAD_XDEF
  FROM CAT_CUOTAS_PERIODICAS C
  WHERE C.COD_CAT_CUOTA_PERIODICA = :COD_CAT_CUOTA_PERIODICA
  INTO :COD_ENTIDAD_XDEF;

  /* Igual que el alta individual: un estado de deuda inactivo da de baja la configuracion en su
     misma fecha de inicio. */
  V_FECHA_BAJA = NULL;
  SELECT CASE WHEN E.ACTIVA <> 1 THEN :V_FECHA_ANIO_SIG ELSE NULL END
  FROM ESTADOS_DEUDAS E
  WHERE E.COD_ESTADO_DEUDA = :COD_ESTADO_DEUDA
  INTO :V_FECHA_BAJA;

  /* ------------------------------------------------------------------ */
  /* Lineas                                                              */
  /* ------------------------------------------------------------------ */

  V_POS = 1;
  WHILE (:V_POS <= :V_LARGO) DO
  BEGIN
    V_FIN = POSITION(ASCII_CHAR(10), :P_LINEAS, :V_POS);
    IF (:V_FIN = 0) THEN
      V_FIN = :V_LARGO + 1;

    /* Un renglon de mas de 1000 caracteres no es una linea valida: se recorta y el control de
       formato de abajo lo excluye, en vez de abortar la tanda con un error de conversion. */
    V_LINEA = TRIM(REPLACE(CAST(SUBSTRING(:P_LINEAS FROM :V_POS
                                          FOR MINVALUE(:V_FIN - :V_POS, 1000))
                                AS VARCHAR(1000)), ASCII_CHAR(13), ''));
    V_POS = :V_FIN + 1;

    IF (:V_LINEA <> '') THEN
    BEGIN
      COD_PARCELA = NULL;
      COD_PROPUESTA = NULL;
      UBICACION = NULL;
      CONTRATO = NULL;
      COD_CONFIGURACION = NULL;
      PROCESADA = 0;
      RESULTADO = 0;
      MENSAJE_ERROR = '';

      /* Bloque de la linea: todo lo que escribe queda dentro, y WHEN ANY deshace solo esto. */
      BEGIN
        /* Formato COD_PARCELA;COD_PROPUESTA;PRIMER_CARGO */
        V_SEP1 = POSITION(';', :V_LINEA);
        V_SEP2 = IIF(:V_SEP1 > 0, POSITION(';', :V_LINEA, :V_SEP1 + 1), 0);

        IF (:V_SEP1 = 0 OR :V_SEP2 = 0 OR CHAR_LENGTH(:V_LINEA) > 150) THEN
          MENSAJE_ERROR = 'Linea con formato invalido: "' || SUBSTRING(:V_LINEA FROM 1 FOR 100) || '".';
        ELSE
        BEGIN
          V_TXT_PAR = TRIM(SUBSTRING(:V_LINEA FROM 1 FOR :V_SEP1 - 1));
          V_TXT_PRO = TRIM(SUBSTRING(:V_LINEA FROM :V_SEP1 + 1 FOR :V_SEP2 - :V_SEP1 - 1));
          V_TXT_IMP = TRIM(SUBSTRING(:V_LINEA FROM :V_SEP2 + 1));

          IF (:V_TXT_PAR NOT SIMILAR TO '[0-9]+'
              OR :V_TXT_PRO NOT SIMILAR TO '[0-9]+'
              OR :V_TXT_IMP NOT SIMILAR TO '[0-9]+([.][0-9]{1,3})?') THEN
            MENSAJE_ERROR = 'Linea con formato invalido: "' || SUBSTRING(:V_LINEA FROM 1 FOR 100) || '".';
        END

        IF (:MENSAJE_ERROR = '') THEN
        BEGIN
          COD_PARCELA = CAST(:V_TXT_PAR AS INTEGER);
          COD_PROPUESTA = CAST(:V_TXT_PRO AS INTEGER);
          V_PRIMER_CARGO = CAST(:V_TXT_IMP AS DECIMAL(18, 3));

          /* Con "Iniciar el anio siguiente" no hay primer cargo, venga lo que venga. */
          IF (:V_INICIAR_SIG = 1) THEN
            V_PRIMER_CARGO = 0;

          /* Revalidacion (duplicados, estado del contrato, precontrato, precio). Incluye las
             lineas ya procesadas en esta misma tanda: una cripta repetida en el BLOB se excluye
             como "ya tiene el mantenimiento iniciado". */
          SELECT R.UBICACION, R.CONTRATO, R.COD_CLIENTE, R.PRECIO_ANUAL, R.ES_CANDIDATA,
                 R.PUEDE_GENERAR, R.COD_PRE_CONTRATO, R.ORDEN_PRE_CONTRATO, R.MOTIVO
          FROM PRV_GET_CRIPTA_INI_MANT(:P_COD_PLANTILLA, :P_FECHA_INICIO, :COD_PARCELA,
                                       :COD_PROPUESTA) R
          INTO :UBICACION, :CONTRATO, :V_COD_CLIENTE, :V_PRECIO_ANUAL, :V_ES_CANDIDATA,
               :V_PUEDE_GENERAR, :V_COD_PRE_CONT, :V_ORDEN_PRE_CONT, :V_MOTIVO;

          IF (:V_PUEDE_GENERAR = 0) THEN
            MENSAJE_ERROR = :V_MOTIVO;
          ELSE IF (:V_COD_CLIENTE IS NULL) THEN
            MENSAJE_ERROR = 'El contrato no tiene un cliente titular.';
          ELSE IF (:V_INICIAR_SIG = 0 AND :V_PRIMER_CARGO <= 0) THEN
            MENSAJE_ERROR = 'El primer cargo tiene que ser mayor a 0 (o marcar "Iniciar el anio siguiente").';
          ELSE
          BEGIN
            /* TR_PRE_CONTRATOS_ARTICULOS_BI: sin LEGAJO_PROPUESTA en el detalle y con
               FECHA_VALIDO en el precontrato, el UPDATE de abajo generaria la propuesta del
               precontrato. Se excluye en vez de disparar ese efecto. */
            V_LEGAJO = NULL;
            V_FECHA_VALIDO = NULL;
            SELECT MAX(PCA2.LEGAJO_PROPUESTA)
            FROM PRE_CONTRATOS_ARTICULOS PCA
            INNER JOIN PRE_CONTRATOS_ARTICULOS PCA2 ON PCA2.COD_CONTRATO = PCA.COD_CONTRATO
                                                   AND PCA2.COD_CONTRATO_DET = PCA.COD_CONTRATO_DET
            WHERE PCA.COD_CONTRATO = :V_COD_PRE_CONT
              AND PCA.ORDEN = :V_ORDEN_PRE_CONT
            INTO :V_LEGAJO;

            SELECT PC.FECHA_VALIDO
            FROM PRE_CONTRATOS PC
            WHERE PC.COD_CONTRATO = :V_COD_PRE_CONT
            INTO :V_FECHA_VALIDO;

            IF (:V_LEGAJO IS NULL AND :V_FECHA_VALIDO IS NOT NULL) THEN
              MENSAJE_ERROR = 'El detalle del precontrato no tiene legajo de propuesta: registrar ' ||
                              'el inicio del mantenimiento dispararia la generacion de la propuesta.';
          END

          IF (:MENSAJE_ERROR = '') THEN
          BEGIN
            /* ---------------- Escrituras de la linea ---------------- */
            /* Mismas tablas, columnas y generador que PROC_INSERT_CONFIG_MANT (alta individual,
               111741591). Difieren solo las reglas de fecha y precio de la Decision 5. */
            COD_CONFIGURACION = GEN_ID(GEN_CONFIG_CUOTAS_PERIODICAS, 1);

            V_LEGAJO_PARCELA = NULL;
            SELECT PA.LEGAJO FROM PARCELA PA WHERE PA.COD_PARCELA = :COD_PARCELA
            INTO :V_LEGAJO_PARCELA;

            INSERT INTO CONFIG_CUOTAS_PERIODICAS (  FECHA_BAJA,
              COD_CONFIGURACION               ,  COD_CAT_CUOTA_PERIODICA         ,
              COD_CLIENTE                     ,  COD_USUARIO                     ,
              COD_MONEDA                      ,  COD_TIPO_COMPROBANTE_EMISION    ,
              COD_TALONARIO_EMISION           ,  COD_TIPO_COMPROBANTE_FACTURA    ,
              COD_TALONARIO_FACTURACION       ,  COD_MEDIO_COBRO                 ,
              COD_LISTA_PRECIO_ARTICULO       ,  COD_PROPUESTA                   ,
              DESCRIPCION                     ,  FECHA_INICIO                    ,
              SUSPENDIDO_HASTA                ,  MAXIMA_EMISIONES_PENDIENTES     ,
              MAXIMA_FACTURACIONES_PENDIENTES ,  ES_EMISION_FACTURACION          ,
              RESTRINGIR_DEUDA_SUMARIZADA     ,  RESTRINGIR_DEUDA_DETALLADA      ,
              RESTRINGIR_OMISION_DEUDA        ,  NOTIFICAR_DEUDA                 ,
              OMITIR_GASTOS_DESCUENTOS_ZONAS  ,  IMPORTE                         ,
              PERIODO_CUOTA                   ,  TIEMPO_PERIODO_CUOTA            ,
              PERIODO_EMISION                 ,  TIEMPO_PERIODO_EMISION          ,
              INTERES_MORA                    ,  TIEMPO_INTERES                  ,
              TIPO_INTERES                    ,  TIEMPO_PERIODO_INTERES          ,
              PRIMER_VENCIMIENTO              ,  VENCIMIENTO_DIA_HABIL           ,
              DIAS_GRACIA                     ,  COD_COMERCIALIZADORA            ,
              COD_TALONARIO                   ,  NRO_COMPROBANTE                 ,
              TIEMPO_PERIODO_VENCIMIENTO      ,  PRIMER_CUOTA                    ,
              REDONDEO_FIN_MES                ,  USAR_PRECIOS_CATEGORIA          ,
              COD_VENDEDOR                    ,  COD_ESTADO_DEUDA                ,
              COD_SUCURSAL                    ,  COD_CAMPANIA_VENTA              ,
              PERIODO_RENOVACION              ,  TIEMPO_PERIODO_CUOTA_RENOV      ,
              COD_ENTIDAD_CONVENIO            ,  COD_SUCURSAL_DESTINO
            ) VALUES (  :V_FECHA_BAJA,
              :COD_CONFIGURACION               ,  :COD_CAT_CUOTA_PERIODICA         ,
              :V_COD_CLIENTE                   ,  :P_COD_USUARIO                   ,
              :COD_MONEDA                      ,  :COD_TIPO_COMPROBANTE_EMISION    ,
              :COD_TALONARIO_EMISION           ,  :COD_TIPO_COMPROBANTE_FACTURA    ,
              :COD_TALONARIO_FACTURACION       ,  NULL                             ,
              :COD_LISTA_PRECIO_ARTICULO       ,  :COD_PROPUESTA                   ,
              /* Mismo concepto por defecto que el alta individual
                 (ALTA_CUOTAS_descripcionPorDefecto): legajo de la parcela, VARCHAR(50). */
              SUBSTRING('Mantenimiento PARC: ' || COALESCE(:V_LEGAJO_PARCELA, :UBICACION, '')
                        FROM 1 FOR 50),
                                                  :V_FECHA_ANIO_SIG                ,
              NULL                             ,  :MAX_EMISIONES_PENDIENTES        ,
              :MAX_FACTURACIONES_PENDIENTES    ,  :ES_EMISION_FACTURACION          ,
              :RESTRINGIR_DEUDA_SUMARIZADA     ,  :RESTRINGIR_DEUDA_DETALLADA      ,
              :RESTRINGIR_OMISION_DEUDA        ,  :NOTIFICAR_DEUDA                 ,
              :OMITIR_GASTOS_DESCUENTOS_ZONAS  ,  :V_PRECIO_ANUAL                  ,
              :PERIODO_CUOTA                   ,  :TIEMPO_PERIODO_CUOTA            ,
              :PERIODO_EMISION                 ,  :TIEMPO_PERIODO_EMISION          ,
              :INTERES_MORA                    ,  :TIEMPO_INTERES                  ,
              :TIPO_INTERES                    ,  :TIEMPO_PERIODO_INTERES          ,
              :PRIMER_VENCIMIENTO              ,  :VENCIMIENTO_DIA_HABIL           ,
              0                                ,  :COD_COMERCIALIZADORA            ,
              NULL                             ,  NULL                             ,
              :TIEMPO_PERIODO_VENCIMIENTO      ,  :V_FECHA_ANIO_SIG                ,
              :REDONDEO_FIN_MES                ,  0 /* USAR_PRECIOS_CATEGORIA */   ,
              NULL                             ,  :COD_ESTADO_DEUDA                ,
              NULL                             ,  NULL                             ,
              :PERIODO_RENOVACION              ,  :TIEMPO_PERIODO_CUOTA_RENOV      ,
              :COD_ENTIDAD_XDEF                ,  NULL
            );

            /* Un articulo por servicio vigente de la categoria, con su precio de lista. El
               privado ya garantizo que todos tienen precio. */
            FOR
              SELECT S.COD_SERVICIO,
                     (SELECT MAX(D.PRECIO_VENTA)
                      FROM DET_LISTAS_PRECIOS_ARTICULOS D
                      WHERE D.COD_LISTA_PRECIO_ARTICULO = :COD_LISTA_PRECIO_ARTICULO
                        AND D.COD_ARTICULO = S.COD_SERVICIO)
              FROM CAT_CUOTAS_SERVICIOS S
              WHERE S.COD_CAT_CUOTA_PERIODICA = :COD_CAT_CUOTA_PERIODICA
                AND :V_FECHA BETWEEN S.FECHA_DESDE AND COALESCE(S.FECHA_HASTA, :V_FECHA)
              INTO :V_COD_SERVICIO, :V_PRECIO_SERV
            DO
            BEGIN
              INSERT INTO CUOTAS_PERIODICAS_SERVICIOS (IMPORTE, COD_SERVICIO, COD_CONFIGURACION)
              VALUES (:V_PRECIO_SERV, :V_COD_SERVICIO, :COD_CONFIGURACION);
            END

            INSERT INTO CONFIG_CUOTAS_PER_FECHAIMPORTE (COD_CONFIGURACION, FECHA_DESDE, IMPORTE)
            VALUES (:COD_CONFIGURACION, :V_FECHA_ANIO_SIG, :V_PRECIO_ANUAL);

            IF (:V_INICIAR_SIG = 0) THEN
            BEGIN
              /* Mismo INSERT que PROC_INSERT_CONFIG_MANT: PUNITORIO, GASTOS, DESCUENTO y ANULADO
                 quedan en 0 por el DEFAULT de sus dominios (T_MONEDA, T_BOOLEAN). Como alli,
                 la cuota vence el ultimo dia del periodo que cubre (aca, el 31/12). */
              INSERT INTO CUOTAS_PERIODICAS (
                COD_CONFIGURACION           ,  CUOTA                       ,
                PAGO                        ,  FECHA_CUOTA                 ,
                FECHA_HASTA                 ,  FECHA_VENCIMIENTO           ,
                MONTO                         )
              VALUES (:COD_CONFIGURACION, 1, 1,
                :V_FECHA, :V_FECHA_ANIO_SIG - 1,
                :V_FECHA_ANIO_SIG - 1, :V_PRIMER_CARGO);
            END

            UPDATE PRE_CONTRATOS_ARTICULOS PCA
            SET PCA.FECHA_INICIO_MANTENCION = :V_FECHA_INI_MANT
            WHERE PCA.COD_CONTRATO = :V_COD_PRE_CONT
              AND PCA.ORDEN = :V_ORDEN_PRE_CONT;

            /* MENSAJES_CLIENTES.COD_CONFIGURACION no existe en Tepic (existe en DESARROLLO): el
               codigo de la configuracion va dentro del texto, para poder identificar el aviso
               en un rollback sin depender de esa columna. */
            INSERT INTO MENSAJES_CLIENTES (COD_CLIENTE, FECHA_HORA, COD_CATEGORIA_MENSAJE,
                                           COD_USUARIO, MENSAJE, LEIDO)
            VALUES (:V_COD_CLIENTE, CURRENT_DATE, 0, :P_COD_USUARIO,
                    'Alta masiva de mantenimiento de cripta (configuracion ' || :COD_CONFIGURACION || ')',
                    0);

            PROCESADA = 1;
            RESULTADO = 1;
          END
        END

        IF (:PROCESADA = 0) THEN
          COD_CONFIGURACION = NULL;

        WHEN ANY DO
        BEGIN
          /* Firebird 3 no expone el texto del error: el motivo es generico con GDSCODE. Lo que
             escribio esta linea ya se deshizo (savepoint del bloque). */
          PROCESADA = 0;
          RESULTADO = 0;
          COD_CONFIGURACION = NULL;
          MENSAJE_ERROR = 'Error inesperado al procesar la linea (GDSCODE ' || GDSCODE || ').';
        END
      END

      SUSPEND;
    END
  END
END^

SET TERM ; ^
