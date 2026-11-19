-- Change: amo-informe-egresos-motivo | Task: 2.6 | Server: manual | Aplicado: 2026-10-20
/*
  Change: amo-informe-egresos-motivo | Task: 2.6
  Objeto NUEVO (no existe en la base, verificado 2026-10-20 con search_objects; no requiere rollback):
    PROC_LIST_TIPOS_COMP_EGRESOS (publico, expuesto por el webservice del mismo nombre - GRILLA_TIPOS_COMP)
  Requiere: script 01.
  Inverso (antes de borrar las tablas del script 01):
    DROP PROCEDURE PROC_LIST_TIPOS_COMP_EGRESOS;

  Archivo solo ASCII a proposito (base ISO8859_1): la categoria "Reversion de fondos" se excluye con
  STARTING WITH 'Reversi' (es la unica que empieza asi en Plenitud y en DESARROLLO).
*/

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_LIST_TIPOS_COMP_EGRESOS (
    P_COD_GRILLA_SELECCION INTEGER
)
RETURNS (
    COD_TIPO_COMPROBANTE INTEGER,
    DESCRIPCION VARCHAR(50),
    CATEGORIA VARCHAR(25),
    EMPRESA VARCHAR(50),
    SELECCIONADO SMALLINT
)
AS
BEGIN
  /*
    Nombre: PROC_LIST_TIPOS_COMP_EGRESOS
    Descripcion: Tipos de comprobante con al menos un movimiento de fondos, de todas las empresas y sin la
      categoria "Reversion de fondos", para elegir cuales son egreso en abm/informe_egresos_motivo.
      SELECCIONADO = 1 si el tipo esta en DET_GRILLA_SELECCIONES de P_COD_GRILLA_SELECCION (con NULL, todos
      en 0). Ordenados por categoria y descripcion.
    Ultima modificacion: 2026-10-20 - informe_egresos_motivo, tarea #D-6381 (ticket #74814)
  */

  FOR
    SELECT TC.COD_TIPO_COMPROBANTE, TC.DESCRIPCION, TC.TIPO_COMPROBANTE, E.RAZON_SOCIAL,
      IIF(EXISTS (
        SELECT 1
        FROM DET_GRILLA_SELECCIONES D
        WHERE D.COD_GRILLA_SELECCION = :P_COD_GRILLA_SELECCION
          AND D.VALOR = TC.COD_TIPO_COMPROBANTE), 1, 0)
    FROM TIPOS_COMPROBANTES TC
    LEFT JOIN EMPRESAS E ON E.COD_EMPRESA = TC.COD_EMPRESA
    WHERE COALESCE(TC.TIPO_COMPROBANTE, '') NOT STARTING WITH 'Reversi'
      AND EXISTS (
        SELECT 1
        FROM MOVIMIENTOS_FONDOS MF
        WHERE MF.COD_TIPO_COMPROBANTE = TC.COD_TIPO_COMPROBANTE)
    ORDER BY TC.TIPO_COMPROBANTE, TC.DESCRIPCION
    INTO :COD_TIPO_COMPROBANTE, :DESCRIPCION, :CATEGORIA, :EMPRESA, :SELECCIONADO
  DO
    SUSPEND;
END^

SET TERM ; ^
