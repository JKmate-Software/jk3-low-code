-- Rollback de plantilla-notif-cierre-adjunto-sac.sql (change dm-ticket-75773-sac-adjuntos-email-cierre, task 2.3)
-- Estado previo en DESARROLLO (2026-12-17): CIERREGESTIONSAC (COD 25) con CAMPO_ADJUNTO NULL y sin
-- parametro ORDEN = 2. En otra base, revisar antes su CAMPO_ADJUNTO (en Campos de Paz tambien es NULL).

UPDATE PLANTILLAS_NOTIFICACIONES P
SET P.CAMPO_ADJUNTO = NULL
WHERE P.EVENTO = 'CIERREGESTIONSAC';

DELETE FROM PARAMS_PLANTILLAS_NOTIF X
WHERE X.ORDEN = 2
  AND X.COD_PLANTILLA_NOTIFICACION = (SELECT P.COD_PLANTILLA_NOTIFICACION FROM PLANTILLAS_NOTIFICACIONES P
                                      WHERE P.EVENTO = 'CIERREGESTIONSAC');
