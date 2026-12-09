/* =====================================================================================
   DESPLIEGUE A PRODUCCION - Monto real de Bancard (scripts 15 a 22 juntos, armado 2026-12-08)
   Change: dencinaodo-tpagos-validar-montos-contrato (design.md D10).
   Correr COMPLETO, una vez, en PRODUCCION (IBExpert: Tools > Script Executive > F9). Trae COMMIT adentro.
   Lo corre el desarrollador a mano: el agente no aplica scripts en bases de cliente.
   Mismo contenido que ya esta aplicado y probado en DESARROLLO: tabla BANCARD_MONTOS_TPAGOS (15),
   4 procedures MODIFICADOS (16 a 19: PRV_GET_CTX_MONTO_TPAGO, PROC_VAL_ACT_MONTO_TPAGO,
   PROC_LIST_DIF_MONTOS_TPAGO, PROC_SET_ACT_MONTO_TPAGO_FIN) y 2 NUEVOS (20 y 21). El listado de
   diferencias ya trae el cruce SOLO contra Bancard (script 22, que reemplaza el cuerpo del 18).

   REQUISITO: tiene que estar desplegado antes 20261202-produccion-validar-montos-tpago.sql
   (actualizacion de montos: tabla ACT_MONTOS_TPAGOS y sus procedures). Si no, este script falla o
   deja procedures invalidos.

   ANTES DE CORRER, estas consultas tienen que dar lo indicado:
     SELECT COUNT(*) FROM RDB$RELATIONS WHERE RDB$RELATION_NAME = 'ACT_MONTOS_TPAGOS';        -- 1
     SELECT COUNT(*) FROM RDB$RELATIONS WHERE RDB$RELATION_NAME = 'BANCARD_MONTOS_TPAGOS';    -- 0
     SELECT COUNT(*) FROM RDB$RELATIONS WHERE RDB$RELATION_NAME = 'LINKS_TPAGOS';             -- 1

   Orden obligatorio: 15, 16, 17, 18(=22), 19, 20, 21.

   Inverso (rollback), en este orden: DROP PROCEDURE PROC_SET_MONTO_BANCARD_TPAGO;
   DROP PROCEDURE PROC_LIST_CAND_BANCARD_TPAGO; volver a correr rollback/20261202-19, -18, -17 y -16
   (versiones anteriores de los 4 procedures modificados); DROP TABLE BANCARD_MONTOS_TPAGOS.
   Despues de correrlo: publicar la funcion externa LINKS_TPAGOS (accion CONSULTAR_BANCARD) y enviar el
   formulario abm/LINKS_TPAGOS; antes de eso, la solapa nueva falla porque la funcion no conoce la accion.
   ===================================================================================== */

/* ----- 15_tabla_bancard_montos_tpagos.sql ----- */
CREATE TABLE BANCARD_MONTOS_TPAGOS (
    COD_LINK_TPAGO       INTEGER        NOT NULL,
    LINK_ALIAS           VARCHAR(20)    NOT NULL,
    MONTO_BANCARD        DECIMAL(18, 3),            -- ultimo monto confirmado por Bancard (NULL si nunca se obtuvo)
    ESTADO_CONSULTA      VARCHAR(30)    NOT NULL,   -- resultado de la ULTIMA consulta
    HTTP_STATUS          INTEGER,
    MENSAJE_ERROR        VARCHAR(500),
    FECHA_HORA_CONSULTA  TIMESTAMP      DEFAULT CURRENT_TIMESTAMP NOT NULL,

    CONSTRAINT PK_BANCARD_MONTOS_TPAGOS PRIMARY KEY (COD_LINK_TPAGO),
    CONSTRAINT FK_BANCARD_MONTOS_TPAGOS_LINK FOREIGN KEY (COD_LINK_TPAGO)
        REFERENCES LINKS_TPAGOS (COD_LINK_TPAGO),
    CONSTRAINT CHK_BANCARD_MONTOS_ESTADO CHECK (ESTADO_CONSULTA IN
        ('OK', 'NO_ENCONTRADO', 'ERROR_API', 'ERROR_COMUNICACION'))
);

CREATE INDEX IDX_BANCARD_MONTOS_TPAGOS_FECHA ON BANCARD_MONTOS_TPAGOS (FECHA_HORA_CONSULTA);


