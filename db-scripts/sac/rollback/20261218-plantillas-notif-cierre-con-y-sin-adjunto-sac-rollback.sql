-- Rollback de plantillas-notif-cierre-con-y-sin-adjunto-sac.sql (change dm-ticket-75773-sac-adjuntos-email-cierre, task 2.4)
-- Estado previo en DESARROLLO (2026-12-18): CIERREGESTIONSAC (COD 25) con CAMPO_ADJUNTO = 'RUTA_ADJUNTO' y
-- parametros 1 y 2; no existe CIERREGESTIONSACADJ. Borrar la plantilla nueva solo si no tiene eventos
-- (si los tiene, desactivarla con ACTIVO = 0 en lugar de borrarla).

UPDATE PLANTILLAS_NOTIFICACIONES P
SET P.CAMPO_ADJUNTO = 'RUTA_ADJUNTO'
WHERE P.EVENTO = 'CIERREGESTIONSAC';

DELETE FROM PARAMS_PLANTILLAS_NOTIF X
WHERE X.COD_PLANTILLA_NOTIFICACION = (SELECT P.COD_PLANTILLA_NOTIFICACION FROM PLANTILLAS_NOTIFICACIONES P
                                      WHERE P.EVENTO = 'CIERREGESTIONSACADJ');

DELETE FROM PLANTILLAS_NOTIFICACIONES P
WHERE P.EVENTO = 'CIERREGESTIONSACADJ';
