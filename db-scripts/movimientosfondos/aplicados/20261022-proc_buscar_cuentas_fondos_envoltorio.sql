-- Change: rg-ticket-74937-buscar-cuentas-fondos-jk3 | Task: 2.2 | Base: desarrollo | Modo: manual | Aplicado: 2026-10-22
-- Ticket JKmate #74937
-- Objeto EXISTENTE (destructivo): reemplaza el cuerpo de PROC_BUSCAR_CUENTAS_FONDOS por un envoltorio
--   de PROC_BUSCAR_CUENTAS_FONDOS_JK3. Firma y campos de salida SIN cambios.
-- Respaldo: rollback/20261022-proc_buscar_cuentas_fondos-rollback.sql (task 1.3)
-- Orden: aplicar DESPUES de 20261022-proc_buscar_cuentas_fondos_jk3.sql
-- Base ISO8859_1: este script no tiene literales acentuados.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_BUSCAR_CUENTAS_FONDOS (
    EXIGE_CUENTA_CAJA INTEGER,
    FILTRO_EMPRESA INTEGER,
    FILTRO_USUARIO1 INTEGER,
    FILTRO_USUARIO2 INTEGER,
    FILTRO_USUARIO_CAJA INTEGER,
    FILTRO_IMPUTABLE INTEGER,
    FILTRO_TRANSFERIBLE INTEGER,
    FILTRO_TIPO_COMPROBANTE INTEGER,
    FILTRO_TIPO_CUENTA VARCHAR(10),
    ES_CUENTA_DEBE INTEGER
)
RETURNS (
    COD_EMPRESA INTEGER,
    COD_CUENTA INTEGER,
    CODIGO VARCHAR(15),
    DESCRIPCION VARCHAR(50),
    TIPO_CUENTA VARCHAR(10),
    ES_FONDOS INTEGER,
    IMPUTACION_DEBE INTEGER,
    IMPUTACION_HABER INTEGER
)
AS
/*
  Nombre: PROC_BUSCAR_CUENTAS_FONDOS
  Descripcion: Busqueda de cuentas de fondos. Desde el ticket #74937 la logica vive en
    PROC_BUSCAR_CUENTAS_FONDOS_JK3; este SP lo llama internamente con CRITERIO_BUSQUEDA = NULL
    y conserva su firma para los consumidores existentes.
  Ultima modificacion: 2026-10-21 - change rg-ticket-74937-buscar-cuentas-fondos-jk3
*/
BEGIN
  FOR
    SELECT P.COD_EMPRESA, P.COD_CUENTA, P.CODIGO, P.DESCRIPCION, P.TIPO_CUENTA,
           P.ES_FONDOS, P.IMPUTACION_DEBE, P.IMPUTACION_HABER
    FROM PROC_BUSCAR_CUENTAS_FONDOS_JK3(
      :EXIGE_CUENTA_CAJA,
      :FILTRO_EMPRESA,
      :FILTRO_USUARIO1,
      :FILTRO_USUARIO2,
      :FILTRO_USUARIO_CAJA,
      :FILTRO_IMPUTABLE,
      :FILTRO_TRANSFERIBLE,
      :FILTRO_TIPO_COMPROBANTE,
      :FILTRO_TIPO_CUENTA,
      :ES_CUENTA_DEBE,
      NULL) P
    INTO :COD_EMPRESA, :COD_CUENTA, :CODIGO, :DESCRIPCION, :TIPO_CUENTA,
         :ES_FONDOS, :IMPUTACION_DEBE, :IMPUTACION_HABER
  DO
    SUSPEND;
END^

SET TERM ; ^
