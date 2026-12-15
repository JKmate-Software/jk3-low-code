-- Change: gr-ordenmedica-innovamed-practica | Task: 2.2 | Server: firebird-escritura | Aplicado: 2026-10-26
-- Change: gr-ordenmedica-innovamed-practica | Tarea JKmate #6466
-- Reemplaza el ejemplo fijo de PROC_GET_DET_PRACTICA_INNOVAMED por la lectura real de DET_ORDENES_MEDICAS.
-- Destructivo sobre un objeto existente (CREATE OR ALTER): rollback en
--   db-scripts/ordenmedica/rollback/proc-get-det-practica-innovamed-rollback.sql
-- Idempotente. Misma firma: 1 entrada, 8 salidas.

SET TERM ^ ;

CREATE OR ALTER PROCEDURE PROC_GET_DET_PRACTICA_INNOVAMED (
    P_COD_PRACTICA_MEDICA INTEGER)
RETURNS (
    ID_PRACTICA INTEGER,
    NOMBRE VARCHAR(200),
    CODIGO VARCHAR(200),
    CATEGORIA VARCHAR(200),
    CANTIDAD INTEGER,
    DIAGNOSTICO VARCHAR(500),
    CODIGO_DIAGNOSTICO VARCHAR(10),
    OBSERVACIONES VARCHAR(200))
AS
BEGIN
  /*
    Nombre: PROC_GET_DET_PRACTICA_INNOVAMED
    Descripción: Renglones de una orden médica (DET_ORDENES_MEDICAS) en el formato que espera la
      integración con Innovamed. P_COD_PRACTICA_MEDICA = COD_ORDEN_MEDICA. Solo devuelve renglones
      con COD_PRACTICA (id de práctica de Innovamed), ordenados por ORDEN.
    Última modificación: 2026-10-26 - Tarea #6466: lee la orden real (antes, ejemplo fijo).
  */
  FOR SELECT
      DET.COD_PRACTICA,
      DET.PRACTICA,
      NULL,
      NULL,
      DET.CANTIDAD,
      DET.DIAGNOSTICO,
      LEFT(CIE.CODIGO, 10),
      CAST(SUBSTRING(DET.OBSERVACIONES FROM 1 FOR 200) AS VARCHAR(200))
    FROM DET_ORDENES_MEDICAS DET
      LEFT JOIN CODIGOS_CIES_10 CIE ON CIE.COD_CODIGO_CIE = DET.COD_DIAGNOSTICO
    WHERE DET.COD_ORDEN_MEDICA = :P_COD_PRACTICA_MEDICA
      AND DET.COD_PRACTICA IS NOT NULL
    ORDER BY DET.ORDEN
    INTO
      :ID_PRACTICA,
      :NOMBRE,
      :CODIGO,
      :CATEGORIA,
      :CANTIDAD,
      :DIAGNOSTICO,
      :CODIGO_DIAGNOSTICO,
      :OBSERVACIONES
  DO
    SUSPEND;
END^

SET TERM ; ^
