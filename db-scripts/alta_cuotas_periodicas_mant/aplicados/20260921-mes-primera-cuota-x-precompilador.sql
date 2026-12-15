-- Change OpenSpec: ap-alta-cuotas-periodicas-mant-flujo-completo
-- Formulario: abm/alta_cuotas_periodicas_mant (proceso 111741591)
-- Task: 9.1
--
-- SEGUNDA modificacion del SP dentro de este change. La primera es
-- aplicados/20260919-modificar-proc-insert-config-mant.sql, ya aplicada; este script parte de esa
-- version y le cambia UNA sola cosa (ver el punto 11 al final del encabezado). El resto del cuerpo
-- se reproduce igual porque CREATE OR ALTER PROCEDURE exige el procedimiento completo.
--
-- QUE CAMBIA: el mes que cubre la primera cuota pasa a depender de la instalacion.
--   - Con el precompilador PRJ_HONDURAS activo: la primera cuota es la del mes SIGUIENTE a
--     FECHA_INICIO.
--   - Sin el: la del MISMO mes de FECHA_INICIO, que es el comportamiento historico y el que estaba
--     vigente hasta ahora.
--
-- POR QUE: el alta de prueba 1078080 (2026-09-21) confirmo el desfasaje que design.md anticipaba
-- como riesgo. Con FECHA_INICIO = 21/09 la pantalla mostraba 01/10/2026 como fecha de primera cuota
-- y el SP grababa 01/09/2026. En vez de alinear una capa con la otra, la regla pasa a ser una
-- variante mas por instalacion, resuelta en las dos capas con el mismo criterio.
--
-- POR QUE LEYENDO TABLA_PRECOMPILADORES Y NO POR PARAMETRO: si la variante viajara como parametro
-- desde el JS, dos consumidores podrian mandar cosas distintas y el dato grabado dependeria de
-- quien llame. Leyendola adentro, la regla es una sola por instalacion.
--
-- DESVIACION CONSCIENTE DE LA CONVENCION: convenciones-jkmate:firebird-conventions prescribe el
-- patron proxy (SP publico que rutea y delega en privados PRV_*_X / PRV_*_Y) para comportamiento
-- que varia por cliente. Aca la variante son dos asignaciones de fecha dentro de un SP de ~400
-- lineas, y design.md (Decision 7) ya declaro que este change no reescribe PROC_INSERT_CONFIG_MANT.
-- El branch va inline. Si aparece una segunda variante en este mismo SP, ahi si conviene el proxy.
--
-- Riesgo: ALTO por tabla (se agregan parametros de entrada Y salidas a un SP existente).
-- Mitigante: JKMT_DONDE_SE_USA devuelve un unico consumidor, BTN_GENERAR_CLICK del control
-- BTN_GENERAR del propio formulario 111741591, que se actualiza en este mismo change. No hay
-- terceros afectados.
--
-- ATENCION al orden de despliegue: los dos parametros de ENTRADA nuevos admiten NULL, asi que la
-- version vigente del JS los tolera; pero las dos SALIDAS nuevas (RESULTADO / MENSAJE_ERROR)
-- cambian el contrato de salida. El JS viejo ignora columnas que no conoce, asi que no rompe,
-- pero deja de enterarse de los errores de validacion: entre este script y el deploy del
-- formulario, un alta rechazada se veria como un alta silenciosamente no hecha. Aplicar el
-- script y desplegar el formulario en la misma ventana.
--
-- Cambios respecto de la version vigente:
--
-- 1. Parametro nuevo COD_CAT_CUOTA_PERIODICA (opcional). Hoy la categoria sale siempre de la
--    plantilla; pasa a resolverse como COALESCE(parametro, la de la plantilla) en la variable
--    local COD_CAT_EFECTIVA, que es la que se usa de ahi en adelante (INSERT de
--    CONFIG_CUOTAS_PERIODICAS y lectura de CAT_CUOTAS_SERVICIOS). Esto desbloquea las 20
--    categorias de CAT_CUOTAS_PERIODICAS, no solo las 4 que tienen plantilla.
--    La variable local homonima que existia se renombra a COD_CAT_EFECTIVA porque el nombre
--    COD_CAT_CUOTA_PERIODICA pasa a ser el del parametro de entrada.
--
-- 2. Parametro nuevo DESCRIPCION (opcional, VARCHAR(50) igual que la columna destino). Reemplaza
--    el "SELECT 'SOL.' || NOMBRE FROM CLIENTES INTO :DESCRIPCION" que pisaba lo que el operador
--    escribia en DESCRIPCION_CUOTA. Se conserva ese texto como fallback SOLO si llega NULL,
--    porque CONFIG_CUOTAS_PERIODICAS.DESCRIPCION es NOT NULL y no puede quedar sin valor.
--    La variable local DESCRIPCION (que ademas recibia la CATEGORIA y se descartaba) desaparece.
--
-- 3. Salidas nuevas RESULTADO SMALLINT (1 exito / 0 error) y MENSAJE_ERROR VARCHAR(500), segun
--    la convencion de SPs publicos invocados directamente por la app (ver skill
--    convenciones-jkmate:firebird-conventions).
--    El nombre del SP no se adecua al prefijo de la convencion (seria PROC_INS_*) porque
--    renombrarlo obligaria a tocar el webservice y esta fuera del alcance de este change.
--
-- 4. Bloque de validaciones nuevo, resuelto como guard clauses: RESULTADO arranca en 0, cada
--    condicion de error setea MENSAJE_ERROR y corta con SUSPEND; EXIT;, y recien pasadas todas
--    se pone RESULTADO = 1 y se ejecuta el resto. Todas corren ANTES de la primera escritura
--    (incluso antes del GEN_ID), asi que un rechazo no deja nada escrito por construccion.
--    El SP no captura errores inesperados: un fallo de base a mitad de las escrituras propaga la
--    excepcion y lo deshace la transaccion de la llamada al webservice, no el SP.
--
-- 5. CUOTAS_PERIODICAS.MONTO pasa a usar el IMPORTE calculado como
--    SUM(CUOTAS_PERIODICAS_SERVICIOS.IMPORTE) en vez de :IMPORTE_CUOTA (design.md, Open
--    Question 2, resuelta como "deben coincidir"). Antes CONFIG.IMPORTE y CUOTAS_PERIODICAS.MONTO
--    podian discrepar. El parametro IMPORTE_CUOTA se conserva en la firma por compatibilidad pero
--    deja de determinar el monto de la primera cuota. No hay prorrateo de primera cuota.
--
-- 6. INSERT nuevo en CONFIG_CUOTAS_PER_FECHAIMPORTE (COD_CONFIGURACION, FECHA_DESDE, IMPORTE):
--    historial de precios, equivalente a lo que hace AccionGuardar en el Delphi
--    FichaCuotasPeriodicas. FECHA_DESDE toma la fecha de inicio informada (FECHA_ING, la original
--    sin meses bonificados), que junto con COD_CONFIGURACION forma la PK de la tabla.
--
-- 7. Se elimina el calculo muerto de FECHA_VENCIMIENTO (bloque
--    CAMPO_CALCULO_FECHA_VENCIMIENTO / PRIMER_VENCIMIENTO / REDONDEO_FIN_MES con las llamadas a
--    INCREMENTAR_FECHA): el resultado se descartaba dos lineas mas abajo, cuando FECHA_CUOTA y
--    FECHA_HASTA se reasignaban con FIRSTDAY(:FECHA_ING) / LASTDAY(:FECHA_ING) y el INSERT
--    grababa FECHA_VENCIMIENTO := FECHA_HASTA. Fin de mes queda como la regla explicita
--    (design.md, Decision 6). Se elimina tambien la asignacion
--    "IF (:PROX_BASE_PERIODO_CUOTA IS NOT NULL) THEN FECHA_HASTA = :PROX_BASE_PERIODO_CUOTA",
--    que solo alimentaba ese calculo y quedaba igualmente pisada por LASTDAY.
--    El bloque de USAR_FECHA_BASE_FIJA / COEFICIENTE se deja como esta: no lo toca este change.
--
-- 8. COD_PROPUESTA sigue admitiendo NULL (la columna ya es nullable y el parametro tambien); no
--    requiere cambio en el SP, se deja asentado porque es parte del alcance del change.
--
-- VALIDACIONES. Las primeras once son defensivas: cubren los FK de CONFIG_CUOTAS_PERIODICAS que
-- se alimentan con parametros del SP, de modo que un codigo mal enviado devuelve un mensaje
-- legible en lugar de una violacion de FK cruda. Las tres ultimas son de negocio y SI cambian el
-- comportamiento respecto de lo que describen las specs -- estan marcadas [OPINADA] para que sea
-- facil sacarlas si no se quieren:
--
--   V1  COD_CLIENTE obligatorio y existente en CLIENTES.
--   V2  COD_USUARIO obligatorio y existente en USUARIOS.
--   V3  FECHA_INICIO obligatoria.
--   V4  COD_PLANTILLA_CUOTA_PER obligatorio y existente en PLANTILLAS_CUOTAS_PERIODICAS.
--   V5  COD_SUCURSAL, si viene informado, existente en SUCURSALES (alimenta COD_SUCURSAL y
--       COD_SUCURSAL_DESTINO).
--   V6  COD_PROPUESTA, si viene informado, existente en PROPUESTA.
--   V7  COD_VENDEDOR, si viene informado, existente en VENDEDOR.
--   V8  COD_MEDIO_COBRO, si viene informado, existente en MEDIOS_COBROS.
--   V9  COD_MEDIO_COBRO, si viene informado, perteneciente al COD_CLIENTE recibido. Es el
--       backstop del riesgo funcional central de design.md: con cliente separado, un medio de
--       cobro de otra persona significa dar de alta el mantenimiento a nombre de uno y debitarle
--       a otro. La pantalla ya lo evita; esto lo hace imposible.
--   V10 Categoria efectiva resuelta (ni el parametro ni la plantilla la dejan en NULL) y
--       existente en CAT_CUOTAS_PERIODICAS.
--   V11 Si COD_MEDIO_COBRO llega NULL, la zona de cobranza con la que se crearia el medio de
--       cobro tiene que existir en ZONA_COBRANZA. SOLAPAMIENTO: esto cubre el mismo caso que la
--       tarea JKmate abierta al desarrollador 100005 (design.md, Open Question 3, que se habia
--       dejado fuera de alcance). No corrige el COALESCE(:COD_ZONA_COBRANZA_X_DEFECTO, 10) --
--       el literal 10 sigue ahi y esa tarea sigue teniendo sentido -- pero evita que se cree un
--       medio de cobro contra una zona inexistente. Si se prefiere no adelantar nada de ese
--       tema, esta validacion es la que hay que sacar.
--   V12 [OPINADA] CON_COTITULARES = 1 en la categoria efectiva: se rechaza (design.md, Open
--       Question 4, resuelta como "validar y rechazar"). Ni el SP ni el formulario registran
--       CONFIG_CUOTA_PER_CLIENTES. Hoy ninguna de las 20 categorias esta marcada, asi que no
--       cambia el comportamiento actual; protege el dia en que alguien marque una.
--   V13 [OPINADA] La categoria efectiva tiene que tener al menos un servicio vigente a
--       FECHA_INICIO en CAT_CUOTAS_SERVICIOS. Sin eso el IMPORTE resultante es 0 y queda una
--       configuracion de mantenimiento que no cobra nada, sin ningun aviso. Sacar esta
--       validacion si existen altas legitimas con importe 0.
--   V14 [OPINADA] Con propuesta informada, no puede existir ya una configuracion para la misma
--       propuesta y la misma categoria. Es el backstop del control anti-duplicado que las specs
--       resuelven mostrando antecedentes en GRILLA_CUOTAS: la grilla informa, esto impide. No
--       aplica al camino sin propuesta, donde un mismo cliente si puede tener varias
--       configuraciones de la misma categoria (una por parcela).
--
-- NO se toca: gastos fijos (GASTOS_FIJOS_CUOTAS_PERIODICAS), cotitulares
-- (CONFIG_CUOTA_PER_CLIENTES, comentado dentro del SP) ni el literal 10 del fallback de zona de
-- cobranza (ver V11).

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
     Ultima modificacion: 2026-09-21 -- change ap-alta-cuotas-periodicas-mant-flujo-completo,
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
  DECLARE VARIABLE ZONA_COBRANZA_A_USAR            INTEGER;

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

  IF (NOT EXISTS (SELECT 1 FROM PLANTILLAS_CUOTAS_PERIODICAS P
                  WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = :COD_PLANTILLA_CUOTA_PER)) THEN
  BEGIN
    MENSAJE_ERROR = 'La plantilla de cuota periodica ' || :COD_PLANTILLA_CUOTA_PER ||
                    ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_SUCURSAL IS NOT NULL) AND
      (NOT EXISTS (SELECT 1 FROM SUCURSALES S WHERE S.COD_SUCURSAL = :COD_SUCURSAL))) THEN
  BEGIN
    MENSAJE_ERROR = 'La sucursal ' || :COD_SUCURSAL || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_PROPUESTA IS NOT NULL) AND
      (NOT EXISTS (SELECT 1 FROM PROPUESTA P WHERE P.COD_PROPUESTA = :COD_PROPUESTA))) THEN
  BEGIN
    MENSAJE_ERROR = 'La propuesta ' || :COD_PROPUESTA || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_VENDEDOR IS NOT NULL) AND
      (NOT EXISTS (SELECT 1 FROM VENDEDOR V WHERE V.COD_VENDEDOR = :COD_VENDEDOR))) THEN
  BEGIN
    MENSAJE_ERROR = 'El vendedor ' || :COD_VENDEDOR || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF ((:COD_MEDIO_COBRO IS NOT NULL) AND
      (NOT EXISTS (SELECT 1 FROM MEDIOS_COBROS M
                   WHERE M.COD_MEDIO_COBRO = :COD_MEDIO_COBRO))) THEN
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

  SELECT FIRST 1 COD_TIPO_COMPROBANTE_EMISION   ,   COD_TALONARIO_EMISION          ,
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
  COD_ESTADO_DEUDA               , P.PERIODO_RENOVACION, P.TIEMPO_PERIODO_CUOTA_RENOV
  FROM PLANTILLAS_CUOTAS_PERIODICAS P
  WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = :COD_PLANTILLA_CUOTA_PER
  INTO :COD_TIPO_COMPROBANTE_EMISION   ,   :COD_TALONARIO_EMISION          ,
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
  :COD_ESTADO_DEUDA           ,:PERIODO_RENOVACION, :TIEMPO_PERIODO_CUOTA_RENOV            ;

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

  SELECT BASE_PERIODO_EMISION , BASE_PERIODO_CUOTA   ,
  PERMITE_PAGO_DISCONTINUO  ,  DIA_CORTE                       ,
  MESES_BONFICADOS                ,  USAR_FECHA_BASE_FIJA            ,
  INSTITUCIONAL                   ,  CAMPO_CALCULO_FECHA_VENCIMIENTO ,
  CAT_PERIODO_VENCIMIENTO         ,  CAT_TIEMPO_PERIODO_VENCIMIENTO  ,
  COEFICIENTE_DESC                ,  COEFICIENTE_RECARGO             ,
  COD_ENTIDAD_XDEF       ,  C.COD_ZONA_COBRANZA_X_DEFECTO   ,
  C.CON_COTITULARES
  FROM CAT_CUOTAS_PERIODICAS C
  WHERE C.COD_CAT_CUOTA_PERIODICA = :COD_CAT_EFECTIVA
  INTO :BASE_PERIODO_EMISION , :BASE_PERIODO_CUOTA   ,
  :PERMITE_PAGO_DISCONTINUO  ,  :DIA_CORTE                       ,
  :MESES_BONFICADOS                ,  :USAR_FECHA_BASE_FIJA            ,
  :INSTITUCIONAL                   ,  :CAMPO_CALCULO_FECHA_VENCIMIENTO ,
  :CAT_PERIODO_VENCIMIENTO         ,  :CAT_TIEMPO_PERIODO_VENCIMIENTO  ,
  :COEFICIENTE_DESC                ,  :COEFICIENTE_RECARGO             ,
  :COD_ENTIDAD_XDEF            ,:COD_ZONA_COBRANZA_X_DEFECTO ,
  :CON_COTITULARES ;

  /* V11: si no hay medio de cobro, el SP crea uno con PROC_INSERT_MEDIOS_COBROS_API sobre la
     zona por defecto de la categoria, o sobre la zona 10 si esa esta en NULL. La zona 10 no
     existe en esta base. Antes de crear un medio de cobro invalido, se corta. */
  ZONA_COBRANZA_A_USAR = COALESCE(:COD_ZONA_COBRANZA_X_DEFECTO, 10);

  IF ((:COD_MEDIO_COBRO IS NULL) AND
      (NOT EXISTS (SELECT 1 FROM ZONA_COBRANZA Z
                   WHERE Z.COD_ZONA_COBRANZA = :ZONA_COBRANZA_A_USAR))) THEN
  BEGIN
    MENSAJE_ERROR = 'No se indico un medio de cobro y la categoria ' || :COD_CAT_EFECTIVA ||
                    ' no tiene una zona de cobranza por defecto valida (se intentaria usar la ' ||
                    'zona ' || :ZONA_COBRANZA_A_USAR || ', que no existe). Seleccione o cree un ' ||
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
    INTO :FECHA_INICIO     ;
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
     FROM PROC_INSERT_MEDIOS_COBROS_API (:COD_CLIENTE, :ZONA_COBRANZA_A_USAR ,
      ''   )
     into :COD_MEDIO_COBRO;
  END

  insert into CONFIG_CUOTAS_PERIODICAS (  FECHA_BAJA,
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
  COD_SUCURSAL                    ,  COD_CAMPANIA_VENTA   ,
  PERIODO_RENOVACION, TIEMPO_PERIODO_CUOTA_RENOV             , COD_ENTIDAD_CONVENIO ,
  COD_SUCURSAL_dESTINO)
  VALUES(       :FECHA_BAJA,
  :COD_CONFIGURACION               ,  :COD_CAT_EFECTIVA                ,
  :COD_CLIENTE                     ,  :COD_USUARIO                     ,
  :COD_MONEDA                      ,  :COD_TIPO_COMPROBANTE_EMISION    ,
  :COD_TALONARIO_EMISION           ,  :COD_TIPO_COMPROBANTE_FACTURA    ,
  :COD_TALONARIO_FACTURACION       ,  :COD_MEDIO_COBRO                 ,
  :COD_LISTA_PRECIO_ARTICULO       ,  :COD_PROPUESTA                   ,
  :DESCRIPCION_FINAL               ,  :FECHA_ING                    ,
   NULL                         ,  :MAX_EMISIONES_PENDIENTES ,
  :MAX_FACTURACIONES_PENDIENTES    ,  :ES_EMISION_FACTURACION          ,
  :RESTRINGIR_DEUDA_SUMARIZADA     ,  :RESTRINGIR_DEUDA_DETALLADA      ,
  :RESTRINGIR_OMISION_DEUDA        ,  :NOTIFICAR_DEUDA                 ,
  :OMITIR_GASTOS_DESCUENTOS_ZONAS  ,  :IMPORTE_CUOTA                         ,
  :PERIODO_CUOTA                   ,  :TIEMPO_PERIODO_CUOTA            ,
  :PERIODO_EMISION                 ,  :TIEMPO_PERIODO_EMISION          ,
  :INTERES_MORA                    ,  :TIEMPO_INTERES                  ,
  :TIPO_INTERES                    ,  :TIEMPO_PERIODO_INTERES          ,
  :PRIMER_VENCIMIENTO              ,  :VENCIMIENTO_DIA_HABIL           ,
  0                                ,  :COD_COMERCIALIZADORA            ,
   NULL /*:COD_TALONARIO  */        ,  NULL /*NRO_COMPROBANTE   */    ,
  :TIEMPO_PERIODO_VENCIMIENTO      ,  :FECHA_CUOTA                    ,
  :REDONDEO_FIN_MES                ,  :USAR_PRECIOS_CATEGORIA          ,
  :COD_VENDEDOR                    ,  :COD_ESTADO_DEUDA                ,
  :COD_SUCURSAL                    ,  :COD_CAMPANIA_VENTA    ,
  :PERIODO_RENOVACION, :TIEMPO_PERIODO_CUOTA_RENOV               , :COD_ENTIDAD_XDEF,
   :COD_SUCURSAL       );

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

  SELECT *FROM FIRSTDAY(:BASE_PRIMERA_CUOTA)
  INTO :FECHA_CUOTA;

  SELECT *FROM lasTDAY(:BASE_PRIMERA_CUOTA)
  INTO :FECHA_HASTA;

  INSERT INTO CUOTAS_PERIODICAS (
  COD_CONFIGURACION           ,  CUOTA                       ,
  PAGO                        ,  FECHA_CUOTA                 ,
  FECHA_HASTA                 ,  FECHA_VENCIMIENTO           ,
  MONTO                         )
  values(:COD_CONFIGURACION, 1,1,
  :FECHA_CUOTA, :FECHA_HASTA,
  :FECHA_HASTA, :IMPORTE);

