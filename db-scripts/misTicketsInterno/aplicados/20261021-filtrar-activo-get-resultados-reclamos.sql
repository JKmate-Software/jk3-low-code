-- Change: flc-reordenar-estados-acciones-tickets | Task: 5.1 | Server: manual | Aplicado: 2026-10-21
-- PROC_GET_RESULTADOS_RECLAMOS (webservice ya linkeado, categoría JKMTWEB3) devolvía todas las
-- filas de RESULTADOS_RECLAMOS sin filtrar — candidato a ser el selector de "próxima acción" del
-- operador (shape exacto: COD_RESULTADO_RECLAMO/COD_ESTADO_RECLAMO/COD_SECTOR_DERIVADO/DESCRIPCION).
-- No se pudo confirmar qué formulario lo consume (detalleTicketInterno no está tomado en este
-- checkout) — decisión del desarrollador: agregar el filtro igual, cambio backend de bajo riesgo.
-- Rollback: rollback/20261021-filtrar-activo-get-resultados-reclamos-rollback.sql
-- Verificado contra la base: coincide byte a byte.

CREATE OR ALTER PROCEDURE PROC_GET_RESULTADOS_RECLAMOS
RETURNS (
    COD_RESULTADO_RECLAMO INTEGER,
    COD_ESTADO_RECLAMO INTEGER,
    COD_SECTOR_DERIVADO INTEGER,
    DESCRIPCION VARCHAR(100)
)
AS
BEGIN
  FOR SELECT COD_RESULTADO_RECLAMO,
             COD_ESTADO_RECLAMO,
             COD_SECTOR_DERIVADO,
             DESCRIPCION
      FROM RESULTADOS_RECLAMOS
      WHERE ACTIVO = 1
      INTO :COD_RESULTADO_RECLAMO,
           :COD_ESTADO_RECLAMO,
           :COD_SECTOR_DERIVADO,
           :DESCRIPCION
  DO
      BEGIN
        SUSPEND;
      END
END
