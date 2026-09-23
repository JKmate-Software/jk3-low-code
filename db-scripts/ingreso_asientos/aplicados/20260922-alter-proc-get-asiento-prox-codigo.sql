/* ============================================================================
   Nombre:              alter-proc-get-asiento-prox-codigo.sql
   Descripcion:         PROC_GET_ASIENTO_PROX_CODIGO pasa a calcular el proximo
                        codigo de asiento como MAX(CODIGO) + 1 sobre la tabla
                        ASIENTOS, acotado al par ejercicio/empresa recibido, en
                        lugar de consultar MAX(CODIGO) sobre ASIENTOS_MODELOS
                        (tabla equivocada: devolvia 13 en vez del correlativo
                        del ejercicio).
   Ultima modificacion: 2026-09-22
   Change OpenSpec:     ap-ingreso-asientos-proximo-codigo-por-ejercicio

   BREAKING: incorpora los parametros de entrada P_COD_DATO_EJERCICIO y
   P_COD_EMPRESA, que el procedure hoy no tiene. Los campos de salida (ULTIMO,
   PROXIMO) no cambian. Unico consumidor medido con JKMT_DONDE_SE_USA: el
   webservice getProximoCodigoAsiento (COD_METODO_WEBSERVICE 1008452), usado por
   abm/ingreso_asientos (FORM_SCRIPTS), que se actualiza en este mismo change.

   El caso "no hay ningun asiento para ese par" lo resuelve el COALESCE que el
   cuerpo ya tenia: MAX(CODIGO) sobre cero filas devuelve NULL, COALESCE lo
   vuelve 0 y PROXIMO queda en 1.

   ROLLBACK: db-scripts/ingreso_asientos/rollback/
             proc-get-asiento-prox-codigo-rollback.sql
             (cuerpo previo byte-exacto, extraido con isql -ch ISO8859_1 -x).

   Encoding:            la base HONDURAS es ISO8859_1. Este script es ASCII puro
                        (sin literales acentuados); ejecutarlo igual con
                        isql -ch ISO8859_1.
   ============================================================================ */

SET TERM ^ ;

ALTER PROCEDURE PROC_GET_ASIENTO_PROX_CODIGO (P_COD_DATO_EJERCICIO INTEGER,
P_COD_EMPRESA INTEGER)
RETURNS (PROXIMO INTEGER,
ULTIMO INTEGER)
AS
BEGIN
  SELECT MAX(CODIGO) FROM ASIENTOS
  WHERE COD_DATO_EJERCICIO = :P_COD_DATO_EJERCICIO
    AND COD_EMPRESA = :P_COD_EMPRESA
  INTO :ULTIMO;

  ULTIMO=COALESCE(:ULTIMO, 0);
  PROXIMO=:ULTIMO+1;
  SUSPEND;
END ^

SET TERM ; ^
