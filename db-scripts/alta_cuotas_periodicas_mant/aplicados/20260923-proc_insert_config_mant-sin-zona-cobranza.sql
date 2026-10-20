/* ============================================================================
   PENDIENTE DE CONFIRMACIÓN — no ejecutar sin validación explícita del
   desarrollador.
   ============================================================================

   Change OpenSpec : dm-tarea-6063-config-mant-sin-zona-cobranza (tarea JKmate #6063)
   Formulario      : abm/alta_cuotas_periodicas_mant (111741591)
   Objeto          : PROC_INSERT_CONFIG_MANT  (CREATE OR ALTER, misma firma)
   Fecha           : 2026-09-23

   MOTIVO
   ------
   Cuando no se informa COD_MEDIO_COBRO, el SP crea un medio de cobro sobre
   COALESCE(CAT_CUOTAS_PERIODICAS.COD_ZONA_COBRANZA_X_DEFECTO, 10). La zona 10
   no existe. La V11 de la version flujo-completo ya cortaba el caso, pero
   validando la existencia de ese fallback: el mensaje menciona una "zona 10"
   que nadie configuro, y si algun dia se crea la zona 10 las categorias sin
   zona la usarian en silencio.

   CAMBIO (unico diff contra proc_insert_config_mant-rollback-6063.sql)
   ------
   - V11: IF (COD_MEDIO_COBRO IS NULL AND COD_ZONA_COBRANZA_X_DEFECTO IS NULL)
     -> RESULTADO = 0 + MENSAJE_ERROR que nombra la categoria. Sin EXISTS contra
     ZONA_COBRANZA (FK_CAT_CUOTAS_PERIODICAS12 garantiza que una zona informada
     existe).
   - PROC_INSERT_MEDIOS_COBROS_API recibe COD_ZONA_COBRANZA_X_DEFECTO directo.
   - Se elimina la variable ZONA_COBRANZA_A_USAR y el literal 10.
   - Encabezado: comentario de V11 y "Ultima modificacion".
   Firma sin cambios: 11 entradas, salidas COD_CONFIGURACION/RESULTADO/MENSAJE_ERROR.

   IMPACTO
   -------
   Unico consumidor (JKMT_DONDE_SE_USA): webservice PROC_INSERT_CONFIG_MANT
   (111741576) -> abm/alta_cuotas_periodicas_mant, BTN_GENERAR_CLICK. Riesgo
   MEDIO (solo logica interna). Ese evento ya lee RESULTADO/MENSAJE_ERROR y
   bloquea en JS el envio sin medio de cobro.

   COORDINACION
   ------------
   El change ap-alta-cuotas-periodicas-mant-flujo-completo (APELAEZ) es dueno
   de la version base de este SP: si se re-despliega su script despues de este,
   pisa la correccion. Antes de aplicar en Honduras, verificar que el SP alli
   sea la misma version base y que exista FK_CAT_CUOTAS_PERIODICAS12.

   ROLLBACK
   --------
   proc_insert_config_mant-rollback-6063.sql
   ============================================================================ */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INSERT_CONFIG_MANT (
    COD_CLIENTE INTEGER,
    COD_SUCURSAL INTEGER,
    COD_VENDEDOR INTEGER,
    COD_PLANTILLA_CUOTA_PER INTEGER,
    FECHA_INICIO DATE,
    IMPORTE_CUOTA DOUBLE PRECISION,
    COD_USUARIO INTEGER,
    COD_MEDIO_COBRO INTEGER,
    COD_PROPUESTA INTEGER,
    COD_CAT_CUOTA_PERIODICA INTEGER,
    DESCRIPCION VARCHAR(50)
)
RETURNS (
    COD_CONFIGURACION INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
/* Nombre: PROC_INSERT_CONFIG_MANT
     Descripcion: alta de una configuracion de cuota periodica de mantenimiento desde el
       formulario web abm/alta_cuotas_periodicas_mant (proceso 111741591). Registra
       CONFIG_CUOTAS_PERIODICAS, CUOTAS_PERIODICAS_SERVICIOS, la primera cuota en
       CUOTAS_PERIODICAS, el historial de precios en CONFIG_CUOTAS_PER_FECHAIMPORTE y el aviso
       en MENSAJES_CLIENTES.
     Ultima modificacion: 2026-09-23 -- tarea JKmate 6063, change
       dm-tarea-6063-config-mant-sin-zona-cobranza: V11 exige zona de cobranza por defecto
       configurada en la categoria cuando no se informa medio de cobro (sin zona de reemplazo).
       Anterior: 2026-09-21 -- change ap-alta-cuotas-periodicas-mant-flujo-completo,
       mes de la primera cuota por precompilador (ver design.md, Decision 11). */

  DECLARE VARIABLE COD_CAMPANIA_VENTA INTEGER;
  DECLARE VARIABLE COEFICIENTE DOUBLE PRECISION;
  DECLARE VARIABLE CANT_DIAS_PER DOUBLE PRECISION;
  DECLARE VARIABLE CANT_DIAS_PERCUO DOUBLE PRECISION;
  DECLARE VARIABLE COD_AFILIADO INTEGER;
  DECLARE VARIABLE COD_ZONA_COBRANZA_X_DEFECTO INTEGER;
  DECLARE VARIABLE COD_ARTICULO VARCHAR(50);

  DECLARE VARIABLE IMPORTE_AUX DOUBLE PRECISION;
  DECLARE VARIABLE IMPORTE DOUBLE PRECISION;

  DECLARE VARIABLE COD_COMERCIALIZADORA INTEGER;

  DECLARE VARIABLE DIA_CONTRATO INTEGER;
  DECLARE VARIABLE FECHA_BAJA DATE;
  DECLARE VARIABLE PROX_BASE_PERIODO_CUOTA DATE;
  DECLARE VARIABLE FECHA_ING DATE;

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
  DECLARE VARIABLE FACTURAR_GASTOS_FIJOS          INTEGER;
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
  DECLARE VARIABLE REDONDEO_FIN_MES               INTEGER;
  DECLARE VARIABLE OMITIR_GASTOS_DESCUENTOS_ZONAS INTEGER;
  DECLARE VARIABLE USAR_PRECIOS_CATEGORIA         INTEGER;
  DECLARE VARIABLE COD_ESTADO_DEUDA               INTEGER;

  /* Categoria efectiva del alta: la que mando el formulario, o la de la plantilla si no mando
     ninguna. Antes esta variable se llamaba COD_CAT_CUOTA_PERIODICA; se renombro porque ese
     nombre pasa a ser el del parametro de entrada. */
  DECLARE VARIABLE COD_CAT_EFECTIVA                INTEGER;
  DECLARE VARIABLE CON_COTITULARES                 INTEGER;
  DECLARE VARIABLE DESCRIPCION_FINAL               VARCHAR(50);

  /* Fecha sobre la que se calcula el mes de la primera cuota: FECHA_ING, o FECHA_ING + 1 mes
     donde el precompilador PRJ_HONDURAS este activo. */
  DECLARE VARIABLE BASE_PRIMERA_CUOTA              DATE;

  DECLARE VARIABLE FECHA_CUOTA DATE;
  DECLARE VARIABLE FECHA_HASTA DATE;
  DECLARE VARIABLE EDAD INTEGER;
  DECLARE VARIABLE FECHA_HAB TIMESTAMP;

  DECLARE VARIABLE BASE_PERIODO_EMISION            DATE;
  DECLARE VARIABLE BASE_PERIODO_CUOTA              DATE;
  DECLARE VARIABLE PERMITE_PAGO_DISCONTINUO        INTEGER;
  DECLARE VARIABLE DIA_CORTE                       INTEGER;
  DECLARE VARIABLE MESES_BONFICADOS                INTEGER;
  DECLARE VARIABLE USAR_FECHA_BASE_FIJA            INTEGER;
  DECLARE VARIABLE INSTITUCIONAL                   INTEGER;
  DECLARE VARIABLE CAMPO_CALCULO_FECHA_VENCIMIENTO VARCHAR(17);
  DECLARE VARIABLE CAT_PERIODO_VENCIMIENTO         INTEGER;
  DECLARE VARIABLE CAT_TIEMPO_PERIODO_VENCIMIENTO  VARCHAR(20);
  DECLARE VARIABLE COEFICIENTE_DESC                NUMERIC(12,3);
  DECLARE VARIABLE COEFICIENTE_RECARGO             NUMERIC(12,3);
  DECLARE VARIABLE COD_ENTIDAD_XDEF                INTEGER;

  DECLARE VARIABLE COD_SERVICIO                    VARCHAR(50);
  DECLARE VARIABLE PERIODO_RENOVACION              INTEGER;
  DECLARE VARIABLE TIEMPO_PERIODO_CUOTA_RENOV      VARCHAR(40);
  DECLARE VARIABLE BASE DATE;

  DECLARE VARIABLE NRO_COMPROBANTE VARCHAR(15);

BEGIN
  COD_CONFIGURACION = NULL;
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  /* ------------------------------------------------------------------ */
  /* Validaciones de parametros (V1 a V9). Todas antes de escribir nada. */
  /* ------------------------------------------------------------------ */

  IF (:COD_CLIENTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar el cliente.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM CLIENTES C WHERE C.COD_CLIENTE = :COD_CLIENTE)) THEN
  BEGIN
    MENSAJE_ERROR = 'El cliente ' || :COD_CLIENTE || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:COD_USUARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar el usuario que genera el alta.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM USUARIOS U WHERE U.COD_USUARIO = :COD_USUARIO)) THEN
  BEGIN
    MENSAJE_ERROR = 'El usuario ' || :COD_USUARIO || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:FECHA_INICIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar la fecha de la primera cuota.';
    SUSPEND;
    EXIT;
  END

  IF (:COD_PLANTILLA_CUOTA_PER IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta indicar la plantilla de cuota periodica.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM PLANTILLAS_CUOTAS_PERIODICAS P WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = :COD_PLANTILLA_CUOTA_PER)) THEN
  BEGIN
    MENSAJE_ERROR = 'La plantilla de cuota periodica ' || :COD_PLANTILLA_CUOTA_PER || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_SUCURSAL IS NOT NULL) AND (NOT EXISTS (SELECT 1 FROM SUCURSALES S WHERE S.COD_SUCURSAL = :COD_SUCURSAL))) THEN
  BEGIN
    MENSAJE_ERROR = 'La sucursal ' || :COD_SUCURSAL || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_PROPUESTA IS NOT NULL) AND (NOT EXISTS (SELECT 1 FROM PROPUESTA P WHERE P.COD_PROPUESTA = :COD_PROPUESTA))) THEN
  BEGIN
    MENSAJE_ERROR = 'La propuesta ' || :COD_PROPUESTA || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_VENDEDOR IS NOT NULL) AND (NOT EXISTS (SELECT 1 FROM VENDEDOR V WHERE V.COD_VENDEDOR = :COD_VENDEDOR))) THEN
  BEGIN
    MENSAJE_ERROR = 'El vendedor ' || :COD_VENDEDOR || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_MEDIO_COBRO IS NOT NULL) AND (NOT EXISTS (SELECT 1 FROM MEDIOS_COBROS M WHERE M.COD_MEDIO_COBRO = :COD_MEDIO_COBRO))) THEN
  BEGIN
    MENSAJE_ERROR = 'El medio de cobro ' || :COD_MEDIO_COBRO || ' no existe.';
    SUSPEND;
    EXIT;
  END

  /* V9: el medio de cobro tiene que ser del mismo cliente al que se le da de alta el
     mantenimiento. Ver design.md, "Medio de cobro del cliente equivocado". */
  IF ((:COD_MEDIO_COBRO IS NOT NULL) AND
      (NOT EXISTS (SELECT 1 FROM MEDIOS_COBROS M
                   WHERE M.COD_MEDIO_COBRO = :COD_MEDIO_COBRO
                     AND M.COD_CLIENTE = :COD_CLIENTE))) THEN
  BEGIN
    MENSAJE_ERROR = 'El medio de cobro ' || :COD_MEDIO_COBRO ||
                    ' pertenece a otro cliente, no al cliente ' || :COD_CLIENTE || '.';
    SUSPEND;
    EXIT;
  END

  /* ------------------------------------------------------------------ */
  /* Lectura de plantilla y resolucion de la categoria efectiva.         */
  /* ------------------------------------------------------------------ */

  SELECT FIRST 1
    COD_TIPO_COMPROBANTE_EMISION   ,      COD_TALONARIO_EMISION          ,
    COD_TIPO_COMPROBANTE_FACTURA   ,      COD_TALONARIO_FACTURACION      ,
    COD_MONEDA                     ,      COD_LISTA_PRECIO_ARTICULO      ,
    MAX_EMISIONES_PENDIENTES       ,      MAX_FACTURACIONES_PENDIENTES   ,
    ES_EMISION_FACTURACION         ,      RESTRINGIR_DEUDA_SUMARIZADA    ,
    RESTRINGIR_DEUDA_DETALLADA     ,      RESTRINGIR_OMISION_DEUDA       ,
    NOTIFICAR_DEUDA                ,      FACTURAR_GASTOS_FIJOS          ,
    PERIODO_CUOTA                  ,      TIEMPO_PERIODO_CUOTA           ,
    PERIODO_EMISION                ,      TIEMPO_PERIODO_EMISION         ,
    INTERES_MORA                   ,      TIEMPO_INTERES                 ,
    TIPO_INTERES                   ,      TIEMPO_PERIODO_INTERES         ,
    PRIMER_VENCIMIENTO             ,      VENCIMIENTO_DIA_HABIL          ,
    TIEMPO_PERIODO_VENCIMIENTO     ,      COD_CAT_CUOTA_PERIODICA        ,
    COD_COMERCIALIZADORA           ,      REDONDEO_FIN_MES               ,
    OMITIR_GASTOS_DESCUENTOS_ZONAS ,      USAR_PRECIOS_CATEGORIA         ,
    COD_ESTADO_DEUDA               ,      PERIODO_RENOVACION             ,
    TIEMPO_PERIODO_CUOTA_RENOV
  FROM PLANTILLAS_CUOTAS_PERIODICAS P
  WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = :COD_PLANTILLA_CUOTA_PER
  INTO
    :COD_TIPO_COMPROBANTE_EMISION   ,      :COD_TALONARIO_EMISION          ,
    :COD_TIPO_COMPROBANTE_FACTURA   ,      :COD_TALONARIO_FACTURACION      ,
    :COD_MONEDA                     ,      :COD_LISTA_PRECIO_ARTICULO      ,
    :MAX_EMISIONES_PENDIENTES       ,      :MAX_FACTURACIONES_PENDIENTES   ,
    :ES_EMISION_FACTURACION         ,      :RESTRINGIR_DEUDA_SUMARIZADA    ,
    :RESTRINGIR_DEUDA_DETALLADA     ,      :RESTRINGIR_OMISION_DEUDA       ,
    :NOTIFICAR_DEUDA                ,      :FACTURAR_GASTOS_FIJOS          ,
    :PERIODO_CUOTA                  ,      :TIEMPO_PERIODO_CUOTA           ,
    :PERIODO_EMISION                ,      :TIEMPO_PERIODO_EMISION         ,
    :INTERES_MORA                   ,      :TIEMPO_INTERES                 ,
    :TIPO_INTERES                   ,      :TIEMPO_PERIODO_INTERES         ,
    :PRIMER_VENCIMIENTO             ,      :VENCIMIENTO_DIA_HABIL          ,
    :TIEMPO_PERIODO_VENCIMIENTO     ,      :COD_CAT_EFECTIVA               ,
    :COD_COMERCIALIZADORA           ,      :REDONDEO_FIN_MES               ,
    :OMITIR_GASTOS_DESCUENTOS_ZONAS ,      :USAR_PRECIOS_CATEGORIA         ,
    :COD_ESTADO_DEUDA               ,      :PERIODO_RENOVACION             ,
    :TIEMPO_PERIODO_CUOTA_RENOV     ;

  /* Categoria efectiva: la elegida por el operador gana sobre la de la plantilla. */
  COD_CAT_EFECTIVA = COALESCE(:COD_CAT_CUOTA_PERIODICA, :COD_CAT_EFECTIVA);

  /* ------------------------------------------------------------------ */
  /* Validaciones de categoria y de negocio (V10 a V14).                 */
  /* ------------------------------------------------------------------ */

  IF (:COD_CAT_EFECTIVA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No se pudo determinar la categoria de la cuota periodica: no se envio una ' ||
                    'y la plantilla ' || :COD_PLANTILLA_CUOTA_PER || ' no tiene ninguna asociada.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM CAT_CUOTAS_PERIODICAS C
                  WHERE C.COD_CAT_CUOTA_PERIODICA = :COD_CAT_EFECTIVA)) THEN
  BEGIN
    MENSAJE_ERROR = 'La categoria de cuota periodica ' || :COD_CAT_EFECTIVA || ' no existe.';
    SUSPEND;
    EXIT;
  END

  SELECT
    BASE_PERIODO_EMISION , BASE_PERIODO_CUOTA   ,
    PERMITE_PAGO_DISCONTINUO  ,  DIA_CORTE                       ,
    MESES_BONFICADOS                ,  USAR_FECHA_BASE_FIJA            ,
    INSTITUCIONAL                   ,  CAMPO_CALCULO_FECHA_VENCIMIENTO ,
    CAT_PERIODO_VENCIMIENTO         ,  CAT_TIEMPO_PERIODO_VENCIMIENTO  ,
    COEFICIENTE_DESC                ,  COEFICIENTE_RECARGO             ,
    COD_ENTIDAD_XDEF       ,  C.COD_ZONA_COBRANZA_X_DEFECTO   ,
    C.CON_COTITULARES
  FROM CAT_CUOTAS_PERIODICAS C
  WHERE C.COD_CAT_CUOTA_PERIODICA = :COD_CAT_EFECTIVA
  INTO
    :BASE_PERIODO_EMISION , :BASE_PERIODO_CUOTA   ,
    :PERMITE_PAGO_DISCONTINUO  ,  :DIA_CORTE                       ,
    :MESES_BONFICADOS                ,  :USAR_FECHA_BASE_FIJA            ,
    :INSTITUCIONAL                   ,  :CAMPO_CALCULO_FECHA_VENCIMIENTO ,
    :CAT_PERIODO_VENCIMIENTO         ,  :CAT_TIEMPO_PERIODO_VENCIMIENTO  ,
    :COEFICIENTE_DESC                ,  :COEFICIENTE_RECARGO             ,
    :COD_ENTIDAD_XDEF            ,:COD_ZONA_COBRANZA_X_DEFECTO ,
    :CON_COTITULARES ;

  /* V11: si no hay medio de cobro, el SP crea uno con PROC_INSERT_MEDIOS_COBROS_API sobre la
     zona de cobranza por defecto de la categoria. Si la categoria no la tiene configurada, no hay
     zona valida sobre la cual crearlo y se corta: no se usa ninguna zona de reemplazo.
     No hace falta validar que la zona exista: FK_CAT_CUOTAS_PERIODICAS12 lo garantiza. */
  IF ((:COD_MEDIO_COBRO IS NULL) AND (:COD_ZONA_COBRANZA_X_DEFECTO IS NULL)) THEN
  BEGIN
    MENSAJE_ERROR = 'No se indico un medio de cobro y la categoria ' || :COD_CAT_EFECTIVA ||
                    ' no tiene configurada una zona de cobranza por defecto. Seleccione o cree un ' ||
                    'medio de cobro para el cliente.';
    SUSPEND;
    EXIT;
  END

  /* V12 [OPINADA]: el alta de mantenimiento no soporta cotitulares
     (CONFIG_CUOTA_PER_CLIENTES esta comentado mas abajo y el formulario no los carga). Antes que
     generar una configuracion invalida en silencio, se corta. */
  IF (COALESCE(:CON_COTITULARES, 0) = 1) THEN
  BEGIN
    MENSAJE_ERROR = 'La categoria ' || :COD_CAT_EFECTIVA || ' requiere cotitulares y el alta de ' ||
                    'cuotas de mantenimiento no los soporta.';
    SUSPEND;
    EXIT;
  END

  /* V13 [OPINADA]: sin servicios vigentes el importe resultante seria 0. */
  IF (NOT EXISTS (SELECT 1 FROM CAT_CUOTAS_SERVICIOS C
                  WHERE C.COD_CAT_CUOTA_PERIODICA = :COD_CAT_EFECTIVA
                    AND :FECHA_INICIO BETWEEN C.FECHA_DESDE
                                          AND COALESCE(C.FECHA_HASTA, '01/01/2100'))) THEN
  BEGIN
    MENSAJE_ERROR = 'La categoria ' || :COD_CAT_EFECTIVA || ' no tiene servicios vigentes a la ' ||
                    'fecha de inicio indicada, por lo que el importe de la cuota seria 0.';
    SUSPEND;
    EXIT;
  END

  /* V14 [OPINADA]: backstop del control anti-duplicado, solo para el camino con propuesta. */
  IF ((:COD_PROPUESTA IS NOT NULL) AND
      (EXISTS (SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS CC
               WHERE CC.COD_PROPUESTA = :COD_PROPUESTA
                 AND CC.COD_CAT_CUOTA_PERIODICA = :COD_CAT_EFECTIVA))) THEN
  BEGIN
    MENSAJE_ERROR = 'La propuesta ' || :COD_PROPUESTA || ' ya tiene una cuota periodica de la ' ||
                    'categoria ' || :COD_CAT_EFECTIVA || '.';
    SUSPEND;
    EXIT;
  END

  /* ------------------------------------------------------------------ */
  /* Pasadas todas las validaciones, se genera el alta.                  */
  /* ------------------------------------------------------------------ */

  RESULTADO = 1;

  COD_CONFIGURACION = GEN_ID(GEN_CONFIG_CUOTAS_PERIODICAS, 1);
  FECHA_ING = :FECHA_INICIO;

  SELECT CASE WHEN E.ACTIVA <>1 THEN :FECHA_INICIO ELSE NULL END
  FROM ESTADOS_DEUDAS E
  WHERE E.COD_ESTADO_DEUDA = :COD_ESTADO_DEUDA
  INTO :FECHA_BAJA;

  IMPORTE = 0;
  FECHA_CUOTA = (SELECT FECHA_RESULTADO FROM FIRSTDAY  (:FECHA_INICIO));

  DIA_CONTRATO =  EXTRACT (DAY FROM :FECHA_INICIO);

  IF(:MESES_BONFICADOS IS NULL) THEN
  BEGIN
    MESES_BONFICADOS = 0;
  END

  IF (:DIA_CONTRATO > :DIA_CORTE) THEN
  BEGIN
    MESES_BONFICADOS = :MESES_BONFICADOS +1;
  END

  IF (:MESES_BONFICADOS >0) THEN
  BEGIN
    SELECT FECHA_RES
    FROM INCREMENTAR_FECHA(:FECHA_INICIO,'Mes',:MESES_BONFICADOS)
    INTO :FECHA_INICIO;
  END

  FECHA_CUOTA = (SELECT FECHA_RESULTADO FROM FIRSTDAY  (:FECHA_INICIO));

  /* La descripcion la escribe el operador. El 'SOL.' || NOMBRE queda solo como fallback para no
     violar el NOT NULL de CONFIG_CUOTAS_PERIODICAS.DESCRIPCION si llega en NULL. */
  SELECT 'SOL.' || NOMBRE  , EDAD FROM CLIENTES WHERE COD_CLIENTE =:COD_CLIENTE
  INTO :DESCRIPCION_FINAL , :EDAD;

  DESCRIPCION_FINAL = COALESCE(:DESCRIPCION, :DESCRIPCION_FINAL);

  IF(:COD_MEDIO_COBRO IS NULL) THEN
  BEGIN
     SELECT *
     FROM PROC_INSERT_MEDIOS_COBROS_API (:COD_CLIENTE, :COD_ZONA_COBRANZA_X_DEFECTO ,
      ''   )
     INTO :COD_MEDIO_COBRO;
  END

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
  ) VALUES(       :FECHA_BAJA,
    :COD_CONFIGURACION               ,  :COD_CAT_EFECTIVA                ,
    :COD_CLIENTE                     ,  :COD_USUARIO                     ,
    :COD_MONEDA                      ,  :COD_TIPO_COMPROBANTE_EMISION    ,
    :COD_TALONARIO_EMISION           ,  :COD_TIPO_COMPROBANTE_FACTURA    ,
    :COD_TALONARIO_FACTURACION       ,  :COD_MEDIO_COBRO                 ,
    :COD_LISTA_PRECIO_ARTICULO       ,  :COD_PROPUESTA                   ,
    :DESCRIPCION_FINAL               ,  :FECHA_ING                       ,
     NULL                            ,  :MAX_EMISIONES_PENDIENTES        ,
    :MAX_FACTURACIONES_PENDIENTES    ,  :ES_EMISION_FACTURACION          ,
    :RESTRINGIR_DEUDA_SUMARIZADA     ,  :RESTRINGIR_DEUDA_DETALLADA      ,
    :RESTRINGIR_OMISION_DEUDA        ,  :NOTIFICAR_DEUDA                 ,
    :OMITIR_GASTOS_DESCUENTOS_ZONAS  ,  :IMPORTE_CUOTA                   ,
    :PERIODO_CUOTA                   ,  :TIEMPO_PERIODO_CUOTA            ,
    :PERIODO_EMISION                 ,  :TIEMPO_PERIODO_EMISION          ,
    :INTERES_MORA                    ,  :TIEMPO_INTERES                  ,
    :TIPO_INTERES                    ,  :TIEMPO_PERIODO_INTERES          ,
    :PRIMER_VENCIMIENTO              ,  :VENCIMIENTO_DIA_HABIL           ,
    0                                ,  :COD_COMERCIALIZADORA            ,
     NULL                            ,  NULL                             ,
    :TIEMPO_PERIODO_VENCIMIENTO      ,  :FECHA_CUOTA                     ,
    :REDONDEO_FIN_MES                ,  :USAR_PRECIOS_CATEGORIA          ,
    :COD_VENDEDOR                    ,  :COD_ESTADO_DEUDA                ,
    :COD_SUCURSAL                    ,  :COD_CAMPANIA_VENTA              ,
    :PERIODO_RENOVACION              ,  :TIEMPO_PERIODO_CUOTA_RENOV      ,
    :COD_ENTIDAD_XDEF                ,  :COD_SUCURSAL
  );

  PROX_BASE_PERIODO_CUOTA= NULL;
  IF(:USAR_FECHA_BASE_FIJA =1) THEN
  BEGIN
     BASE_PERIODO_CUOTA = EXTRACT(MONTH FROM :BASE_PERIODO_CUOTA) || '/' || EXTRACT(DAY FROM :BASE_PERIODO_CUOTA) ||  '/' || EXTRACT(YEAR FROM :FECHA_INICIO);

     IF(:BASE_PERIODO_CUOTA <= :FECHA_INICIO) THEN
     BEGIN
       COEFICIENTE = 0;

       WHILE (:COEFICIENTE = 0) DO
       BEGIN
         SELECT FECHA_RES-1
         FROM INCREMENTAR_FECHA2(:BASE_PERIODO_CUOTA,:TIEMPO_PERIODO_CUOTA,:PERIODO_CUOTA)
         INTO :PROX_BASE_PERIODO_CUOTA;

         IF (:FECHA_INICIO BETWEEN :BASE_PERIODO_CUOTA AND :PROX_BASE_PERIODO_CUOTA ) THEN
         BEGIN
           CANT_DIAS_PER= (:PROX_BASE_PERIODO_CUOTA - :BASE_PERIODO_CUOTA);
           CANT_DIAS_PERCUO= (:PROX_BASE_PERIODO_CUOTA - :FECHA_INICIO);
           COEFICIENTE = CAST(CAST(:CANT_DIAS_PERCUO AS DOUBLE PRECISION) / CAST(:CANT_DIAS_PER AS DOUBLE PRECISION) AS DOUBLE PRECISION);
         END
         ELSE
         BEGIN
           BASE_PERIODO_CUOTA = :PROX_BASE_PERIODO_CUOTA+1;
         END
       END
     END
  END
  ELSE
  BEGIN
    COEFICIENTE =1;
  END

  FOR
    SELECT C.COD_SERVICIO, C.IMPORTE,    C.IMPORTE
    FROM CAT_CUOTAS_SERVICIOS C
    WHERE C.COD_CAT_CUOTA_PERIODICA = :COD_CAT_EFECTIVA
    AND :FECHA_INICIO BETWEEN  C.FECHA_DESDE AND COALESCE( C.FECHA_HASTA, '01/01/2100')
    INTO :COD_SERVICIO, :IMPORTE, :IMPORTE_AUX
  DO
  BEGIN
    INSERT INTO CUOTAS_PERIODICAS_SERVICIOS(IMPORTE ,COD_SERVICIO ,COD_CONFIGURACION)
    VALUES(:IMPORTE ,:COD_SERVICIO ,:COD_CONFIGURACION);
  END
  IMPORTE =0;

  SELECT SUM(COALESCE( C.IMPORTE,0))
  FROM CUOTAS_PERIODICAS_SERVICIOS C
  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
  INTO :IMPORTE;

  IF (:IMPORTE IS NULL) THEN
  BEGIN
    IMPORTE = 0;
  END

  UPDATE CONFIG_CUOTAS_PERIODICAS C
  SET C.IMPORTE = :IMPORTE
  WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION;

  /* La primera cuota cubre un mes calendario completo: del primer al ultimo dia, y vence ese
     ultimo dia. CUAL mes depende de la instalacion: con PRJ_HONDURAS es el mes siguiente al de la
     fecha de inicio; sin el, el mismo mes, como historicamente.
     Se lee TABLA_PRECOMPILADORES y no un parametro: asi la regla es una sola por instalacion y no
     depende de que el llamador acierte. */
  BASE_PRIMERA_CUOTA = :FECHA_ING;

  IF (EXISTS (SELECT 1 FROM TABLA_PRECOMPILADORES T
              WHERE T.PRECOMPILADOR = 'PRJ_HONDURAS')) THEN
  BEGIN
    SELECT FECHA_RES
    FROM INCREMENTAR_FECHA(:FECHA_ING, 'Mes', 1)
    INTO :BASE_PRIMERA_CUOTA;
  END

  SELECT * FROM FIRSTDAY(:BASE_PRIMERA_CUOTA)
  INTO :FECHA_CUOTA;

  SELECT * FROM LASTDAY(:BASE_PRIMERA_CUOTA)
  INTO :FECHA_HASTA;

  INSERT INTO CUOTAS_PERIODICAS (
    COD_CONFIGURACION           ,  CUOTA                       ,
    PAGO                        ,  FECHA_CUOTA                 ,
    FECHA_HASTA                 ,  FECHA_VENCIMIENTO           ,
    MONTO                         )
  VALUES(:COD_CONFIGURACION, 1,1,
    :FECHA_CUOTA, :FECHA_HASTA,
    :FECHA_HASTA, :IMPORTE);

  /* Historial de precios: equivalente al AccionGuardar del Delphi FichaCuotasPeriodicas. */
  INSERT INTO CONFIG_CUOTAS_PER_FECHAIMPORTE (COD_CONFIGURACION, FECHA_DESDE, IMPORTE)
  VALUES (:COD_CONFIGURACION, :FECHA_ING, :IMPORTE);

  INSERT INTO MENSAJES_CLIENTES( COD_CLIENTE,FECHA_HORA, COD_CATEGORIA_MENSAJE, COD_USUARIO, MENSAJE, LEIDO, COD_CONFIGURACION)
  VALUES(:COD_CLIENTE, CURRENT_DATE,  0  , :COD_USUARIO, 'Solicitud generada por carga de cuotas de mant', 0, :COD_CONFIGURACION);

  SUSPEND;

END^

SET TERM ; ^
