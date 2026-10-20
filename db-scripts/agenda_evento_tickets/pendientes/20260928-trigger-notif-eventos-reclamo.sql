-- Trigger en EVENTOS: dispara PROC_CREAR_NOTIF_EVENTOS cuando el evento tiene COD_RECLAMO
-- asociado e INTERNO = 0 (evento visible para el cliente, no interno).
-- AFTER INSERT OR UPDATE, pero solo en la transicion hacia la condicion cumplida (evita
-- generar notificaciones duplicadas en updates posteriores que no cambian ese estado).

CREATE OR ALTER TRIGGER TR_EVENTOS_NOTIF_RECLAMO_AIU FOR EVENTOS
ACTIVE AFTER INSERT OR UPDATE POSITION 0
AS
DECLARE VARIABLE V_RESULTADO INTEGER;
BEGIN
  IF (NEW.COD_RECLAMO IS NOT NULL AND NEW.INTERNO = 0) THEN
  BEGIN
    IF (INSERTING OR NOT (OLD.COD_RECLAMO IS NOT NULL AND COALESCE(OLD.INTERNO, -1) = 0)) THEN
    BEGIN
      SELECT RESULTADO FROM PROC_CREAR_NOTIF_EVENTOS(NEW.COD_EVENTO) INTO :V_RESULTADO;
    END
  END
END