/* ----- 16_prv_get_ctx_monto_tpago_bancard.sql ----- */
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_GET_CTX_MONTO_TPAGO (
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    COD_CLIENTE INTEGER,
    NOMBRE VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    IMPORTE_CONTRATO DECIMAL(18, 3),
    CONTRATO_ACTIVO SMALLINT,
    COD_LINK_TPAGO INTEGER,
    LINK_ALIAS VARCHAR(20),
    MONTO_LINK DECIMAL(18, 3),
    CANT_LINKS_VIG INTEGER,
    CANT_CONTRATOS_ACT INTEGER,
    PERMITE_ACTUALIZAR SMALLINT,
    MOTIVO_BLOQUEO VARCHAR(200),
    MONTO_BANCARD DECIMAL(18, 3),
    FECHA_CONSULTA_BANCARD TIMESTAMP,
    ESTADO_CONSULTA_BANCARD VARCHAR(30)
)
AS
DECLARE VARIABLE V_MENSAJE_CONSULTA VARCHAR(500);
BEGIN
  /* Nombre: PRV_GET_CTX_MONTO_TPAGO
     Descripcion: dado un contrato (CONFIG_CUOTAS_PERIODICAS), devuelve su importe, el cliente,
       la suscripcion TPago vigente mas reciente del documento del cliente, el monto REAL que
       Bancard debita por esa suscripcion (BANCARD_MONTOS_TPAGOS) y si se puede actualizar.
       - Vinculo: LINKS_TPAGOS.NRO_DOCUMENTO = CLIENTES.NRO_DOCUMENTO (igual que TPAGO_EVENTO;
         LINKS_TPAGOS.CONTRATO esta vacio en ODONTOS).
       - Link vigente: PERIODICIDAD = 1, FECHA_SUSCRIPCION con valor y FECHA_FIN >= hoy. El mas
         reciente por FECHA_HORA_CREADO y COD_LINK_TPAGO.
       - Contrato activo: FECHA_BAJA nula y ESTADOS_DEUDAS.ACTIVA = 1 (criterio de TPAGO_EVENTO).
       - Monto de referencia: MONTO_BANCARD, solo si la ultima consulta a Bancard fue OK. MONTO_LINK
         (sistema) no se usa para decidir: el sistema no esta bien actualizado.
       - PERMITE_ACTUALIZAR = 1 solo con un unico link vigente, un unico contrato activo que sea
         este mismo, importe mayor a 0 y monto de Bancard consultado. Si no, MOTIVO_BLOQUEO dice por que.
     Precondiciones: P_COD_CONFIGURACION existe en CONFIG_CUOTAS_PERIODICAS.
     Postcondiciones: devuelve una sola fila; no modifica datos. COD_LINK_TPAGO es NULL si el
       documento no tiene suscripcion vigente.
     Ultima modificacion: 2026-12-02 - monto real de Bancard como referencia (design.md D10).
       Antes: 2026-11-24 - change dencinaodo-tpagos-validar-montos-contrato */

  SELECT S.COD_CLIENTE, C.NOMBRE, C.NRO_DOCUMENTO, S.IMPORTE,
         IIF((S.FECHA_BAJA IS NULL) AND (COALESCE(E.ACTIVA, 0) = 1), 1, 0)
  FROM CONFIG_CUOTAS_PERIODICAS S
  INNER JOIN CLIENTES C ON C.COD_CLIENTE = S.COD_CLIENTE
  LEFT JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = S.COD_ESTADO_DEUDA
  WHERE S.COD_CONFIGURACION = :P_COD_CONFIGURACION
  INTO :COD_CLIENTE, :NOMBRE, :NRO_DOCUMENTO, :IMPORTE_CONTRATO, :CONTRATO_ACTIVO;

  /* Suscripcion vigente mas reciente del documento */
  COD_LINK_TPAGO = NULL;
  LINK_ALIAS = NULL;
  MONTO_LINK = NULL;
  SELECT FIRST 1 L.COD_LINK_TPAGO, TRIM(L.LINK_ALIAS), L.MONTO
  FROM LINKS_TPAGOS L
  WHERE L.NRO_DOCUMENTO = :NRO_DOCUMENTO
    AND L.PERIODICIDAD = 1
    AND L.FECHA_SUSCRIPCION IS NOT NULL
    AND L.FECHA_FIN >= CURRENT_DATE
  ORDER BY L.FECHA_HORA_CREADO DESC, L.COD_LINK_TPAGO DESC
  INTO :COD_LINK_TPAGO, :LINK_ALIAS, :MONTO_LINK;

  SELECT COUNT(*)
  FROM LINKS_TPAGOS L
  WHERE L.NRO_DOCUMENTO = :NRO_DOCUMENTO
    AND L.PERIODICIDAD = 1
    AND L.FECHA_SUSCRIPCION IS NOT NULL
    AND L.FECHA_FIN >= CURRENT_DATE
  INTO :CANT_LINKS_VIG;

  SELECT COUNT(*)
  FROM CONFIG_CUOTAS_PERIODICAS F
  INNER JOIN ESTADOS_DEUDAS E ON E.COD_ESTADO_DEUDA = F.COD_ESTADO_DEUDA AND E.ACTIVA = 1
  WHERE F.COD_CLIENTE = :COD_CLIENTE
    AND F.FECHA_BAJA IS NULL
  INTO :CANT_CONTRATOS_ACT;

  /* [2026-12-02] Monto real que Bancard debita (ultima consulta guardada) */
  MONTO_BANCARD = NULL;
  FECHA_CONSULTA_BANCARD = NULL;
  ESTADO_CONSULTA_BANCARD = NULL;
  V_MENSAJE_CONSULTA = NULL;
  IF (:COD_LINK_TPAGO IS NOT NULL) THEN
  BEGIN
    SELECT B.MONTO_BANCARD, B.FECHA_HORA_CONSULTA, B.ESTADO_CONSULTA, B.MENSAJE_ERROR
    FROM BANCARD_MONTOS_TPAGOS B
    WHERE B.COD_LINK_TPAGO = :COD_LINK_TPAGO
    INTO :MONTO_BANCARD, :FECHA_CONSULTA_BANCARD, :ESTADO_CONSULTA_BANCARD, :V_MENSAJE_CONSULTA;

    /* Solo vale como referencia si la ultima consulta salio bien */
    IF (COALESCE(:ESTADO_CONSULTA_BANCARD, '') <> 'OK') THEN
      MONTO_BANCARD = NULL;
  END

  /* Regla de actualizacion (design.md D3 + D10). El orden define el motivo que se muestra. */
  PERMITE_ACTUALIZAR = 0;
  MOTIVO_BLOQUEO = NULL;

  IF (:CANT_LINKS_VIG = 0) THEN
    MOTIVO_BLOQUEO = 'El cliente no tiene una suscripcion TPago vigente';
  ELSE IF (:CANT_LINKS_VIG > 1) THEN
    MOTIVO_BLOQUEO = 'El cliente tiene ' || :CANT_LINKS_VIG
                  || ' suscripciones TPago vigentes: no se sabe cual corregir';
  ELSE IF (:CANT_CONTRATOS_ACT = 0) THEN
    MOTIVO_BLOQUEO = 'El cliente no tiene un contrato activo';
  ELSE IF (:CANT_CONTRATOS_ACT > 1) THEN
    MOTIVO_BLOQUEO = 'El cliente tiene ' || :CANT_CONTRATOS_ACT
                  || ' contratos activos: no se sabe cual cobra la suscripcion';
  ELSE IF (:CONTRATO_ACTIVO = 0) THEN
    MOTIVO_BLOQUEO = 'El contrato no esta activo (el cliente tiene otro contrato activo)';
  ELSE IF (COALESCE(:IMPORTE_CONTRATO, 0) <= 0) THEN
    MOTIVO_BLOQUEO = 'El contrato no tiene un importe mayor a 0';
  ELSE IF (:ESTADO_CONSULTA_BANCARD IS NULL) THEN
    MOTIVO_BLOQUEO = 'Monto de Bancard sin consultar';
  ELSE IF (:ESTADO_CONSULTA_BANCARD <> 'OK') THEN
    MOTIVO_BLOQUEO = LEFT('No se pudo consultar el monto en Bancard (' || :ESTADO_CONSULTA_BANCARD
                  || ')' || IIF(:V_MENSAJE_CONSULTA IS NULL, '', ': ' || :V_MENSAJE_CONSULTA), 200);
  ELSE
    PERMITE_ACTUALIZAR = 1;

  SUSPEND;
