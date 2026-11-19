-- Change: dreg-formatos-cartola-abm-entendible | Task: 1.2 | Base: desarrollo | Modo: firebird-desarrollo | Aplicado: 2026-11-18
-- 01 - PROC_LIST_CAMPOS_REF_CARTOLA (modificacion)
-- Change: dreg-formatos-cartola-abm-entendible | Task: 1.2 | Base destino: DESARROLLO
-- Agrega DESCRIPCION y TIPO_DATO; deja de listar COD_CARTOLA_BANCO, COD_CARTOLA_IMPORTADA,
-- COD_CONCILIACION_BANCARIA, ESTADO, COD_USUARIO, FECHA_CREACION, VALOR_DEBE, VALOR_HABER y NRO_CARTOLA.
-- Respaldo previo: db-scripts/formatos_cartolas_bancos/rollback/01-PROC_LIST_CAMPOS_REF_CARTOLA-rollback.sql (task 1.1)

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_CAMPOS_REF_CARTOLA
RETURNS (
    CAMPO_REFERENCIA VARCHAR(30),
    DESCRIPCION VARCHAR(100),
    TIPO_DATO VARCHAR(8)
)
AS
/*
  Nombre: PROC_LIST_CAMPOS_REF_CARTOLA
  Descripción: Destinos que admite CAMPO_REFERENCIA en los formatos de cartolas bancarias
    (DET_FORMATOS_CARTOLAS_BANCOS), con una descripción en el idioma del banco (DEBE = débito,
    HABER = crédito) y el TIPO_DATO que corresponde a cada uno. Alimenta los combos
    CAMPO_REFERENCIA y CAMPO_REFERENCIA_NEGATIVO de abm/formatos_cartolas_bancos y la validación
    PROC_VAL_FORMATO_CARTOLA. Si se agrega un destino a PROC_IMPORT_CARTOLA, agregarlo también acá.
    "No llega a la conciliación" = PROC_IMPORT_CARTOLA lo guarda en SEMI_CARTOLAS_BANCOS pero no lo
    copia a CARTOLAS_BANCOS.
  Última modificación: 2026-11-18 dreg - change dreg-formatos-cartola-abm-entendible: agrega
    DESCRIPCION y TIPO_DATO, ordena por uso y deja de listar destinos que PROC_IMPORT_CARTOLA pisa o
    ignora. 2026-11-04 AMO - Tarea #D-6617: creación.
*/
BEGIN
  CAMPO_REFERENCIA = 'FECHA';                DESCRIPCION = 'Fecha del movimiento (obligatoria)';                                TIPO_DATO = 'Fecha';    SUSPEND;
  CAMPO_REFERENCIA = 'CONCEPTO';             DESCRIPCION = 'Descripción del movimiento';                                        TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'DEBE';                 DESCRIPCION = 'Débito / cargo del banco: sale dinero de la cuenta';                TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'HABER';                DESCRIPCION = 'Crédito / abono del banco: entra dinero a la cuenta';               TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'COD_MOVIMIENTO_BANCO'; DESCRIPCION = 'Nº de operación del banco (se usa para conciliar)';                 TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'TIPO_MOVIMIENTO';      DESCRIPCION = 'Indica con un código si el movimiento es débito o crédito';         TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'SERIAL';               DESCRIPCION = 'Nº de documento o cheque (se muestra en la conciliación)';         TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CUENTA_CORRIENTE';     DESCRIPCION = 'Nº de cuenta del banco';                                            TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_SUCURSAL';      DESCRIPCION = 'Código numérico de sucursal';                                       TIPO_DATO = 'Entero';   SUSPEND;
  CAMPO_REFERENCIA = 'NUMERO_FOLIO';         DESCRIPCION = 'Nº de folio de la cartola';                                         TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_BANCO';         DESCRIPCION = 'Código del banco';                                                  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'SALDO';                DESCRIPCION = 'Saldo después del movimiento (no llega a la conciliación)';        TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'SALDO_INICIAL';        DESCRIPCION = 'Saldo inicial (no llega a la conciliación)';                       TIPO_DATO = 'Numérico'; SUSPEND;
  CAMPO_REFERENCIA = 'NRO_COMPROBANTE';      DESCRIPCION = 'Nº de comprobante (no llega a la conciliación)';                   TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NRO_CHEQUE';           DESCRIPCION = 'Nº de cheque (no llega a la conciliación; usar Nº de operación)';  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NRO_CUPON';            DESCRIPCION = 'Nº de cupón (no llega a la conciliación)';                          TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NUMERO_DOCUMENTO';     DESCRIPCION = 'Nº de documento (no llega a la conciliación)';                     TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'MARCA_DOCUMENTO';      DESCRIPCION = 'Marca de documento (no llega a la conciliación)';                  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'COD_INTERNO';          DESCRIPCION = 'Código interno numérico (no llega a la conciliación)';             TIPO_DATO = 'Entero';   SUSPEND;
  CAMPO_REFERENCIA = 'GLOSA';                DESCRIPCION = 'Glosa (no llega a la conciliación; usar Descripción)';             TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_GLOSA';         DESCRIPCION = 'Código de glosa (no llega a la conciliación)';                     TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'NOMBRE_SUCURSAL';      DESCRIPCION = 'Nombre de sucursal (no llega a la conciliación)';                  TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_OFICINA';       DESCRIPCION = 'Código de oficina (no llega a la conciliación)';                   TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'FOLIO_CARTOLA';        DESCRIPCION = 'Folio de la cartola (no llega a la conciliación)';                 TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'CIUDAD';               DESCRIPCION = 'Ciudad (no llega a la conciliación)';                               TIPO_DATO = 'Caracter'; SUSPEND;
  CAMPO_REFERENCIA = 'FILLER';               DESCRIPCION = 'Relleno sin uso (no llega a la conciliación)';                     TIPO_DATO = 'Caracter'; SUSPEND;
END^

SET TERM ; ^
