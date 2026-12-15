-- Change: openspec/changes/rg-imputyfacturacion-observacion-comprobante (tarea JKmate #6026)
-- SP nuevo: actualiza COMPROBANTES.OBSERVACIONES con el texto libre cargado desde el panel
-- Observaciones del formulario abm/imputyfacturacion (codProceso 1111111704), despues de que
-- setProcesarPagosYF genera la factura (FC). No modifica PROC_PROCESAR_PAGOS_YF ni ningun otro
-- procedure existente.
--
-- PENDIENTE DE CONFIRMACION -- no ejecutar sin validacion explicita del desarrollador.

CREATE OR ALTER PROCEDURE PROC_UPD_OBSERVACIONES_COMPROB (
    IN_COD_TALONARIO INTEGER,
    IN_NRO_COMPROBANTE INTEGER,
    IN_OBSERVACIONES BLOB SUB_TYPE 1
)
RETURNS (
    RESULTADO SMALLINT,
    MENSAJE_ERROR VARCHAR(500)
)
AS
BEGIN
  RESULTADO = 0;
  MENSAJE_ERROR = '';

  IF (:IN_COD_TALONARIO IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe ingresar el codigo de talonario';
    SUSPEND; EXIT;
  END

  IF (:IN_NRO_COMPROBANTE IS NULL) THEN
  BEGIN
    MENSAJE_ERROR = 'Debe ingresar el numero de comprobante';
    SUSPEND; EXIT;
  END

  UPDATE COMPROBANTES C
  SET C.OBSERVACIONES = :IN_OBSERVACIONES
  WHERE C.COD_TALONARIO = :IN_COD_TALONARIO
  AND C.NRO_COMPROBANTE = :IN_NRO_COMPROBANTE;

  IF (ROW_COUNT = 0) THEN
  BEGIN
    MENSAJE_ERROR = 'No se encontro el comprobante indicado';
    SUSPEND; EXIT;
  END

  RESULTADO = 1;

  SUSPEND;
END