END^

SET TERM ; ^


/* ----- 17_proc_val_act_monto_tpago_bancard.sql ----- */
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_VAL_ACT_MONTO_TPAGO (
    P_COD_LINK_TPAGO INTEGER,
    P_COD_CONFIGURACION INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    LINK_ALIAS VARCHAR(20),
    COD_CLIENTE INTEGER,
    MONTO_ANTERIOR DECIMAL(18, 3),
    MONTO_NUEVO DECIMAL(18, 3)
)
AS
DECLARE VARIABLE V_COD_LINK_VIG INTEGER;
DECLARE VARIABLE V_PERMITE SMALLINT;
DECLARE VARIABLE V_MOTIVO VARCHAR(200);
DECLARE VARIABLE V_MONTO_BANCARD DECIMAL(18, 3);
DECLARE VARIABLE V_FECHA_CONSULTA TIMESTAMP;
BEGIN
  /* Nombre: PROC_VAL_ACT_MONTO_TPAGO
     Descripcion: vuelve a calcular en el servidor si la suscripcion P_COD_LINK_TPAGO se puede
       actualizar con el importe del contrato P_COD_CONFIGURACION, sin confiar en montos de la
       pantalla (design.md D4/D5). Devuelve el alias a enviar a Bancard, el monto REAL que Bancard
       debita hoy (MONTO_ANTERIOR, ultima consulta a Bancard) y el importe del contrato (MONTO_NUEVO).
       Rechaza si la consulta a Bancard tiene mas de 2 horas: hay que volver a buscar.
       Contrato RESULTADO/MENSAJE_ERROR. No modifica datos.
     Ultima modificacion: 2026-12-02 - monto de referencia = Bancard real (design.md D10).
       Antes: 2026-11-24 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF ((:P_COD_LINK_TPAGO IS NULL) OR (:P_COD_CONFIGURACION IS NULL)) THEN
  BEGIN
    MENSAJE_ERROR = 'Faltan el link o el contrato a actualizar';
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM CONFIG_CUOTAS_PERIODICAS S
                 WHERE S.COD_CONFIGURACION = :P_COD_CONFIGURACION)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el contrato ' || :P_COD_CONFIGURACION;
    SUSPEND;
    EXIT;
  END

  IF (NOT EXISTS(SELECT 1 FROM LINKS_TPAGOS L WHERE L.COD_LINK_TPAGO = :P_COD_LINK_TPAGO)) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el link TPago ' || :P_COD_LINK_TPAGO;
    SUSPEND;
    EXIT;
  END

  SELECT X.COD_CLIENTE, X.COD_LINK_TPAGO, X.LINK_ALIAS, X.MONTO_BANCARD, X.IMPORTE_CONTRATO,
         X.PERMITE_ACTUALIZAR, X.MOTIVO_BLOQUEO, X.FECHA_CONSULTA_BANCARD
  FROM PRV_GET_CTX_MONTO_TPAGO(:P_COD_CONFIGURACION) X
  INTO :COD_CLIENTE, :V_COD_LINK_VIG, :LINK_ALIAS, :V_MONTO_BANCARD, :MONTO_NUEVO,
       :V_PERMITE, :V_MOTIVO, :V_FECHA_CONSULTA;

  MONTO_ANTERIOR = :V_MONTO_BANCARD;

  IF (COALESCE(:V_PERMITE, 0) <> 1) THEN
  BEGIN
    MENSAJE_ERROR = COALESCE(:V_MOTIVO, 'La suscripcion no se puede actualizar');
    SUSPEND;
    EXIT;
  END

  IF (:V_COD_LINK_VIG IS DISTINCT FROM :P_COD_LINK_TPAGO) THEN
  BEGIN
    MENSAJE_ERROR = 'El link indicado ya no es la suscripcion vigente del contrato (vigente: '
                 || COALESCE(:LINK_ALIAS, '-') || '). Vuelva a buscar';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(:LINK_ALIAS, '') = '') THEN
  BEGIN
    MENSAJE_ERROR = 'El link TPago no tiene alias: no se puede actualizar en Bancard';
    SUSPEND;
    EXIT;
  END

  IF (DATEDIFF(MINUTE, :V_FECHA_CONSULTA, CURRENT_TIMESTAMP) > 120) THEN
  BEGIN
    MENSAJE_ERROR = 'El monto de Bancard se consulto hace mas de 2 horas: vuelva a buscar para refrescarlo';
    SUSPEND;
    EXIT;
  END

  IF (:MONTO_ANTERIOR IS NOT DISTINCT FROM :MONTO_NUEVO) THEN
  BEGIN
    MENSAJE_ERROR = 'El monto de Bancard ya coincide con el contrato';
    SUSPEND;
    EXIT;
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^


/* ----- 18_proc_list_dif_montos_tpago_bancard.sql ----- */
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_DIF_MONTOS_TPAGO (
    P_DIAS INTEGER
)
RETURNS (
    COD_CONFIGURACION INTEGER,
    COD_CLIENTE INTEGER,
    NOMBRE VARCHAR(100),
    NRO_DOCUMENTO VARCHAR(30),
    IMPORTE_CONTRATO NUMERIC(18, 3),
    COD_LINK_TPAGO INTEGER,
    LINK_ALIAS VARCHAR(20),
    MONTO_LINK NUMERIC(18, 3),
    DIFERENCIA NUMERIC(18, 3),
    CANT_LINKS_VIG INTEGER,
    CANT_CONTRATOS_ACT INTEGER,
    PERMITE_ACTUALIZAR SMALLINT,
    MOTIVO_BLOQUEO VARCHAR(200),
    ULT_FECHA_ACT TIMESTAMP,
    ULT_ESTADO_ACT VARCHAR(30),
    MONTO_BANCARD NUMERIC(18, 3),
    FECHA_CONSULTA_BANCARD TIMESTAMP,
    ESTADO_CONSULTA_BANCARD VARCHAR(30)
)
AS
DECLARE VARIABLE V_DIAS INTEGER;
DECLARE VARIABLE V_CONTRATO_ACTIVO SMALLINT;
DECLARE VARIABLE V_ULT_LOTE INTEGER;
DECLARE VARIABLE V_REFERENCIA DECIMAL(18, 3);
BEGIN
  /* Nombre: PROC_LIST_DIF_MONTOS_TPAGO
     Descripcion: contratos cobrados por TPago en los ultimos P_DIAS dias (cuota imputada con un
       comprobante de tipo CODIGO = 'TPAGO', design.md D2) cuyo IMPORTE difiere del monto que
       BANCARD debita por la suscripcion vigente del cliente (design.md D10). Una fila por contrato,
       con el monto del sistema (MONTO_LINK), el de Bancard (MONTO_BANCARD), PERMITE_ACTUALIZAR /
       MOTIVO_BLOQUEO (regla de PRV_GET_CTX_MONTO_TPAGO) y el ultimo intento de actualizacion
       registrado en ACT_MONTOS_TPAGOS. Listado: sin contrato RESULTADO/MENSAJE_ERROR.
       P_DIAS nulo o <= 0 se toma como 30 (el formulario ya lo valida).
     Ultima modificacion: 2026-12-08 - el cruce es solo contra el monto real de Bancard, sin respaldo en MONTO_LINK (design.md D10).
       Antes: 2026-12-02 - cruce contra el monto real de Bancard con respaldo en el del sistema.
       Antes: 2026-11-25 - una actualizacion en curso bloquea la fila (design.md D9) */
  V_DIAS = IIF(COALESCE(:P_DIAS, 0) <= 0, 30, :P_DIAS);

  FOR
    SELECT DISTINCT S.COD_CONFIGURACION
    FROM CONFIG_CUOTAS_PERIODICAS S
    INNER JOIN CUOTAS_PERIODICAS CC ON CC.COD_CONFIGURACION = S.COD_CONFIGURACION
    INNER JOIN COMPROBANTES CP ON CP.COD_TALONARIO = CC.COD_TALONARIO_IMPUTACION
                              AND CP.NRO_COMPROBANTE = CC.NRO_COMPROBANTE_IMPUTACION
    INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE
    WHERE CC.FECHA_CUOTA > CURRENT_DATE - :V_DIAS
      AND TC.CODIGO = 'TPAGO'
    ORDER BY 1
    INTO :COD_CONFIGURACION
  DO
  BEGIN
    SELECT X.COD_CLIENTE, X.NOMBRE, X.NRO_DOCUMENTO, X.IMPORTE_CONTRATO, X.CONTRATO_ACTIVO,
           X.COD_LINK_TPAGO, X.LINK_ALIAS, X.MONTO_LINK, X.CANT_LINKS_VIG, X.CANT_CONTRATOS_ACT,
           X.PERMITE_ACTUALIZAR, X.MOTIVO_BLOQUEO,
           X.MONTO_BANCARD, X.FECHA_CONSULTA_BANCARD, X.ESTADO_CONSULTA_BANCARD
    FROM PRV_GET_CTX_MONTO_TPAGO(:COD_CONFIGURACION) X
    INTO :COD_CLIENTE, :NOMBRE, :NRO_DOCUMENTO, :IMPORTE_CONTRATO, :V_CONTRATO_ACTIVO,
         :COD_LINK_TPAGO, :LINK_ALIAS, :MONTO_LINK, :CANT_LINKS_VIG, :CANT_CONTRATOS_ACT,
         :PERMITE_ACTUALIZAR, :MOTIVO_BLOQUEO,
         :MONTO_BANCARD, :FECHA_CONSULTA_BANCARD, :ESTADO_CONSULTA_BANCARD;

    /* Referencia: SOLO el monto real de Bancard. Nunca se cruza contra LINKS_TPAGOS.MONTO.
       Sin monto de Bancard (consulta fallida o pendiente) la fila se muestra bloqueada, sin diferencia. */
    V_REFERENCIA = :MONTO_BANCARD;

    IF ((:COD_LINK_TPAGO IS NOT NULL) AND (:V_REFERENCIA IS NULL OR :V_REFERENCIA <> :IMPORTE_CONTRATO)) THEN
    BEGIN
      DIFERENCIA = IIF(:V_REFERENCIA IS NULL, NULL, COALESCE(:IMPORTE_CONTRATO, 0) - :V_REFERENCIA);

      IF (:V_REFERENCIA IS NULL) THEN
      BEGIN
        PERMITE_ACTUALIZAR = 0;
        MOTIVO_BLOQUEO = 'Sin monto de Bancard (consulta: ' || COALESCE(:ESTADO_CONSULTA_BANCARD, 'NO CONSULTADO') || ')';
      END

      ULT_FECHA_ACT = NULL;
      ULT_ESTADO_ACT = NULL;
      V_ULT_LOTE = NULL;
      SELECT FIRST 1 COALESCE(A.FECHA_HORA_PROCESO, A.FECHA_HORA), A.ESTADO, A.COD_LOTE
      FROM ACT_MONTOS_TPAGOS A
      WHERE A.COD_LINK_TPAGO = :COD_LINK_TPAGO
      ORDER BY A.COD_ACT_MONTO_TPAGO DESC
      INTO :ULT_FECHA_ACT, :ULT_ESTADO_ACT, :V_ULT_LOTE;

      /* Actualizacion en curso: no se vuelve a encolar (design.md D9) */
      IF (:ULT_ESTADO_ACT IN ('PENDIENTE', 'EN_PROCESO')) THEN
      BEGIN
        PERMITE_ACTUALIZAR = 0;
        MOTIVO_BLOQUEO = 'Actualizacion en curso (lote ' || COALESCE(:V_ULT_LOTE, 0) || ')';
      END

      SUSPEND;
    END
  END
