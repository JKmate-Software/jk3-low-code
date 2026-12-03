/* ROLLBACK de PRV_GET_CRIPTA_INI_MANT-v3.sql (change
   amo-ticket-69365-precio-categoria-y-nichos-mant-criptas, task 1.1). Restaura la v2 vigente en
   DESARROLLO al 2026-11-26: cuerpo verificado contra extract_ddl de jk3-DESARROLLO (misma logica),
   tomado de aplicados/20261001-PRV_GET_CRIPTA_INI_MANT-v2.sql porque extract_ddl devuelve el
   literal del anio con la enie perdida ('A?o'). */

/* ==========================================================================
   Change OpenSpec: amo-alta-masiva-mantenimiento-criptas (tarea JKmate 6199, TK 69365)
   Formulario:      abm/mantenimiento_criptas (111741704)
   Version 2. Orden de aplicacion: PRIMERO PROC_INS_MANT_CRIPTAS_MASIVO (v3), DESPUES este.
     Esta version quita las salidas COD_PRE_CONTRATO y ORDEN_PRE_CONTRATO: si se aplica antes
     que la v3 del alta masiva (que todavia las lee), Firebird rechaza el cambio por dependencia.
     PROC_LIST_CRIPTAS_INI_MANT no cambia.

   Cambios respecto de la v1 (pedido del desarrollador, 2026-10-01):
   - El contrato activo sale de CONTRATOS.COD_ESTADO_CONTRATO -> ESTADOS_CONTRATOS.ACTIVO = 1
     (antes: PROPUESTA.COD_ESTADO_PROPUESTA = 2, NORMAL).
   - No se usan precontratos: se quitan la busqueda en PRE_CONTRATOS / PRE_CONTRATOS_ARTICULOS,
     la exclusion "sin precontrato" y FECHA_INICIO_MANTENCION. El mantenimiento iniciado se
     detecta solo por una configuracion activa de la categoria de la plantilla para la propuesta.

   Indices revisados (2026-09-30, DESARROLLO) para los accesos de este SP:
   - COSTOS_PARCELAS.COD_PARCELA:     FK_COSTOS_PARCELAS1 y UK_COSTOS_PARCELAS (COD_PARCELA, FECHA_DESDE).
   - CONTRATOS_PARCELAS.COD_PARCELA:  FK_CONTRATOS_PARCELAS3.
   - CONFIG_CUOTAS_PERIODICAS.COD_PROPUESTA: FK_CONFIG_CUOTAS_PERIODICAS12.

   El literal 'Año' de TIEMPO_PERIODO_CUOTA lleva enie: correr el script con el mismo charset de
   conexion que se usa para el resto de los scripts de la instancia.
   ========================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_CRIPTA_INI_MANT (
    P_COD_PLANTILLA INTEGER,
    P_FECHA_INICIO  DATE,
    P_COD_PARCELA   INTEGER,
    P_COD_PROPUESTA INTEGER
)
RETURNS (
    COD_PARCELA             INTEGER,
    COD_PROPUESTA           INTEGER,
    CONTRATO                INTEGER,
    COD_CLIENTE             INTEGER,
    CLIENTE                 VARCHAR(100),
    UBICACION               VARCHAR(20),
    FECHA_CONSTRUCCION      DATE,
    COD_CAT_CUOTA_PERIODICA INTEGER,
    PRECIO_ANUAL            DECIMAL(18, 3),
    PLANTILLA_VALIDA        SMALLINT,
    ES_CANDIDATA            SMALLINT,
    PUEDE_GENERAR           SMALLINT,
    MOTIVO                  VARCHAR(200)
)
AS
/* Nombre: PRV_GET_CRIPTA_INI_MANT
   Descripcion: regla unica de "cripta candidata a iniciar mantenimiento" y calculo del precio
     anual de mantenimiento, compartida por PROC_LIST_CRIPTAS_INI_MANT (busqueda) y
     PROC_INS_MANT_CRIPTAS_MASIVO (revalidacion antes de escribir), para que no puedan divergir.
     Evalua en este orden y corta en el primer motivo:
       1. Plantilla (siempre): que exista, que tenga categoria, que sea anual (PERIODO_CUOTA = 1 y
          TIEMPO_PERIODO_CUOTA = 'Año') y que su lista de precios este vigente a la fecha de
          inicio. Si pasa, PLANTILLA_VALIDA = 1 y se calcula PRECIO_ANUAL.
       2. Cripta (solo si P_COD_PARCELA no es NULL): obra finalizada, contrato de venta activo
          (ESTADOS_CONTRATOS.ACTIVO = 1) con propuesta, y sin una configuracion activa de la
          categoria de la plantilla. Si pasa, ES_CANDIDATA = 1 (la cripta se lista).
       3. Generacion: que haya precio de lista. Si pasa, PUEDE_GENERAR = 1.
     Precio anual = suma de DET_LISTAS_PRECIOS_ARTICULOS.PRECIO_VENTA, en la lista de la
     plantilla, de los articulos CAT_CUOTAS_SERVICIOS.COD_SERVICIO de su categoria vigentes a la
     fecha de inicio. Si algun articulo no esta en la lista, o no hay articulos, o la suma no es
     mayor a 0, PRECIO_ANUAL = 0 ("sin precio en la lista de precios").
   Ultima modificacion: 2026-10-01 -- change amo-alta-masiva-mantenimiento-criptas: contrato activo
     por ESTADOS_CONTRATOS.ACTIVO y sin precontratos. Anterior: 2026-09-30, alta.
   Precondiciones:
     - P_COD_PLANTILLA y P_FECHA_INICIO no son NULL (lo valida el SP publico llamador).
     - P_FECHA_INICIO puede venir con cualquier dia: se normaliza al dia 1 del mes.
     - P_COD_PROPUESTA es opcional: si viene, solo se evalua esa propuesta (revalidacion del alta);
       si es NULL, se toma el contrato activo de la cripta (busqueda).
   Postcondiciones:
     - No escribe nada. Devuelve siempre exactamente una fila.
     - MOTIVO vacio solo cuando PUEDE_GENERAR = 1 (o, con P_COD_PARCELA NULL, cuando
       PLANTILLA_VALIDA = 1). */

  DECLARE VARIABLE V_FECHA        DATE;
  DECLARE VARIABLE V_COD_LISTA    INTEGER;
  DECLARE VARIABLE V_PERIODO      INTEGER;
  DECLARE VARIABLE V_TIEMPO       CHAR(3);
  DECLARE VARIABLE V_COD_SERVICIO VARCHAR(50);
  DECLARE VARIABLE V_PRECIO       DOUBLE PRECISION;
  DECLARE VARIABLE V_SUMA         DOUBLE PRECISION;
  DECLARE VARIABLE V_SIN_PRECIO   SMALLINT;
  DECLARE VARIABLE V_CANT         INTEGER;
  DECLARE VARIABLE V_FALTA        SMALLINT;
  DECLARE VARIABLE V_COD_CONTRATO INTEGER;
  DECLARE VARIABLE V_ORDEN        SMALLINT;
