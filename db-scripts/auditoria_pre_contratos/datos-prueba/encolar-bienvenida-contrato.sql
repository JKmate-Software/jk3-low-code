-- Prueba de envio de la carta BIENVENIDACONTRATO en DESARROLLO (descartable).
-- Requiere aplicado el despliegue completo: despliegue/dm-plantilla-bienvenida-contrato.sql (PARTE 1: los
-- dos SP; webservices PROC_GET_DATOS_NOTIF_BIENV_CTR y PROC_PROGRAMAR_NOTIF_BIENV_CTR; PARTE 2: plantilla).
-- El mail va al EMAIL del cliente del contrato (CLIENTES.EMAIL): elegir un contrato cuyo cliente
-- tenga un email de prueba. El contrato 36606 -> jonnathang.jakemate@gmail.com.

-- 1. Encolar (RESULTADO = 1; MENSAJE_ERROR avisa si se usa el reporte de la plantilla).
SELECT * FROM PROC_PROGRAMAR_NOTIF_BIENV_CTR(36606);

-- 2. Ver el evento encolado y si ya lo envio el servicio (FECHA_HORA_NOTIFICACION).
SELECT E.COD_EVENTO_NOTIFICACION, E.FECHA_HORA_PROGRAMACION, E.FECHA_HORA_NOTIFICACION,
       E.COD_REPORTE_WEB AS REPORTE_EVENTO, E.DESTINATARIO, E.ASUNTO, X.NOMBRE, X.VALOR_ENTERO
FROM EVENTOS_NOTIFICACIONES E
INNER JOIN PLANTILLAS_NOTIFICACIONES P ON P.COD_PLANTILLA_NOTIFICACION = E.COD_PLANTILLA_NOTIFICACION
LEFT  JOIN PARAMS_EVENTOS_NOTIF X ON X.COD_EVENTO_NOTIFICACION = E.COD_EVENTO_NOTIFICACION
WHERE P.EVENTO = 'BIENVENIDACONTRATO'
ORDER BY E.COD_EVENTO_NOTIFICACION DESC;

-- 3. Lo que va a leer el servicio para ese evento (pendientes y ya programados).
SELECT COD_EVENTO_NOTIFICACION, ASUNTO, CAMPO_DESTINATARIO, NOMBRE_REPORTE
FROM PROC_GET_EVENTO_NOTIF_PEND('BIENVENIDACONTRATO');

-- 4. Reenviar la prueba: el proc 3 no encola dos veces el mismo contrato. Borrar el evento de prueba
--    (solo eventos de esta plantilla) y volver al paso 1:
-- DELETE FROM PARAMS_EVENTOS_NOTIF WHERE COD_EVENTO_NOTIFICACION = <cod_evento>;
-- DELETE FROM EVENTOS_NOTIFICACIONES WHERE COD_EVENTO_NOTIFICACION = <cod_evento>;
