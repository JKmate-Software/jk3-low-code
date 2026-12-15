-- Change: amo-ticket-69365-precio-categoria-y-nichos-mant-criptas | Task: 5.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-12-02
/* ==========================================================================
   Change OpenSpec: amo-ticket-69365-precio-categoria-y-nichos-mant-criptas (tarea JKmate 6970,
                    TK 69365)
   Formulario:      abm/mantenimiento_criptas (111741704)
   Version 5.       Unico cambio respecto de la v4 (design.md, Decision 5): se ignoran
                    P_FECHA_CONS_DESDE y P_FECHA_CONS_HASTA. El formulario ya no los manda y el
                    servidor de webservices les asigna una fecha en vez de NULL, con lo que la
                    busqueda por la pantalla no devolvia ninguna candidata. Firma y salidas
                    iguales, el webservice no se toca.
   Rollback:        rollback/PROC_LIST_CRIPTAS_INI_MANT-v5-rollback.sql (la v4).
   Webservice:      PROC_LIST_CRIPTAS_INI_MANT (ya creado).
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
       PRIMER_CARGO = ROUND(PRECIO_ANUAL / 12 * (13 - mes de la fecha de inicio), 0)
     o 0 con P_INICIAR_ANIO_SIGUIENTE = 1 (design.md, Decision 9).
     Filtros opcionales (NULL = sin filtro), combinables:
       - P_COD_MANZANA sobre PARCELA.COD_MANZANA;
       - ubicacion desde/hasta sobre PARCELA.UBICACION_LETRA + UBICACION_NUMERO. El numero se
         compara como numero (no numerico o vacio = 0). Con letras, se compara primero la letra y
         despues el numero (una letra sin numero toma el rango completo de esa letra) y se
         excluyen las parcelas sin letra. Con numeros y sin letras, se filtra solo el rango
         numerico;
       - P_FECHA_CONS_DESDE/HASTA se ignoran desde la v5 (ver Ultima modificacion).
     Si falta la plantilla o la fecha de inicio, o la plantilla no pasa la validacion del privado
     (inexistente, sin categoria, no anual o con la lista de precios no vigente), devuelve una
     sola fila con RESULTADO = 0 y el motivo en MENSAJE_ERROR. Sin candidatas, no devuelve filas.
     Devuelve ademas MANZANA (MANZANA.NOMBRE de la parcela) y PARCELA (PARCELA.LEGAJO), que la
     grilla muestra al lado de la ubicacion.
   Ultima modificacion: 2026-12-01 -- change amo-ticket-69365-precio-categoria-y-nichos-mant-criptas:
     v5, se ignoran P_FECHA_CONS_DESDE/HASTA (el servidor de webservices los completa con una fecha
     cuando el formulario no los manda). Anteriores: 2026-10-13, v4, primer cargo sugerido
     redondeado a entero; 2026-10-01, v3, filtro de numeros de ubicacion numerico y aplicable sin letras; 2026-10-01, v2,
     salidas MANZANA y PARCELA; 2026-09-30, alta.
     Los parametros P_FECHA_CONS_DESDE/HASTA se conservan por compatibilidad con el webservice, pero
     no filtran. */

  DECLARE VARIABLE V_PLANTILLA_VALIDA SMALLINT;
  DECLARE VARIABLE V_ES_CANDIDATA     SMALLINT;
  DECLARE VARIABLE V_MOTIVO           VARCHAR(200);
  DECLARE VARIABLE V_MESES            INTEGER;
  DECLARE VARIABLE V_COD_PARCELA      INTEGER;
  DECLARE VARIABLE V_FILTRO_UBIC      SMALLINT;
  DECLARE VARIABLE V_FILTRO_NRO       SMALLINT;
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
  V_FILTRO_NRO = IIF(:P_UBIC_NRO_DESDE IS NOT NULL OR :P_UBIC_NRO_HASTA IS NOT NULL, 1, 0);

  /* ------------------------------------------------------------------ */
  /* Candidatas                                                          */
  /* ------------------------------------------------------------------ */

  RESULTADO = 1;

  /* El numero de ubicacion se compara siempre como numero: PARCELA.UBICACION_NUMERO se convierte
     a entero, y si no es numerico (o es NULL) cuenta como 0 (pedido del desarrollador,
     2026-10-01). La conversion pasa por VARCHAR, asi funciona igual si la columna es numerica o
     alfanumerica en la instancia. Hasta 9 digitos, para no desbordar el INTEGER. */
  FOR
    SELECT X.COD_PARCELA, X.MANZANA, X.LEGAJO
    FROM (
      SELECT DISTINCT CP.COD_PARCELA, MZ.NOMBRE AS MANZANA, PA.LEGAJO, PA.COD_MANZANA,
             UPPER(NULLIF(TRIM(PA.UBICACION_LETRA), '')) AS LETRA,
             IIF(TRIM(CAST(PA.UBICACION_NUMERO AS VARCHAR(20))) SIMILAR TO '[0-9]{1,9}',
                 CAST(TRIM(CAST(PA.UBICACION_NUMERO AS VARCHAR(20))) AS INTEGER), 0) AS NUMERO
      FROM COSTOS_PARCELAS CP
      INNER JOIN PARCELA PA ON PA.COD_PARCELA = CP.COD_PARCELA
      LEFT JOIN MANZANA MZ ON MZ.COD_MANZANA = PA.COD_MANZANA
      WHERE CP.OBRA_FINALIZADA = 1
    ) X
    WHERE (:P_COD_MANZANA IS NULL OR X.COD_MANZANA = :P_COD_MANZANA)
      /* Solo numeros (sin letras): rango numerico directo. */
      AND (:V_FILTRO_NRO = 0 OR :V_FILTRO_UBIC = 1
           OR X.NUMERO BETWEEN :V_NRO_DESDE AND :V_NRO_HASTA)
      /* Con letras: primero la letra y despues el numero. */
      AND (:V_FILTRO_UBIC = 0 OR
           (X.LETRA IS NOT NULL
            AND (:V_LETRA_DESDE IS NULL
                 OR X.LETRA > :V_LETRA_DESDE
                 OR (X.LETRA = :V_LETRA_DESDE AND X.NUMERO >= :V_NRO_DESDE))
            AND (:V_LETRA_HASTA IS NULL
                 OR X.LETRA < :V_LETRA_HASTA
                 OR (X.LETRA = :V_LETRA_HASTA AND X.NUMERO <= :V_NRO_HASTA))))
    INTO :V_COD_PARCELA, :MANZANA, :PARCELA
  DO
  BEGIN
    SELECT R.COD_PARCELA, R.COD_PROPUESTA, R.CONTRATO, R.COD_CLIENTE, R.CLIENTE, R.UBICACION,
           R.FECHA_CONSTRUCCION, R.PRECIO_ANUAL, R.ES_CANDIDATA
    FROM PRV_GET_CRIPTA_INI_MANT(:P_COD_PLANTILLA, :P_FECHA_INICIO, :V_COD_PARCELA, NULL) R
    INTO :COD_PARCELA, :COD_PROPUESTA, :CONTRATO, :COD_CLIENTE, :CLIENTE, :UBICACION,
         :FECHA_CONSTRUCCION, :PRECIO_ANUAL, :V_ES_CANDIDATA;

    /* P_FECHA_CONS_DESDE/HASTA se ignoran (v5): el formulario no los manda y el servidor de
       webservices les asigna una fecha en vez de NULL. */
    IF (:V_ES_CANDIDATA = 1) THEN
    BEGIN
      IF (COALESCE(:P_INICIAR_ANIO_SIGUIENTE, 0) = 1) THEN
        PRIMER_CARGO = 0;
      ELSE
        /* Se multiplica antes de dividir: la division de un DECIMAL(18,3) trunca a 3 decimales
           y, hecha primero, arrastraria ese error al multiplicar por los meses. */
        PRIMER_CARGO = ROUND(:PRECIO_ANUAL * :V_MESES / 12, 0);

      MENSAJE_ERROR = '';
      SUSPEND;
    END
  END
END^

SET TERM ; ^