--  SELECT FIRST 1  C.COD_CATEGORIA
--  FROM CAT_AFILIADO C
--  WHERE C.PARENTESCO = 'Titular'
--  INTO :COD_AFILIADO;

--  insert into CONFIG_CUOTA_PER_CLIENTES
--  (cod_cliente, cod_configuracion, importe, importe_seguro, orden, fecha_ingreso, COD_CATEGORIA_AFILIADO,
--  cod_plan_servicio, fecha_habilitacion, cod_vendedor ,IMPORTE_ORIGINAL)
--  values (:COD_CLIENTE, :COD_CONFIGURACION, :IMPORTE_VENTA, 0,1,:FECHA_ING,
--  :cod_afiliado, :COD_PLAN_SERVICIO, :FECHA_ING, :COD_VENDEDOR, :IMPORTE_VENTA )    ;

--  IF (:EDAD <=65 ) THEN
--  BEGIN
--    FECHA_HAB  = :FECHA_ING +30;
--  END
--  ELSE
--  BEGIN
--    FECHA_HAB  = :FECHA_ING + 180 ;
--  END

--  INSERT INTO CONFIG_CLIENTE_SERV_ADIC
--         (COD_CONFIGURACION , ORDEN ,COD_CLIENTE, FECHA_ALTA, COD_PLAN_SERVICIO_SOCIAL,
--         FECHA_HABILITACION, IMPORTE, ORDEN_DET_CFG , COD_VENDEDOR, MONTO_sEGURO_VIDA,
--         PRECIO_fIJO, IMPORTE_ORIGINAL)
--         VALUES (:cod_configuracion , 1, :COD_CLIENTE, :FECHA_ING, 143 , :FECHA_HAB, 0, 1,
--         :COD_VENDEDOR, 0,1,0 );

