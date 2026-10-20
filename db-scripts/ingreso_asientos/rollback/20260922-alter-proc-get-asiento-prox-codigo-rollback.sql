/* ============================================================================
   Nombre:              proc-get-asiento-prox-codigo-rollback.sql
   Descripcion:         ROLLBACK de PROC_GET_ASIENTO_PROX_CODIGO. Restaura el
                        cuerpo previo al change
                        ap-ingreso-asientos-proximo-codigo-por-ejercicio, es
                        decir MAX(CODIGO) sobre ASIENTOS_MODELOS y SIN
                        parametros de entrada.
   Ultima modificacion: 2026-09-22
   Origen:              extraido byte-exacto de HON64.FDB con
                        isql -ch ISO8859_1 -x (seccion ALTER PROCEDURE).
   Encoding:            la base HONDURAS es ISO8859_1. El cuerpo original NO
                        contiene literales acentuados, asi que este archivo es
                        ASCII puro y no hay riesgo de transliteracion; aun asi,
                        ejecutarlo con isql -ch ISO8859_1.

   ADVERTENCIA: este script revierte tambien la FIRMA del procedure. Despues de
   correrlo hay que revertir a mano, en el mismo orden:
     1. Los parametros P_COD_DATO_EJERCICIO y P_COD_EMPRESA del webservice
        getProximoCodigoAsiento (COD_METODO_WEBSERVICE 1008452), con
        eliminar_parametro_webservice.
     2. El SSQL de ese webservice, de vuelta a
        SELECT * FROM PROC_GET_ASIENTO_PROX_CODIGO
     3. La llamada en generarProxCodigo() de
        eventos/1002011628-FORM_SCRIPTS.js, de vuelta al objeto de parametros
        vacio {}.
   ============================================================================ */

SET TERM ^ ;

ALTER PROCEDURE PROC_GET_ASIENTO_PROX_CODIGO RETURNS (PROXIMO INTEGER,
ULTIMO INTEGER)
AS 
BEGIN
  SELECT MAX(CODIGO) FROM ASIENTOS_MODELOS
  INTO :ULTIMO;

  ULTIMO=COALESCE(:ULTIMO, 0);
  PROXIMO=:ULTIMO+1;
  SUSPEND;
END ^

SET TERM ; ^
