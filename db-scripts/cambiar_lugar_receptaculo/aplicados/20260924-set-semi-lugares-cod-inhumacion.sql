-- Change OpenSpec: rg-cambiar-lugar-receptaculo-selector-inhumado (Tarea JKmate #6146)
-- Script unico y vigente (unifica los antiguos 001-prv y 002-proc). Aplicado en DESARROLLO
-- (FUTURO64NUEVO.FDB) el 2026-09-24.
--
-- Agrega el parametro P_COD_INHUMACION (al final, DEFAULT NULL) a:
--   1. PRV_SET_SEMI_LUGARES: un lugar cuenta como libre si su estado tiene DISPONIBLE_INHUMAR = 1
--      o si ya lo ocupa esa misma inhumacion (fila en LUGAR_INHUMACION). Con parametro nulo el
--      comportamiento es el anterior.
--   2. PROC_SET_SEMI_LUGARES: recibe P_COD_INHUMACION y lo pasa en sus dos llamadas al privado.
--      Salida sin cambios.
-- Orden obligatorio: el privado primero (el DEFAULT deja valida la llamada de 5 argumentos del
-- publico mientras tanto). Unico consumidor: webservice PROC_SET_SEMI_LUGARES
-- (abm/cambiar_lugar_receptaculo, BTNFIJAR_CLICK), que tambien envia @P_COD_INHUMACION.

/* ===================== 1. PRV_SET_SEMI_LUGARES ===================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PRV_SET_SEMI_LUGARES (
    FILTRO INTEGER,
    P_COD_PARCELA INTEGER,
    P_COD_NIVEL INTEGER,
    P_COD_LUGAR INTEGER,
    P_CANT_LUGARES INTEGER,
    P_COD_INHUMACION INTEGER DEFAULT NULL
)
RETURNS (
    ENCONTRO SMALLINT
)
AS
DECLARE VARIABLE ORDEN INTEGER;
DECLARE VARIABLE LUGARES_LIBRES INTEGER;
BEGIN
  /*
    Nombre: PRV_SET_SEMI_LUGARES
    Descripcion: Valida que el tramo nivel/lugar de P_CANT_LUGARES lugares este libre y, si lo esta,
      lo deja cargado en SEMI_LUGARES para el FILTRO dado. Un lugar se considera libre si su estado
      permite inhumar o si ya lo ocupa P_COD_INHUMACION (cambio de receptaculo en el mismo lugar).
    Ultima modificacion: 2026-09-24 - Tarea #6146, parametro P_COD_INHUMACION.
    Precondiciones: invocado solo por PROC_SET_SEMI_LUGARES, que ya valido parcela y receptaculo
      y limpio SEMI_LUGARES para FILTRO.
    Postcondiciones: ENCONTRO = 1 y P_CANT_LUGARES filas en SEMI_LUGARES para FILTRO, o ENCONTRO = 0
      sin filas nuevas.
  */

  ENCONTRO = 0;

  SELECT COUNT(*)
  FROM LUGAR L
  LEFT JOIN ESTADOS_LUGARES E ON E.COD_ESTADO_LUGAR = L.COD_ESTADO_LUGAR
  WHERE L.COD_PARCELA = :P_COD_PARCELA
    AND L.COD_NIVEL = :P_COD_NIVEL
    AND L.COD_LUGAR BETWEEN :P_COD_LUGAR AND (:P_COD_LUGAR + :P_CANT_LUGARES - 1)
    AND (COALESCE(E.DISPONIBLE_INHUMAR, 0) = 1
         OR EXISTS (SELECT 1
                    FROM LUGAR_INHUMACION LI
                    WHERE LI.COD_INHUMACION = :P_COD_INHUMACION
                      AND LI.COD_PARCELA = L.COD_PARCELA
                      AND LI.COD_NIVEL = L.COD_NIVEL
                      AND LI.COD_LUGAR = L.COD_LUGAR))
  INTO :LUGARES_LIBRES;

  LUGARES_LIBRES = COALESCE(:LUGARES_LIBRES, 0);

  IF (:LUGARES_LIBRES = :P_CANT_LUGARES) THEN
  BEGIN
    ORDEN = 1;
    WHILE (:ORDEN <= :P_CANT_LUGARES) DO
    BEGIN
      INSERT INTO SEMI_LUGARES (
        FILTRO, COD_PARCELA, COD_NIVEL, COD_LUGAR
      ) VALUES (
        :FILTRO, :P_COD_PARCELA, :P_COD_NIVEL, :P_COD_LUGAR + (:ORDEN - 1)
      );
      ORDEN = :ORDEN + 1;
    END
    ENCONTRO = 1;
  END

  SUSPEND;
END^

SET TERM ; ^

/* ===================== 2. PROC_SET_SEMI_LUGARES ===================== */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_SET_SEMI_LUGARES (
    P_FILTRO INTEGER,
    P_COD_PARCELA INTEGER,
    P_COD_RECEPTACULO INTEGER,
    P_COD_NIVEL INTEGER,
    P_COD_LUGAR INTEGER,
    P_BUSCAR_LUGAR_DISPONIBLE SMALLINT,
    P_COD_INHUMACION INTEGER DEFAULT NULL
)
RETURNS (
    FILTRO INTEGER,
    CANT_LUGARES INTEGER,
    NIVEL_INICIO INTEGER,
    LUGAR_INICIO INTEGER,
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(400)
)
AS
DECLARE VARIABLE ENCONTRO SMALLINT;
DECLARE VARIABLE ORDEN INTEGER;
BEGIN
  /*
    Nombre: PROC_SET_SEMI_LUGARES
    Descripcion: Calcula y deja en SEMI_LUGARES la seleccion de lugares para el receptaculo elegido
      (nivel/lugar fijado por la UI o, opcionalmente, la primera posicion libre). Si se informa
      P_COD_INHUMACION, los lugares que ya ocupa esa inhumacion cuentan como libres.
    Ultima modificacion: 2026-09-24 - Tarea #6146, parametro P_COD_INHUMACION.

    TFormCambioLugarRecepInhumacion.DBCBReceptaculoCloseUp
    - El evento Delphi limpiaba la seleccion previa y recalculaba la posicion del receptaculo.
    - Este SP replica ese paso en base de datos y deja la seleccion lista en SEMI_LUGARES.
  */
  RESULTADO = 0;
  
  IF (:P_COD_PARCELA IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta ingresar la parcela';
    SUSPEND;
    EXIT;
  END
  IF (:P_COD_RECEPTACULO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Falta ingresar el nuevo receptáculo';
    SUSPEND;
    EXIT;
  END

  FILTRO = COALESCE(:P_FILTRO, GEN_ID(GEN_TABLA_FILTRO, 1));
  
  DELETE FROM SEMI_LUGARES
  WHERE FILTRO = :FILTRO;

  SELECT R.CANT_LUGARES_OCUPA
  FROM RECEPTACULO R
  WHERE R.COD_RECEPTACULO = :P_COD_RECEPTACULO
  INTO :CANT_LUGARES;

  IF (:CANT_LUGARES IS NULL OR :CANT_LUGARES <= 0) THEN
  BEGIN
    MENSAJE_ERROR = 'El receptáculo no tiene lugares disponibles.';
    SUSPEND;
    EXIT;
  END

  ENCONTRO = 0;

  /*
    Si la UI ya fijo un nivel/lugar, se valida ese tramo primero.
    Si no entra, se busca automaticamente una posicion valida.
  */
  IF (:P_COD_NIVEL IS NOT NULL AND :P_COD_LUGAR IS NOT NULL) THEN
  BEGIN
    SELECT P.ENCONTRO
    FROM PRV_SET_SEMI_LUGARES(:FILTRO, :P_COD_PARCELA, :P_COD_NIVEL, :P_COD_LUGAR, :CANT_LUGARES,
                              :P_COD_INHUMACION) P
    INTO :ENCONTRO;

    IF (:ENCONTRO = 1) THEN
    BEGIN
      NIVEL_INICIO = :P_COD_NIVEL;
      LUGAR_INICIO = :P_COD_LUGAR;
    END
  END

  IF (:ENCONTRO = 0 AND :P_BUSCAR_LUGAR_DISPONIBLE = 1) THEN
  BEGIN
    FOR
      SELECT N.COD_NIVEL
      FROM NIVEL N
      WHERE N.COD_PARCELA = :P_COD_PARCELA
      ORDER BY N.COD_NIVEL DESC
      INTO :P_COD_NIVEL
    DO
    BEGIN
      FOR
        SELECT L.COD_LUGAR
        FROM LUGAR L
        WHERE L.COD_PARCELA = :P_COD_PARCELA
          AND L.COD_NIVEL = :P_COD_NIVEL
        ORDER BY L.COD_LUGAR
        INTO :P_COD_LUGAR
      DO
      BEGIN
        SELECT P.ENCONTRO
        FROM PRV_SET_SEMI_LUGARES(:FILTRO, :P_COD_PARCELA, :P_COD_NIVEL, :P_COD_LUGAR, :CANT_LUGARES,
                                  :P_COD_INHUMACION) P
        INTO :ENCONTRO;

        IF (:ENCONTRO = 1) THEN
        BEGIN
          NIVEL_INICIO = :P_COD_NIVEL;
          LUGAR_INICIO = :P_COD_LUGAR;
          LEAVE;
        END
      END

      IF (:ENCONTRO = 1) THEN
        LEAVE;
    END
  END

  IF (:ENCONTRO = 0) THEN
    MENSAJE_ERROR = 'No se encontraron lugares disponibles para el receptáculo seleccionado.';
  ELSE
    RESULTADO = 1;

  SUSPEND;
END^

SET TERM ; ^

/* ===================== ROLLBACK =====================
   Revertir en orden inverso: primero PROC_SET_SEMI_LUGARES (volver a su cuerpo sin
   P_COD_INHUMACION y con las dos llamadas a PRV_SET_SEMI_LUGARES de 5 argumentos), luego
   PRV_SET_SEMI_LUGARES con la version anterior de abajo. Quitar tambien @P_COD_INHUMACION
   (y su parametro) del webservice PROC_SET_SEMI_LUGARES.

SET TERM ^ ;
CREATE OR ALTER PROCEDURE PRV_SET_SEMI_LUGARES (
    FILTRO INTEGER,
    P_COD_PARCELA INTEGER,
    P_COD_NIVEL INTEGER,
    P_COD_LUGAR INTEGER,
    P_CANT_LUGARES INTEGER
)
RETURNS (
    ENCONTRO SMALLINT
)
AS
DECLARE VARIABLE ORDEN INTEGER;
DECLARE VARIABLE LUGARES_LIBRES INTEGER;
BEGIN
  ENCONTRO = 0;
  SELECT COUNT(*)
  FROM LUGAR L
  LEFT JOIN ESTADOS_LUGARES E ON E.COD_ESTADO_LUGAR = L.COD_ESTADO_LUGAR
  WHERE L.COD_PARCELA = :P_COD_PARCELA
    AND L.COD_NIVEL = :P_COD_NIVEL
    AND L.COD_LUGAR BETWEEN :P_COD_LUGAR AND (:P_COD_LUGAR + :P_CANT_LUGARES - 1)
    AND COALESCE(E.DISPONIBLE_INHUMAR, 0) = 1
  INTO :LUGARES_LIBRES;
  LUGARES_LIBRES = COALESCE(:LUGARES_LIBRES, 0);
  IF (:LUGARES_LIBRES = :P_CANT_LUGARES) THEN
  BEGIN
    ORDEN = 1;
    WHILE (:ORDEN <= :P_CANT_LUGARES) DO
    BEGIN
      INSERT INTO SEMI_LUGARES (FILTRO, COD_PARCELA, COD_NIVEL, COD_LUGAR)
      VALUES (:FILTRO, :P_COD_PARCELA, :P_COD_NIVEL, :P_COD_LUGAR + (:ORDEN - 1));
      ORDEN = :ORDEN + 1;
    END
    ENCONTRO = 1;
  END
  SUSPEND;
END^
SET TERM ; ^
*/