BEGIN
  COD_PARCELA = :P_COD_PARCELA;
  COD_PROPUESTA = NULL;
  CONTRATO = NULL;
  COD_CLIENTE = NULL;
  CLIENTE = NULL;
  UBICACION = NULL;
  FECHA_CONSTRUCCION = NULL;
  COD_CAT_CUOTA_PERIODICA = NULL;
  PRECIO_ANUAL = 0;
  PLANTILLA_VALIDA = 0;
  ES_CANDIDATA = 0;
  PUEDE_GENERAR = 0;
  MOTIVO = '';

  V_FECHA = :P_FECHA_INICIO - EXTRACT(DAY FROM :P_FECHA_INICIO) + 1;

  /* ------------------------------------------------------------------ */
  /* 1. Plantilla                                                        */
  /* ------------------------------------------------------------------ */

  V_COD_LISTA = NULL;
  SELECT P.COD_CAT_CUOTA_PERIODICA, P.COD_LISTA_PRECIO_ARTICULO, P.PERIODO_CUOTA,
         P.TIEMPO_PERIODO_CUOTA
  FROM PLANTILLAS_CUOTAS_PERIODICAS P
  WHERE P.COD_PLANTILLA_CUOTA_PERIODICA = :P_COD_PLANTILLA
  INTO :COD_CAT_CUOTA_PERIODICA, :V_COD_LISTA, :V_PERIODO, :V_TIEMPO;

  /* COD_LISTA_PRECIO_ARTICULO es NOT NULL: si quedo en NULL, la plantilla no existe. */
  IF (:V_COD_LISTA IS NULL) THEN
  BEGIN
    MOTIVO = 'La plantilla de cuota periodica ' || :P_COD_PLANTILLA || ' no existe.';
    SUSPEND;
    EXIT;
  END

  IF (:COD_CAT_CUOTA_PERIODICA IS NULL) THEN
  BEGIN
    MOTIVO = 'La plantilla ' || :P_COD_PLANTILLA || ' no tiene una categoria de cuota periodica asociada.';
    SUSPEND;
    EXIT;
  END

  /* Solo plantillas anuales: el primer cargo proporcional hasta diciembre y la configuracion al
     01/01 no encajan con una periodicidad mensual o semestral (design.md, Decision 10). */
  IF (NOT (:V_PERIODO = 1 AND :V_TIEMPO = 'Año')) THEN
  BEGIN
    MOTIVO = 'La plantilla ' || :P_COD_PLANTILLA || ' no es anual: el alta masiva solo admite ' ||
             'plantillas con periodicidad de 1 Año.';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS (SELECT 1 FROM LISTAS_PRECIOS_ARTICULOS L
                  WHERE L.COD_LISTA_PRECIO_ARTICULO = :V_COD_LISTA
                    AND :V_FECHA BETWEEN COALESCE(L.FECHA_DESDE, :V_FECHA)
                                     AND COALESCE(L.FECHA_HASTA, :V_FECHA))) THEN
  BEGIN
    MOTIVO = 'La lista de precios ' || :V_COD_LISTA || ' de la plantilla no esta vigente a la ' ||
             'fecha de inicio.';
    SUSPEND;
    EXIT;
  END

  PLANTILLA_VALIDA = 1;

  /* Precio anual: un articulo sin fila en la lista invalida el total, para no sugerir un
     proporcional sobre un precio parcial. Si hubiera mas de una fila del mismo articulo en la
     lista, se toma el mayor PRECIO_VENTA. */
  V_SUMA = 0;
  V_CANT = 0;
  V_FALTA = 0;
  FOR
    SELECT S.COD_SERVICIO
    FROM CAT_CUOTAS_SERVICIOS S
    WHERE S.COD_CAT_CUOTA_PERIODICA = :COD_CAT_CUOTA_PERIODICA
      AND :V_FECHA BETWEEN S.FECHA_DESDE AND COALESCE(S.FECHA_HASTA, :V_FECHA)
    INTO :V_COD_SERVICIO
  DO
  BEGIN
    V_CANT = :V_CANT + 1;

    V_PRECIO = NULL;
    SELECT MAX(D.PRECIO_VENTA)
    FROM DET_LISTAS_PRECIOS_ARTICULOS D
    WHERE D.COD_LISTA_PRECIO_ARTICULO = :V_COD_LISTA
      AND D.COD_ARTICULO = :V_COD_SERVICIO
    INTO :V_PRECIO;

    IF (:V_PRECIO IS NULL) THEN
      V_FALTA = 1;
    ELSE
      V_SUMA = :V_SUMA + :V_PRECIO;
  END

  IF (:V_CANT > 0 AND :V_FALTA = 0 AND :V_SUMA > 0) THEN
  BEGIN
    V_SIN_PRECIO = 0;
    PRECIO_ANUAL = :V_SUMA;
  END
  ELSE
  BEGIN
    V_SIN_PRECIO = 1;
    PRECIO_ANUAL = 0;
  END

  /* Solo se pidio evaluar la plantilla (cabecera de los SP publicos). */
  IF (:P_COD_PARCELA IS NULL) THEN
  BEGIN
    SUSPEND;
    EXIT;
  END

  /* ------------------------------------------------------------------ */
  /* 2. Cripta                                                           */
  /* ------------------------------------------------------------------ */

  SELECT FIRST 1 CP.FECHA_DESDE
  FROM COSTOS_PARCELAS CP
  WHERE CP.COD_PARCELA = :P_COD_PARCELA
    AND CP.OBRA_FINALIZADA = 1
  ORDER BY CP.FECHA_DESDE DESC
  INTO :FECHA_CONSTRUCCION;

  SELECT COALESCE(TRIM(PA.UBICACION_LETRA) || '-' || PA.UBICACION_NUMERO, PA.LEGAJO)
  FROM PARCELA PA
  WHERE PA.COD_PARCELA = :P_COD_PARCELA
  INTO :UBICACION;

  IF (:FECHA_CONSTRUCCION IS NULL) THEN
  BEGIN
    MOTIVO = 'La cripta no tiene la obra finalizada.';
    SUSPEND;
    EXIT;
  END

  /* Contrato de venta activo: CONTRATOS.COD_ESTADO_CONTRATO con ESTADOS_CONTRATOS.ACTIVO = 1
     (pedido del desarrollador, 2026-10-01). Se compara por la bandera y no por el texto del
     estado. La propuesta es necesaria porque la configuracion de cuota se vincula por ella. */
  V_COD_CONTRATO = NULL;
  SELECT FIRST 1 C.COD_CONTRATO, C.COD_PROPUESTA, PR.LEGAJO
  FROM CONTRATOS_PARCELAS CTP
  INNER JOIN CONTRATOS C ON C.COD_CONTRATO = CTP.COD_CONTRATO_PARCELA
  INNER JOIN ESTADOS_CONTRATOS EC ON EC.COD_ESTADO_CONTRATO = C.COD_ESTADO_CONTRATO
  LEFT JOIN PROPUESTA PR ON PR.COD_PROPUESTA = C.COD_PROPUESTA
  WHERE CTP.COD_PARCELA = :P_COD_PARCELA
    AND EC.ACTIVO = 1
    AND (:P_COD_PROPUESTA IS NULL OR C.COD_PROPUESTA = :P_COD_PROPUESTA)
  ORDER BY C.COD_CONTRATO DESC
  INTO :V_COD_CONTRATO, :COD_PROPUESTA, :CONTRATO;

  IF (:V_COD_CONTRATO IS NULL) THEN
  BEGIN
    COD_PROPUESTA = :P_COD_PROPUESTA;
    MOTIVO = 'La cripta no tiene un contrato activo.';
    SUSPEND;
    EXIT;
  END

  IF (:COD_PROPUESTA IS NULL) THEN
  BEGIN
    MOTIVO = 'El contrato de la cripta no tiene propuesta asociada.';
    SUSPEND;
    EXIT;
  END

  /* Titular: mismo criterio que PROC_GET_CONTRATO_X_PROPUESTA (caracter 'Titular', y si no hay,
     el primer cliente del contrato). */
  V_ORDEN = NULL;
  SELECT FIRST 1 CC.ORDEN
  FROM CONTRATOS_CLIENTES CC
  INNER JOIN CARACTER_TITULARES CT ON CT.COD_CARACTER_TITULAR = CC.COD_CARACTER_TITULAR
  WHERE CT.TIPO_CARACTER = 'Titular'
    AND CC.COD_CONTRATO = :V_COD_CONTRATO
  INTO :V_ORDEN;

  IF (:V_ORDEN IS NULL) THEN
  BEGIN
    SELECT FIRST 1 CC.ORDEN
    FROM CONTRATOS_CLIENTES CC
    WHERE CC.COD_CONTRATO = :V_COD_CONTRATO
    INTO :V_ORDEN;
  END

  SELECT CC.COD_CLIENTE, CLI.NOMBRE
  FROM CONTRATOS_CLIENTES CC
  INNER JOIN CLIENTES CLI ON CLI.COD_CLIENTE = CC.COD_CLIENTE
  WHERE CC.COD_CONTRATO = :V_COD_CONTRATO
    AND CC.ORDEN = :V_ORDEN
  INTO :COD_CLIENTE, :CLIENTE;

  /* Mantenimiento iniciado (design.md, Decision 6): una configuracion activa de la categoria de
     la plantilla para la propuesta del contrato. */
  IF (EXISTS (SELECT 1
              FROM CONFIG_CUOTAS_PERIODICAS CFG
              WHERE CFG.COD_PROPUESTA = :COD_PROPUESTA
                AND CFG.COD_CAT_CUOTA_PERIODICA = :COD_CAT_CUOTA_PERIODICA
                AND CFG.FECHA_BAJA IS NULL)) THEN
  BEGIN
    MOTIVO = 'La cripta ya tiene el mantenimiento iniciado.';
    SUSPEND;
    EXIT;
  END

  ES_CANDIDATA = 1;

  /* ------------------------------------------------------------------ */
  /* 3. Generacion                                                       */
  /* ------------------------------------------------------------------ */

  IF (:V_SIN_PRECIO = 1) THEN
  BEGIN
    MOTIVO = 'Sin precio en la lista de precios.';
    SUSPEND;
    EXIT;
  END

  PUEDE_GENERAR = 1;
  SUSPEND;
END^

SET TERM ; ^
