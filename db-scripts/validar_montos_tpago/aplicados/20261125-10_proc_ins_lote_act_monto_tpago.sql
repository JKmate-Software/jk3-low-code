-- Change: dencinaodo-tpagos-validar-montos-contrato | Task: 1.9 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-25
/* =====================================================================================
   Change   : dencinaodo-tpagos-validar-montos-contrato | Task 1.9 | Destino: DESARROLLO
   Script 10: PROC_INS_LOTE_ACT_MONTO_TPAGO (NUEVO, publico, webservice del mismo nombre).
   Encola en ACT_MONTOS_TPAGOS, como PENDIENTE y con un COD_LOTE nuevo, los items que el
   usuario confirmo en la solapa "Diferencias de monto" (design.md D9). No llama a Bancard:
   eso lo hace despues la funcion externa LINKS_TPAGOS (ACCION = "PROCESAR_PENDIENTES").
   Requiere los scripts 05 (PROC_VAL_ACT_MONTO_TPAGO) y 08.

   Inverso:
     DROP PROCEDURE PROC_INS_LOTE_ACT_MONTO_TPAGO;
   ===================================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_INS_LOTE_ACT_MONTO_TPAGO (
    P_ITEMS BLOB SUB_TYPE 1,
    P_COD_USUARIO INTEGER
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500),
    COD_LOTE INTEGER,
    ENCOLADOS INTEGER,
    RECHAZADOS INTEGER,
    DETALLE_RECHAZOS VARCHAR(4000)
)
AS
DECLARE VARIABLE V_RESTO BLOB SUB_TYPE 1;
DECLARE VARIABLE V_LINEA VARCHAR(1000);
DECLARE VARIABLE V_POS INTEGER;
DECLARE VARIABLE V_SEP INTEGER;
DECLARE VARIABLE V_TXT_LINK VARCHAR(1000);
DECLARE VARIABLE V_TXT_CONF VARCHAR(1000);
DECLARE VARIABLE V_COD_LINK INTEGER;
DECLARE VARIABLE V_COD_CONF INTEGER;
DECLARE VARIABLE V_MOTIVO VARCHAR(500);
DECLARE VARIABLE V_VAL_RESULTADO SMALLINT;
DECLARE VARIABLE V_VAL_MENSAJE VARCHAR(500);
DECLARE VARIABLE V_LINK_ALIAS VARCHAR(20);
DECLARE VARIABLE V_COD_CLIENTE INTEGER;
DECLARE VARIABLE V_MONTO_ANTERIOR DECIMAL(18, 3);
DECLARE VARIABLE V_MONTO_NUEVO DECIMAL(18, 3);
BEGIN
  /* Nombre: PROC_INS_LOTE_ACT_MONTO_TPAGO
     Descripcion: recibe en P_ITEMS una linea por suscripcion con el formato
       "COD_LINK_TPAGO;COD_CONFIGURACION" (BLOB en vez de una llamada por fila). Por cada linea:
       - si el link ya tiene una actualizacion PENDIENTE o EN_PROCESO, la rechaza;
       - si no, la valida con PROC_VAL_ACT_MONTO_TPAGO (mismo criterio que el listado) y, si pasa,
         la inserta como PENDIENTE con el alias y los montos que devuelve la validacion.
       Devuelve el lote, cuantas quedaron en cola y el detalle de las rechazadas.
       RESULTADO = 1 si al menos una quedo en cola. Contrato RESULTADO/MENSAJE_ERROR.
     Ultima modificacion: 2026-11-25 - change dencinaodo-tpagos-validar-montos-contrato */
  RESULTADO = 0;
  MENSAJE_ERROR = NULL;
  COD_LOTE = NULL;
  ENCOLADOS = 0;
  RECHAZADOS = 0;
  DETALLE_RECHAZOS = '';

  IF (NOT EXISTS(SELECT 1 FROM USUARIOS U WHERE U.COD_USUARIO = :P_COD_USUARIO)) THEN
  BEGIN
    MENSAJE_ERROR = 'Usuario invalido';
    SUSPEND;
    EXIT;
  END

  IF (COALESCE(CHAR_LENGTH(TRIM(:P_ITEMS)), 0) = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'No se recibieron suscripciones para actualizar';
    SUSPEND;
    EXIT;
  END

  COD_LOTE = NEXT VALUE FOR GEN_LOTES_ACT_MONTO_TPAGO;
  V_RESTO = REPLACE(:P_ITEMS, ASCII_CHAR(13), '') || ASCII_CHAR(10);

  WHILE (CHAR_LENGTH(:V_RESTO) > 0) DO
  BEGIN
    V_POS = POSITION(ASCII_CHAR(10) IN :V_RESTO);
    V_LINEA = TRIM(SUBSTRING(:V_RESTO FROM 1 FOR MINVALUE(:V_POS - 1, 1000)));
    V_RESTO = SUBSTRING(:V_RESTO FROM :V_POS + 1);

    IF (:V_LINEA <> '') THEN
    BEGIN
      V_MOTIVO = NULL;
      V_COD_LINK = NULL;
      V_COD_CONF = NULL;
      V_SEP = POSITION(';' IN :V_LINEA);
      V_TXT_LINK = IIF(:V_SEP > 1, TRIM(SUBSTRING(:V_LINEA FROM 1 FOR :V_SEP - 1)), '');
      V_TXT_CONF = IIF(:V_SEP > 1, TRIM(SUBSTRING(:V_LINEA FROM :V_SEP + 1)), '');

      IF ((:V_TXT_LINK SIMILAR TO '[0-9]{1,9}') AND (:V_TXT_CONF SIMILAR TO '[0-9]{1,9}')) THEN
      BEGIN
        V_COD_LINK = CAST(:V_TXT_LINK AS INTEGER);
        V_COD_CONF = CAST(:V_TXT_CONF AS INTEGER);

        IF (EXISTS(SELECT 1 FROM ACT_MONTOS_TPAGOS A
                   WHERE A.COD_LINK_TPAGO = :V_COD_LINK
                     AND A.ESTADO IN ('PENDIENTE', 'EN_PROCESO'))) THEN
          V_MOTIVO = 'La suscripcion ya tiene una actualizacion en curso';
        ELSE
        BEGIN
          V_VAL_RESULTADO = NULL;
          V_VAL_MENSAJE = NULL;
          SELECT V.RESULTADO, V.MENSAJE_ERROR, V.LINK_ALIAS, V.COD_CLIENTE, V.MONTO_ANTERIOR, V.MONTO_NUEVO
          FROM PROC_VAL_ACT_MONTO_TPAGO(:V_COD_LINK, :V_COD_CONF) V
          INTO :V_VAL_RESULTADO, :V_VAL_MENSAJE, :V_LINK_ALIAS, :V_COD_CLIENTE,
               :V_MONTO_ANTERIOR, :V_MONTO_NUEVO;

          IF (COALESCE(:V_VAL_RESULTADO, 0) = 1) THEN
          BEGIN
            INSERT INTO ACT_MONTOS_TPAGOS (COD_ACT_MONTO_TPAGO, COD_LINK_TPAGO, LINK_ALIAS,
                COD_CONFIGURACION, COD_CLIENTE, MONTO_ANTERIOR, MONTO_NUEVO, ESTADO,
                COD_USUARIO, FECHA_HORA, COD_LOTE)
            VALUES (NEXT VALUE FOR GEN_ACT_MONTOS_TPAGOS, :V_COD_LINK, :V_LINK_ALIAS,
                :V_COD_CONF, :V_COD_CLIENTE, :V_MONTO_ANTERIOR, :V_MONTO_NUEVO, 'PENDIENTE',
                :P_COD_USUARIO, CURRENT_TIMESTAMP, :COD_LOTE);
            ENCOLADOS = :ENCOLADOS + 1;
          END
          ELSE
            V_MOTIVO = COALESCE(:V_VAL_MENSAJE, 'La suscripcion no se puede actualizar');
        END
      END
      ELSE
        V_MOTIVO = 'Linea invalida (se espera COD_LINK_TPAGO;COD_CONFIGURACION): ' || LEFT(:V_LINEA, 100);

      IF (:V_MOTIVO IS NOT NULL) THEN
      BEGIN
        RECHAZADOS = :RECHAZADOS + 1;
        DETALLE_RECHAZOS = LEFT(:DETALLE_RECHAZOS
            || IIF(:DETALLE_RECHAZOS = '', '', ASCII_CHAR(10))
            || 'Contrato ' || COALESCE(:V_COD_CONF, 0) || ': ' || :V_MOTIVO, 4000);
      END
    END
  END

  IF (:ENCOLADOS > 0) THEN
    RESULTADO = 1;
  ELSE
    MENSAJE_ERROR = LEFT('Ninguna suscripcion quedo en cola. ' || :DETALLE_RECHAZOS, 500);

  SUSPEND;
END^

SET TERM ; ^
