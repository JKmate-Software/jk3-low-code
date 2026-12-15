/* ============================================================================
   PENDIENTE DE CONFIRMACIÓN — no ejecutar sin validación explícita del
   desarrollador.
   ============================================================================

   Change OpenSpec : ap-librobanco-filtrar-cuentas-banco
   Formulario      : abm/LibroBanco (1008010179)
   Objeto          : PROC_GET_CUENTA_FONDO_X_COD_EMP  (CREATE OR ALTER)
   Fecha           : 2026-09-21

   MOTIVO
   ------
   El combo `ddlcodcuentabanco` ("Cuentas de Bancos", control 10080812) se
   puebla con `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`.
   Hoy ese procedure filtra solo por COD_EMPRESA, así que el combo lista las
   1181 cuentas de fondo de la empresa 5 (Bancos 30, Cajas 56, Otras 1090,
   Tarjetas 2, Valores 3) y encontrar la cuenta bancaria buscada es
   impracticable. El cliente de Honduras pidió (2026-09-21) que el combo
   ofrezca únicamente cuentas de tipo 'Bancos'.

   ALCANCE — SOLO BAJO EL PRECOMPILADOR `PRJ_HONDURAS`
   ---------------------------------------------------
   El recorte se activa únicamente si existe la fila `PRJ_HONDURAS` en
   `TABLA_PRECOMPILADORES`. Sin ese precompilador el procedure devuelve
   exactamente lo mismo que devuelve hoy (todas las cuentas de fondo de la
   empresa, cualquiera sea su tipo). Es un objeto compartido entre clientes:
   la variación va condicionada, no aplicada de plano.

   La firma NO cambia: entrada COD_EMPRESA INTEGER; salida COD_CUENTA INTEGER
   y CODIGO_DESCRIPCION VARCHAR(65).

   ROLLBACK — FUENTE ORIGINAL COMPLETO (previo a este script)
   ----------------------------------------------------------
   Para revertir, ejecutar tal cual:

       CREATE OR ALTER PROCEDURE PROC_GET_CUENTA_FONDO_X_COD_EMP (
           COD_EMPRESA INTEGER)
       RETURNS (
           COD_CUENTA INTEGER,
           CODIGO_DESCRIPCION VARCHAR(65))
       AS
       BEGIN
         FOR
           SELECT C.CODIGO_DESCRIPCION, C.COD_CUENTA
           FROM CUENTAS_FONDOS C
           WHERE C.COD_EMPRESA = :COD_EMPRESA
           INTO :CODIGO_DESCRIPCION, :COD_CUENTA
         DO
         BEGIN
           SUSPEND;
         END
       END

   No hay migración de datos ni estado a deshacer: el rollback es inmediato
   y total.

   VERIFICACIÓN ESPERADA DESPUÉS DE APLICAR (instancia HONDURAS, con
   PRJ_HONDURAS presente)
   -----------------------------------------------------------------
     SELECT COUNT(*) FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(5);  -- 30 (era 1181)
   ============================================================================ */

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_CUENTA_FONDO_X_COD_EMP (
    COD_EMPRESA INTEGER)
RETURNS (
    COD_CUENTA INTEGER,
    CODIGO_DESCRIPCION VARCHAR(65))
AS
DECLARE VARIABLE SOLO_BANCOS SMALLINT;
BEGIN
  /* Condición de instalación, no de fila: se resuelve una sola vez al entrar. */
  SOLO_BANCOS = IIF(EXISTS(
      SELECT 1 FROM TABLA_PRECOMPILADORES T
      WHERE T.PRECOMPILADOR = 'PRJ_HONDURAS'), 1, 0);

  FOR
    SELECT C.CODIGO_DESCRIPCION, C.COD_CUENTA
    FROM CUENTAS_FONDOS C
    WHERE C.COD_EMPRESA = :COD_EMPRESA
      AND (:SOLO_BANCOS = 0 OR C.TIPO_CUENTA = 'Bancos')
    INTO :CODIGO_DESCRIPCION, :COD_CUENTA
  DO
  BEGIN
    SUSPEND;
  END
END^

SET TERM ; ^
