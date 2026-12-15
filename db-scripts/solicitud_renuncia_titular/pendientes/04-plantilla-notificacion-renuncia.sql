/*
  Change: rg-ticket-75685-solicitud-renuncia-titularidad
  Ticket JKmate: #75685
  Objeto: INSERT de catalogo en PLANTILLAS_NOTIFICACIONES (evento 'SOLRENUNCIATIT'): mail al titular que
          renuncia con el PDF de la solicitud adjunto.
  Requiere (aplicar DESPUES de crearlos con las tools MCP):
    - webservice PROC_GET_SOLICITUD_RENUNCIA (METODOS_WEBSERVICES.NOMBRE)
    - reporte reporteSolicitudRenunciaTitular (REPORTES_WEB.NOMBRE)
  Antes de aplicar: si alguno de los dos subselects devuelve NULL, NO aplicar (avisar al desarrollador).
    SELECT MAX(COD_METODO_WEBSERVICE) FROM METODOS_WEBSERVICES WHERE NOMBRE = 'PROC_GET_SOLICITUD_RENUNCIA';
    SELECT MAX(COD_REPORTE_WEB) FROM REPORTES_WEB WHERE NOMBRE = 'reporteSolicitudRenunciaTitular';
  Patron: plantilla 'Envio de Cotizacion SS' (EVENTO ENVIOCOTIZSS, COD_TIPO_NOTIFICACION 1).
  Texto del mail: PROVISORIO, a acordar con el cliente (supuesto de la cotizacion). Se ajusta con un UPDATE
  posterior de ASUNTO/PLANTILLA, sin cambiar el codigo.
  Tipo: INSERT de catalogo, idempotente (no inserta si ya existe el evento).
  Inverso (rollback):
    DELETE FROM PLANTILLAS_NOTIFICACIONES WHERE EVENTO = 'SOLRENUNCIATIT';
*/

INSERT INTO PLANTILLAS_NOTIFICACIONES (COD_PLANTILLA_NOTIFICACION, COD_TIPO_NOTIFICACION, COD_METODO_WEBSERVICE,
    NOMBRE, PLANTILLA, EVENTO, ACTIVO, ASUNTO, CAMPO_DESTINATARIO, EDITABLE, COD_REPORTE_WEB)
SELECT GEN_ID(GEN_PLANTILLAS_NOTIFICACIONES, 1), 1,
    (SELECT MAX(W.COD_METODO_WEBSERVICE) FROM METODOS_WEBSERVICES W WHERE W.NOMBRE = 'PROC_GET_SOLICITUD_RENUNCIA'),
    'Solicitud de renuncia de titularidad',
    'Estimado/a, le enviamos adjunta la Solicitud de renuncia de titularidad registrada en La Naturaleza. Ante cualquier consulta, comuniquese con nosotros.',
    'SOLRENUNCIATIT', 1, 'Solicitud de renuncia de titularidad', 'EMAIL', 0,
    (SELECT MAX(R.COD_REPORTE_WEB) FROM REPORTES_WEB R WHERE R.NOMBRE = 'reporteSolicitudRenunciaTitular')
FROM RDB$DATABASE
WHERE NOT EXISTS (SELECT 1 FROM PLANTILLAS_NOTIFICACIONES X WHERE X.EVENTO = 'SOLRENUNCIATIT');
