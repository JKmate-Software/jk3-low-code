/* ==========================================================================
   Change OpenSpec: amo-alta-masiva-mantenimiento-criptas (tarea JKmate 6199, TK 69365)
   Formulario:      abm/mantenimiento_criptas (111741704)
   Version 2.       Requiere PRV_GET_CRIPTA_INI_MANT ya aplicado. Solo agrega las salidas MANZANA y
                    PARCELA: los parametros no cambian, el webservice no se toca.
   Webservice:      PROC_LIST_CRIPTAS_INI_MANT (se crea con crear_webservice_desde_procedure).
   ========================================================================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_CRIPTAS_INI_MANT (
    P_COD_PLANTILLA          INTEGER,
    P_FECHA_INICIO           DATE,
    P_INICIAR_ANIO_SIGUIENTE SMALLINT,
    P_COD_MANZANA            INTEGER,
    P_UBIC_LETRA_DESDE       VARCHAR(1),
    P_UBIC_NRO_DESDE         INTEGER,
    P_UBIC_LETRA_HASTA       VARCHAR(1),
    P_UBIC_NRO_HASTA         INTEGER,
    P_FECHA_CONS_DESDE       DATE,
    P_FECHA_CONS_HASTA       DATE
)
RETURNS (
    COD_PARCELA        INTEGER,
    COD_PROPUESTA      INTEGER,
    CONTRATO           INTEGER,
    COD_CLIENTE        INTEGER,
    CLIENTE            VARCHAR(100),
    UBICACION          VARCHAR(20),
    MANZANA            VARCHAR(40),
    PARCELA            VARCHAR(20),
    FECHA_CONSTRUCCION DATE,
    PRECIO_ANUAL       DECIMAL(18, 3),
    PRIMER_CARGO       DECIMAL(18, 3),
    RESULTADO          SMALLINT,
    MENSAJE_ERROR      VARCHAR(500)
)
AS
/* Nombre: PROC_LIST_CRIPTAS_INI_MANT
   Descripcion: busqueda de las criptas candidatas a iniciar el mantenimiento para el formulario
     web abm/mantenimiento_criptas (111741704). Recorre las parcelas con obra finalizada que
     cumplen los filtros y devuelve las que PRV_GET_CRIPTA_INI_MANT marca como candidatas
     (ES_CANDIDATA = 1), con el precio anual de lista y el primer cargo proporcional sugerido:
       PRIMER_CARGO = ROUND(PRECIO_ANUAL / 12 * (13 - mes de la fecha de inicio), 2)
     o 0 con P_INICIAR_ANIO_SIGUIENTE = 1 (design.md, Decision 9).
     Filtros opcionales (NULL = sin filtro), combinables:
       - P_COD_MANZANA sobre PARCELA.COD_MANZANA;
       - ubicacion desde/hasta sobre PARCELA.UBICACION_LETRA + UBICACION_NUMERO, comparando
         primero la letra y despues el numero. Una letra sin numero toma el rango completo de esa
         letra. Con el filtro de ubicacion activo, se excluyen las parcelas sin letra o sin numero;
       - fecha de construccion desde/hasta sobre la FECHA_CONSTRUCCION que devuelve el privado
         (COSTOS_PARCELAS.FECHA_DESDE del registro finalizado).
     Si falta la plantilla o la fecha de inicio, o la plantilla no pasa la validacion del privado
     (inexistente, sin categoria, no anual o con la lista de precios no vigente), devuelve una
     sola fila con RESULTADO = 0 y el motivo en MENSAJE_ERROR. Sin candidatas, no devuelve filas.
     Devuelve ademas MANZANA (MANZANA.NOMBRE de la parcela) y PARCELA (PARCELA.LEGAJO), que la
     grilla muestra al lado de la ubicacion.
   Ultima modificacion: 2026-10-01 -- change amo-alta-masiva-mantenimiento-criptas: salidas MANZANA
     y PARCELA. Anterior: 2026-09-30, alta. */

  DECLARE VARIABLE V_PLANTILLA_VALIDA SMALLINT;
  DECLARE VARIABLE V_ES_CANDIDATA     SMALLINT;
  DECLARE VARIABLE V_MOTIVO           VARCHAR(200);
  DECLARE VARIABLE V_MESES            INTEGER;
  DECLARE VARIABLE V_COD_PARCELA      INTEGER;
  DECLARE VARIABLE V_FILTRO_UBIC      SMALLINT;
  DECLARE VARIABLE V_LETRA_DESDE      VARCHAR(1);
  DECLARE VARIABLE V_LETRA_HASTA      VARCHAR(1);
  DECLARE VARIABLE V_NRO_DESDE        INTEGER;
  DECLARE VARIABLE V_NRO_HASTA        INTEGER;
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  /* ------------------------------------------------------------------ */
  /* Validaciones de cabecera                                            */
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

  SELECT R.PLANTILLA_VALIDA, R.MOTIVO
  FROM PRV_GET_CRIPTA_INI_MANT(:P_COD_PLANTILLA, :P_FECHA_INICIO, NULL, NULL) R
  INTO :V_PLANTILLA_VALIDA, :V_MOTIVO;

  IF (:V_PLANTILLA_VALIDA = 0) THEN
  BEGIN
    MENSAJE_ERROR = :V_MOTIVO;
    SUSPEND;
    EXIT;
  END

  /* Meses desde el mes de inicio (inclusive) hasta diciembre. */
  V_MESES = 13 - EXTRACT(MONTH FROM :P_FECHA_INICIO);

  /* Rango de ubicacion: una letra sin numero abarca toda la letra. */
  V_LETRA_DESDE = UPPER(NULLIF(TRIM(:P_UBIC_LETRA_DESDE), ''));
  V_LETRA_HASTA = UPPER(NULLIF(TRIM(:P_UBIC_LETRA_HASTA), ''));
  V_NRO_DESDE = COALESCE(:P_UBIC_NRO_DESDE, -2147483647);
  V_NRO_HASTA = COALESCE(:P_UBIC_NRO_HASTA, 2147483647);
  V_FILTRO_UBIC = IIF(:V_LETRA_DESDE IS NOT NULL OR :V_LETRA_HASTA IS NOT NULL, 1, 0);

  /* ------------------------------------------------------------------ */
  /* Candidatas                                                          */
  /* ------------------------------------------------------------------ */

  RESULTADO = 1;

  FOR
    SELECT DISTINCT CP.COD_PARCELA, MZ.NOMBRE, PA.LEGAJO
    FROM COSTOS_PARCELAS CP
    INNER JOIN PARCELA PA ON PA.COD_PARCELA = CP.COD_PARCELA
    LEFT JOIN MANZANA MZ ON MZ.COD_MANZANA = PA.COD_MANZANA
    WHERE CP.OBRA_FINALIZADA = 1
      AND (:P_COD_MANZANA IS NULL OR PA.COD_MANZANA = :P_COD_MANZANA)
      AND (:V_FILTRO_UBIC = 0 OR
           (PA.UBICACION_LETRA IS NOT NULL AND PA.UBICACION_NUMERO IS NOT NULL
            AND (:V_LETRA_DESDE IS NULL
                 OR UPPER(PA.UBICACION_LETRA) > :V_LETRA_DESDE
                 OR (UPPER(PA.UBICACION_LETRA) = :V_LETRA_DESDE AND PA.UBICACION_NUMERO >= :V_NRO_DESDE))
            AND (:V_LETRA_HASTA IS NULL
                 OR UPPER(PA.UBICACION_LETRA) < :V_LETRA_HASTA
                 OR (UPPER(PA.UBICACION_LETRA) = :V_LETRA_HASTA AND PA.UBICACION_NUMERO <= :V_NRO_HASTA))))
    INTO :V_COD_PARCELA, :MANZANA, :PARCELA
  DO
  BEGIN
    SELECT R.COD_PARCELA, R.COD_PROPUESTA, R.CONTRATO, R.COD_CLIENTE, R.CLIENTE, R.UBICACION,
           R.FECHA_CONSTRUCCION, R.PRECIO_ANUAL, R.ES_CANDIDATA
    FROM PRV_GET_CRIPTA_INI_MANT(:P_COD_PLANTILLA, :P_FECHA_INICIO, :V_COD_PARCELA, NULL) R
    INTO :COD_PARCELA, :COD_PROPUESTA, :CONTRATO, :COD_CLIENTE, :CLIENTE, :UBICACION,
         :FECHA_CONSTRUCCION, :PRECIO_ANUAL, :V_ES_CANDIDATA;

    IF (:V_ES_CANDIDATA = 1
        AND (:P_FECHA_CONS_DESDE IS NULL OR :FECHA_CONSTRUCCION >= :P_FECHA_CONS_DESDE)
        AND (:P_FECHA_CONS_HASTA IS NULL OR :FECHA_CONSTRUCCION <= :P_FECHA_CONS_HASTA)) THEN
    BEGIN
      IF (COALESCE(:P_INICIAR_ANIO_SIGUIENTE, 0) = 1) THEN
        PRIMER_CARGO = 0;
      ELSE
        /* Se multiplica antes de dividir: la division de un DECIMAL(18,3) trunca a 3 decimales
           y, hecha primero, arrastraria ese error al multiplicar por los meses. */
        PRIMER_CARGO = ROUND(:PRECIO_ANUAL * :V_MESES / 12, 2);

      MENSAJE_ERROR = '';
      SUSPEND;
    END
  END
END^

SET TERM ; ^