--  IF(:COD_TALONARIO_SOL IS NOT NULL AND :COD_TIPO_COMPROBANTE_SOL IS NOT NULL ) THEN
--  BEGIN
--    SELECT *
--    FROM  PROC_CREAR_COMPROBANTE ( :COD_TALONARIO_SOL,:COD_TIPO_COMPROBANTE_SOL ,
--     :COD_USUARIO, :COD_CLIENTE, :FECHA_ING, NULL, :COD_CONFIGURACION, :COD_MONEDA)
--    INTO :RESULTADO, :MENSAJE_ERROR, :NRO_COMPROBANTE   ;

--    UPDATE CONFIG_CUOTAS_PERIODICAS SET
--    NRO_COMPROBANTE = :NRO_COMPROBANTE ,
--    IMPORTE = :IMPORTE_VENTA
--    WHERE COD_CONFIGURACION = :COD_CONFIGURACION;
--  END

  /*  INSERCION TEMPORAL MIENTRAS CALCULAMOS POR SISTEMA EL IMPORTE  */

--  COD_ARTICULO= NULL;
--  SELECT FIRST 1 D.COD_SERVICIO
--  FROM DET_PLAN_SERVICIOS_SOCIALES D
--  WHERE D.COD_PLAN_SERVICIO_SOCIAL = :COD_PLAN_SERVICIO
--  INTO :COD_ARTICULO;
--  INSERT INTO CUOTAS_PERIODICAS_SERVICIOS
--  VALUES (:COD_CONFIGURACION , COALESCE (:COD_ARTICULO, 'CUOSOC'), :IMPORTE_VENTA)   ;

  /* Historial de precios: equivalente al AccionGuardar del Delphi FichaCuotasPeriodicas. */
  INSERT INTO CONFIG_CUOTAS_PER_FECHAIMPORTE (COD_CONFIGURACION, FECHA_DESDE, IMPORTE)
  VALUES (:COD_CONFIGURACION, :FECHA_ING, :IMPORTE);

  INSERT INTO MENSAJES_CLIENTES( COD_CLIENTE,FECHA_HORA, COD_CATEGORIA_MENSAJE, COD_USUARIO, MENSAJE, LEIDO)
  VALUES(:COD_CLIENTE, CURRENT_DATE,  0  , :COD_USUARIO, 'Solicitud generada por carga de cuotas de mant',0);

  SUSPEND;

END