END^

SET TERM ; ^


/* ----- 19_proc_set_act_monto_tpago_fin_bancard.sql ----- */
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_ACT_MONTO_TPAGO_FIN (
    P_COD_ACT_MONTO_TPAGO INTEGER,
    P_ESTADO VARCHAR(30),
    P_HTTP_STATUS INTEGER,
    P_RESPUESTA BLOB SUB_TYPE 1,
    P_MENSAJE_ERROR VARCHAR(500)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_ESTADO VARCHAR(30);
DECLARE VARIABLE V_COD_LINK INTEGER;
DECLARE VARIABLE V_MONTO_NUEVO DECIMAL(18, 3);
DECLARE VARIABLE V_LINK_ALIAS VARCHAR(20);
BEGIN
  /* Nombre: PROC_SET_ACT_MONTO_TPAGO_FIN
     Descripcion: registra el resultado de Bancard de un item EN_PROCESO de la cola.
       Con P_ESTADO = 'ACTUALIZADO' (Bancard acepto) pasa LINKS_TPAGOS.MONTO y el monto guardado de
       Bancard (BANCARD_MONTOS_TPAGOS) al MONTO_NUEVO del item; con SIMULADO o con error no los toca.
       No revalida la regla: Bancard ya respondio y el registro tiene que reflejarlo.
       Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-12-02 - sincroniza tambien BANCARD_MONTOS_TPAGOS (design.md D10).
       Antes: 2026-11-25 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (COALESCE(:P_ESTADO, '') NOT IN ('ACTUALIZADO', 'SIMULADO', 'ERROR_API', 'ERROR_COMUNICACION')) THEN
  BEGIN
    MENSAJE_ERROR = 'Estado de actualizacion invalido: ' || COALESCE(:P_ESTADO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  SELECT A.ESTADO, A.COD_LINK_TPAGO, A.MONTO_NUEVO, A.LINK_ALIAS
  FROM ACT_MONTOS_TPAGOS A
  WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO
  INTO :V_ESTADO, :V_COD_LINK, :V_MONTO_NUEVO, :V_LINK_ALIAS;

  IF (:V_ESTADO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el item de actualizacion ' || COALESCE(:P_COD_ACT_MONTO_TPAGO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF (:V_ESTADO <> 'EN_PROCESO') THEN
  BEGIN
    MENSAJE_ERROR = 'El item no esta en proceso (estado ' || :V_ESTADO || ')';
    SUSPEND;
    EXIT;
  END

  UPDATE ACT_MONTOS_TPAGOS A
  SET A.ESTADO = :P_ESTADO,
      A.HTTP_STATUS = :P_HTTP_STATUS,
      A.RESPUESTA = :P_RESPUESTA,
      A.MENSAJE_ERROR = :P_MENSAJE_ERROR,
      A.FECHA_HORA_PROCESO = CURRENT_TIMESTAMP
  WHERE A.COD_ACT_MONTO_TPAGO = :P_COD_ACT_MONTO_TPAGO;

  IF (:P_ESTADO = 'ACTUALIZADO') THEN
  BEGIN
    UPDATE LINKS_TPAGOS L
    SET L.MONTO = :V_MONTO_NUEVO
    WHERE L.COD_LINK_TPAGO = :V_COD_LINK;

    UPDATE BANCARD_MONTOS_TPAGOS B
    SET B.MONTO_BANCARD = :V_MONTO_NUEVO,
        B.ESTADO_CONSULTA = 'OK',
        B.HTTP_STATUS = :P_HTTP_STATUS,
        B.MENSAJE_ERROR = NULL,
        B.FECHA_HORA_CONSULTA = CURRENT_TIMESTAMP
    WHERE B.COD_LINK_TPAGO = :V_COD_LINK;

    IF (ROW_COUNT = 0) THEN
      INSERT INTO BANCARD_MONTOS_TPAGOS (COD_LINK_TPAGO, LINK_ALIAS, MONTO_BANCARD, ESTADO_CONSULTA,
          HTTP_STATUS, MENSAJE_ERROR, FECHA_HORA_CONSULTA)
      VALUES (:V_COD_LINK, :V_LINK_ALIAS, :V_MONTO_NUEVO, 'OK', :P_HTTP_STATUS, NULL, CURRENT_TIMESTAMP);
  END

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^


/* ----- 20_proc_list_cand_bancard_tpago.sql ----- */
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_CAND_BANCARD_TPAGO (
    P_DIAS INTEGER,
    P_MINUTOS_CACHE INTEGER
)
RETURNS (
    COD_LINK_TPAGO INTEGER,
    LINK_ALIAS VARCHAR(20)
)
AS
DECLARE VARIABLE V_DIAS INTEGER;
DECLARE VARIABLE V_MINUTOS INTEGER;
DECLARE VARIABLE V_COD_CONFIGURACION INTEGER;
BEGIN
  /* Nombre: PROC_LIST_CAND_BANCARD_TPAGO
     Descripcion: suscripciones TPago vigentes de los contratos cobrados por TPago en los ultimos
       P_DIAS dias (mismo universo que PROC_LIST_DIF_MONTOS_TPAGO, design.md D2) cuyo monto en
       Bancard hay que consultar: las que nunca se consultaron, las que dieron error en la ultima
       consulta y las consultadas hace mas de P_MINUTOS_CACHE minutos (default 15). Las consultadas
       hace menos quedan afuera, asi buscar varias veces seguidas no repite las llamadas a Bancard.
       El mismo link puede salir mas de una vez (un cliente con varios contratos): quien llama lo
       deduplica. Listado: sin contrato RESULTADO/MENSAJE_ERROR. No modifica datos.
     Ultima modificacion: 2026-12-02 - change dencinaodo-tpagos-validar-montos-contrato (design.md D10) */
  V_DIAS = IIF(COALESCE(:P_DIAS, 0) <= 0, 30, :P_DIAS);
  V_MINUTOS = IIF(COALESCE(:P_MINUTOS_CACHE, 0) <= 0, 15, :P_MINUTOS_CACHE);

  FOR
    SELECT DISTINCT S.COD_CONFIGURACION
    FROM CONFIG_CUOTAS_PERIODICAS S
    INNER JOIN CUOTAS_PERIODICAS CC ON CC.COD_CONFIGURACION = S.COD_CONFIGURACION
    INNER JOIN COMPROBANTES CP ON CP.COD_TALONARIO = CC.COD_TALONARIO_IMPUTACION
                              AND CP.NRO_COMPROBANTE = CC.NRO_COMPROBANTE_IMPUTACION
    INNER JOIN TIPOS_COMPROBANTES TC ON TC.COD_TIPO_COMPROBANTE = CP.COD_TIPO_COMPROBANTE
    WHERE CC.FECHA_CUOTA > CURRENT_DATE - :V_DIAS
      AND TC.CODIGO = 'TPAGO'
    ORDER BY 1
    INTO :V_COD_CONFIGURACION
  DO
  BEGIN
    COD_LINK_TPAGO = NULL;
    LINK_ALIAS = NULL;
    SELECT X.COD_LINK_TPAGO, X.LINK_ALIAS
    FROM PRV_GET_CTX_MONTO_TPAGO(:V_COD_CONFIGURACION) X
    INTO :COD_LINK_TPAGO, :LINK_ALIAS;

    IF ((:COD_LINK_TPAGO IS NOT NULL) AND (COALESCE(:LINK_ALIAS, '') <> '')) THEN
    BEGIN
      IF (NOT EXISTS(SELECT 1 FROM BANCARD_MONTOS_TPAGOS B
                     WHERE B.COD_LINK_TPAGO = :COD_LINK_TPAGO
                       AND B.ESTADO_CONSULTA = 'OK'
                       AND B.FECHA_HORA_CONSULTA > DATEADD(-:V_MINUTOS MINUTE TO CURRENT_TIMESTAMP))) THEN
        SUSPEND;
    END
  END
END^

SET TERM ; ^


/* ----- 21_proc_set_monto_bancard_tpago.sql ----- */
SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_MONTO_BANCARD_TPAGO (
    P_COD_LINK_TPAGO INTEGER,
    P_MONTO_BANCARD DECIMAL(18, 3),
    P_ESTADO_CONSULTA VARCHAR(30),
    P_HTTP_STATUS INTEGER,
    P_MENSAJE_ERROR VARCHAR(500)
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
DECLARE VARIABLE V_LINK_ALIAS VARCHAR(20);
BEGIN
  /* Nombre: PROC_SET_MONTO_BANCARD_TPAGO
     Descripcion: guarda en BANCARD_MONTOS_TPAGOS el resultado de consultar a Bancard el monto de
       la suscripcion P_COD_LINK_TPAGO.
       - Con P_ESTADO_CONSULTA = 'OK' guarda P_MONTO_BANCARD (obligatorio, mayor o igual a 0).
       - Con NO_ENCONTRADO o con error, conserva el ultimo monto que se tenia (si habia) y deja
         el estado y el mensaje: la grilla muestra que no se pudo consultar.
       Una fila por link. No toca LINKS_TPAGOS: el monto del sistema es solo informativo.
       Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-12-02 - change dencinaodo-tpagos-validar-montos-contrato (design.md D10) */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;

  IF (COALESCE(:P_ESTADO_CONSULTA, '') NOT IN ('OK', 'NO_ENCONTRADO', 'ERROR_API', 'ERROR_COMUNICACION')) THEN
  BEGIN
    MENSAJE_ERROR = 'Estado de consulta invalido: ' || COALESCE(:P_ESTADO_CONSULTA, '(vacio)');
    SUSPEND;
    EXIT;
  END

  SELECT TRIM(L.LINK_ALIAS)
  FROM LINKS_TPAGOS L
  WHERE L.COD_LINK_TPAGO = :P_COD_LINK_TPAGO
  INTO :V_LINK_ALIAS;

  IF (:V_LINK_ALIAS IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'No existe el link TPago ' || COALESCE(:P_COD_LINK_TPAGO, '(vacio)');
    SUSPEND;
    EXIT;
  END

  IF ((:P_ESTADO_CONSULTA = 'OK') AND (COALESCE(:P_MONTO_BANCARD, -1) < 0)) THEN
  BEGIN
    MENSAJE_ERROR = 'La consulta OK requiere el monto de Bancard (mayor o igual a 0)';
    SUSPEND;
    EXIT;
  END

  UPDATE BANCARD_MONTOS_TPAGOS B
  SET B.MONTO_BANCARD = IIF(:P_ESTADO_CONSULTA = 'OK', :P_MONTO_BANCARD, B.MONTO_BANCARD),
      B.ESTADO_CONSULTA = :P_ESTADO_CONSULTA,
      B.HTTP_STATUS = :P_HTTP_STATUS,
      B.MENSAJE_ERROR = IIF(:P_ESTADO_CONSULTA = 'OK', NULL, LEFT(:P_MENSAJE_ERROR, 500)),
      B.FECHA_HORA_CONSULTA = CURRENT_TIMESTAMP
  WHERE B.COD_LINK_TPAGO = :P_COD_LINK_TPAGO;

  IF (ROW_COUNT = 0) THEN
    INSERT INTO BANCARD_MONTOS_TPAGOS (COD_LINK_TPAGO, LINK_ALIAS, MONTO_BANCARD, ESTADO_CONSULTA,
        HTTP_STATUS, MENSAJE_ERROR, FECHA_HORA_CONSULTA)
    VALUES (:P_COD_LINK_TPAGO, :V_LINK_ALIAS,
        IIF(:P_ESTADO_CONSULTA = 'OK', :P_MONTO_BANCARD, NULL), :P_ESTADO_CONSULTA, :P_HTTP_STATUS,
        IIF(:P_ESTADO_CONSULTA = 'OK', NULL, LEFT(:P_MENSAJE_ERROR, 500)), CURRENT_TIMESTAMP);

  RESULTADO = 1;
  SUSPEND;
END^

SET TERM ; ^


COMMIT;

/* VERIFICACION */
SELECT TRIM(RDB$PROCEDURE_NAME) AS PROCEDIMIENTO, RDB$VALID_BLR AS VALIDO FROM RDB$PROCEDURES
WHERE RDB$PROCEDURE_NAME IN ('PRV_GET_CTX_MONTO_TPAGO','PROC_VAL_ACT_MONTO_TPAGO','PROC_LIST_DIF_MONTOS_TPAGO',
  'PROC_SET_ACT_MONTO_TPAGO_FIN','PROC_LIST_CAND_BANCARD_TPAGO','PROC_SET_MONTO_BANCARD_TPAGO'); -- 6 filas, VALIDO = 1
SELECT COUNT(*) FROM BANCARD_MONTOS_TPAGOS; -- 0
