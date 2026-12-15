-- Change: amo-combo-campo-referencia-cartola | Task: 1.1 | Base: desarrollo | Modo: manual | Aplicado: 2026-11-04
-- Change: amo-combo-campo-referencia-cartola | Tarea #D-6617
-- Objeto nuevo (no existe en DESARROLLO). Inverso: DROP PROCEDURE PROC_LIST_CAMPOS_REF_CARTOLA;
-- Lista de nombres de campo válidos para DET_FORMATOS_CARTOLAS_BANCOS.CAMPO_REFERENCIA: los mismos
-- literales, en el mismo orden, que compara PROC_IMPORT_CARTOLA (bloque IF(:CAMPO_REFERENCIA = '...')).
-- Lo usa el DATASET de la columna CAMPO_REFERENCIA de GRILLA_DETALLE (abm/formatos_cartolas_bancos).

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_CAMPOS_REF_CARTOLA
RETURNS (
  CAMPO_REFERENCIA VARCHAR(30))
AS
/*
  Nombre: PROC_LIST_CAMPOS_REF_CARTOLA
  Descripción: Nombres de campo que admite CAMPO_REFERENCIA en los formatos de cartolas bancarias
    (DET_FORMATOS_CARTOLAS_BANCOS). Si se agrega un campo a PROC_IMPORT_CARTOLA, agregarlo también acá.
  Última modificación: 2026-11-04 AMO - Tarea #D-6617: creación.
*/
BEGIN
  CAMPO_REFERENCIA = 'COD_CARTOLA_BANCO';         SUSPEND;
  CAMPO_REFERENCIA = 'COD_CARTOLA_IMPORTADA';     SUSPEND;
  CAMPO_REFERENCIA = 'COD_CONCILIACION_BANCARIA'; SUSPEND;
  CAMPO_REFERENCIA = 'FECHA';                     SUSPEND;
  CAMPO_REFERENCIA = 'DEBE';                      SUSPEND;
  CAMPO_REFERENCIA = 'HABER';                     SUSPEND;
  CAMPO_REFERENCIA = 'CONCEPTO';                  SUSPEND;
  CAMPO_REFERENCIA = 'NRO_COMPROBANTE';           SUSPEND;
  CAMPO_REFERENCIA = 'NRO_CHEQUE';                SUSPEND;
  CAMPO_REFERENCIA = 'NRO_CUPON';                 SUSPEND;
  CAMPO_REFERENCIA = 'COD_INTERNO';               SUSPEND;
  CAMPO_REFERENCIA = 'ESTADO';                    SUSPEND;
  CAMPO_REFERENCIA = 'COD_USUARIO';               SUSPEND;
  CAMPO_REFERENCIA = 'FECHA_CREACION';            SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_BANCO';              SUSPEND;
  CAMPO_REFERENCIA = 'CUENTA_CORRIENTE';          SUSPEND;
  CAMPO_REFERENCIA = 'FOLIO_CARTOLA';             SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_OFICINA';            SUSPEND;
  CAMPO_REFERENCIA = 'FILLER';                    SUSPEND;
  CAMPO_REFERENCIA = 'TIPO_MOVIMIENTO';           SUSPEND;
  CAMPO_REFERENCIA = 'VALOR_DEBE';                SUSPEND;
  CAMPO_REFERENCIA = 'VALOR_HABER';               SUSPEND;
  CAMPO_REFERENCIA = 'SERIAL';                    SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_SUCURSAL';           SUSPEND;
  CAMPO_REFERENCIA = 'NUMERO_FOLIO';              SUSPEND;
  CAMPO_REFERENCIA = 'GLOSA';                     SUSPEND;
  CAMPO_REFERENCIA = 'MARCA_DOCUMENTO';           SUSPEND;
  CAMPO_REFERENCIA = 'NUMERO_DOCUMENTO';          SUSPEND;
  CAMPO_REFERENCIA = 'NOMBRE_SUCURSAL';           SUSPEND;
  CAMPO_REFERENCIA = 'CODIGO_GLOSA';              SUSPEND;
  CAMPO_REFERENCIA = 'COD_MOVIMIENTO_BANCO';      SUSPEND;
  CAMPO_REFERENCIA = 'SALDO_INICIAL';             SUSPEND;
  CAMPO_REFERENCIA = 'NRO_CARTOLA';               SUSPEND;
  CAMPO_REFERENCIA = 'CIUDAD';                    SUSPEND;
  CAMPO_REFERENCIA = 'SALDO';                     SUSPEND;
END^

SET TERM ; ^
