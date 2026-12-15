## Context

Motivación y alcance: ver `proposal.md`. Datos constatados en `naturaleza-test` y DESARROLLO el
2026-12-15.

- **Contratos.** La Naturaleza tiene 6013 contratos. De ellos, 4822 son "viejos": no tienen
  pre-contrato (`PRE_CONTRATOS_ARTICULOS.COD_CONTRATO_DET`). Todos, salvo uno, tienen
  `CONTRATOS.COD_PROPUESTA`. La sepultura se obtiene por
  `PROPUESTA.COD_PARCELA → PARCELA → MANZANA → ZONAS_PARQUES`. En los ejemplos,
  `PARCELA.LEGAJO` = "AL-I-949", `NIVELES` = 3, manzana "ALGARROBO" y zona "UNICO".
- **Titulares.** Están en `CONTRATOS_CLIENTES` (PK `COD_CONTRATO, COD_CLIENTE, COD_CARACTER_TITULAR`;
  `FECHA_BAJA` nula = vigente) y `CARACTER_TITULARES`. Los datos personales vienen de `CLIENTES`
  (`NOMBRE`, `NRO_DOCUMENTO`, `TELEFONO`, `EMAIL`, `COD_DOMICILIO`) y de
  `DOMICILIOS` (`DIRECCION`, `CODIGO_POSTAL`, `COD_LOCALIDAD`) → `LOCALIDADES` → `PROVINCIAS`.
- **Escaneos.** `CONTRATOS_ESCANEOS (COD_CONTRATO, ORDEN, RUTA, COD_TIPO_DOCUMENTO)` se lista en
  Consulta General de Cliente con `PROC_ESCANEOS_CLIENTES`. En La Naturaleza el tipo de documento
  va con `LEFT JOIN`; en DESARROLLO, con `INNER JOIN`. Como cargamos el tipo, aparece en los dos.
- **Subida de archivos.** Patrón de `abm/crm_adjuntar_archivos` (1002011653, `FORM_SCRIPTS`):
  - se llama a `WebapiJKMT.llamada({destino: "webservice", controlador: "archivos", metodo: "recibirarchivobase64", tipo: "POST", mime: 'application/x-www-form-urlencoded; charset=ISO-8859-1', data: {ARCHIVO: <dataURL base64>, EXTENSION, FOLDER: "jkmtweb3"}})`;
  - responde `resultado.URL`;
  - la ruta que se guarda es `WebapiJKMT.webservice + "/" + resultado.URL`.
- **Mail con reporte adjunto.** Patrón de `PROC_PROGRAMAR_ENVIO_COTIZ_SS`:
  - inserta en `EVENTOS_NOTIFICACIONES` (con `GEN_EVENTOS_NOTIFICACIONES`) y en
    `PARAMS_EVENTOS_NOTIF (COD_EVENTO_NOTIFICACION, COD_PLANTILLA_NOTIFICACION, ORDEN, VALOR_ENTERO, NOMBRE)`;
  - la plantilla (`PLANTILLAS_NOTIFICACIONES`, evento único) define:
    - `COD_METODO_WEBSERVICE`: webservice de datos; usa el código estable
      (`METODOS_WEBSERVICES.COD_METODO_WEBSERVICE`);
    - `CAMPO_DESTINATARIO`: columna del resultado con el mail;
    - `COD_REPORTE_WEB`: reporte que se adjunta.

## Goals / Non-Goals

**Goals:**
- Que la búsqueda por propuesta funcione para contratos viejos y nuevos.
- Que el PDF archivado sea una foto del momento de la solicitud: el solicitante, la sepultura y los
  titulares vigentes al generarla.
- No modificar ningún objeto existente.

**Non-Goals:**
- Tocar `PROC_ESCANEOS_CLIENTES` o Consulta General de Cliente.
- Validar la deuda o dar de baja al titular (fuera de alcance, ver `proposal.md`).
- Reintentos automáticos del mail: los maneja el motor de notificaciones.

## Decisions

1. **"Venta confirmada" = contrato vigente en `CONTRATOS` para la propuesta**, no
   `PRE_CONTRATOS_ARTICULOS.COD_CONTRATO_DET`.
   - Motivo: la especificación original (tarea #6197) usaba el pre-contrato, y así quedaban afuera
     los 4822 contratos viejos, que son justamente el caso del ticket.
   - `CONTRATOS.COD_PROPUESTA` cubre los dos casos.
   - Alternativa descartada: mantener el pre-contrato. No resuelve el pedido.

2. **Número de propuesta ingresado = `PROPUESTA.LEGAJO`** (el que figura como "Propuesta N°" en los
   documentos). Si el legajo trae más de una propuesta, la grilla lista los contratos de todas.
   - Alternativa descartada: buscar por `COD_PROPUESTA`. Es interno y el operador no lo conoce.

3. **Dos pasos por solicitud: registrar → PDF y subida → archivar y programar mail.**
   - `PROC_INS_SOLICITUD_RENUNCIA` registra la fila y devuelve `COD_SOLICITUD_RENUNCIA` y
     `NRO_SOLICITUD`, que el reporte necesita para imprimir el número.
   - El JS renderiza `reporteSolicitudRenunciaTitular`, lo exporta a PDF en base64 y lo sube.
   - `PROC_UPD_PDF_SOLIC_RENUNCIA` graba `RUTA_PDF`, inserta en `CONTRATOS_ESCANEOS` (tipo
     "SOLICITUD RENUNCIA TITULARIDAD", `ORDEN` = máximo + 1) y programa el mail si hay e-mail.
   - Es idempotente sobre la solicitud: si ya tiene `RUTA_PDF`, actualiza la misma fila de
     escaneos en lugar de duplicarla. Eso permite reintentar si la subida falló.
   - Alternativa descartada: hacer todo en un único SP. No es posible, porque el PDF se genera en
     el navegador entre los dos pasos.

4. **Generación del PDF en el navegador con el reporte JK3 y exportación de Stimulsoft.** No hay en
   el repo un ejemplo de "exportar reporte a base64".
   - La task 4.1 verifica en runtime el objeto (`ReporteJKMT`/`ReportesJKMT`) y el método de
     exportación de Stimulsoft (`report.exportDocumentAsync(..., Stimulsoft.Report.StiExportFormat.Pdf)`).
   - Antes de seguir con el resto del JS, se deja anotado en `design.md` cuál se usa.
   - Alternativa descartada: una URL que genere el PDF al abrirla, como los contratos de La
     Naturaleza. No hay un endpoint conocido para reportes JK3 y el desarrollador eligió el patrón
     de `crm_adjuntar_archivos`.

5. **El reporte toma los titulares en vivo, con dos webservices.**
   - `PROC_GET_SOLICITUD_RENUNCIA` trae la cabecera (solicitante + sepultura + e-mail).
   - `PROC_LIST_TIT_SOLIC_RENUNCIA` trae los titulares vigentes del contrato, en una banda de datos
     que crece sin límite de renglones (a pedido de René, 2026-12-15).
   - Como el PDF se archiva en el momento, conserva la foto. El mail se arma minutos después con el
     mismo reporte; si en ese lapso cambiara la titularidad, diferiría. Es un riesgo aceptado.
   - Alternativa descartada: una tabla de detalle con la foto de los titulares. Es más objeto de BD
     sin una necesidad real.

6. **Mail: `PROC_GET_SOLICITUD_RENUNCIA` sirve también de webservice de datos de la plantilla**
   (`CAMPO_DESTINATARIO = 'EMAIL'`, parámetro `P_COD_SOLICITUD_RENUNCIA` en
   `PARAMS_EVENTOS_NOTIF.NOMBRE`).
   - La plantilla se inserta con un script aparte, después de crear el webservice y el reporte,
     resolviendo sus códigos por `NOMBRE`.

7. **Tipo de documento** sin generador propio: `INSERT ... SELECT MAX(COD_TIPO_DOC_ESCANEOS) + 1`
   con `WHERE NOT EXISTS` por `DESCRIPCION`. Los SPs lo buscan por `DESCRIPCION`, no por código,
   porque el código cambia en cada base.

8. **Formulario no ABM:** `GRILLA_CONTRATOS` y `GRILLA_TITULARES` son SELGRID (GRID-01), con ID en
   mayúsculas y se inicializan en `FORM_ONLOAD`. El N° de propuesta va en INPUT INT
   (CTRL-03, es un código).

## Risks / Trade-offs

- [El método de exportación a base64 de Stimulsoft no está disponible en el runtime de JK3] → la
  task 4.1 lo verifica primero. Si falla, se para y se consulta al desarrollador antes de cambiar el
  enfoque.
- [Falla la subida y la solicitud queda sin PDF] → el formulario avisa el N° y ofrece reintentar
  (decisión 3). Las solicitudes sin `RUTA_PDF` se detectan con un SELECT sobre la tabla.
- [El nivel o el sector no son lo que el cliente espera en el formato] → `PARCELA.NIVELES` y
  `ZONAS_PARQUES.DESCRIPCION` son la mejor aproximación con los datos actuales. Se valida con René
  en la prueba; si cambia, es un ajuste de columna en `PROC_GET_SOLICITUD_RENUNCIA`.
- [Mail distinto del PDF archivado si cambia la titularidad en el lapso del envío] → aceptado
  (decisión 5).
- [`PARAMS_EVENTOS_NOTIF.NOMBRE` no coincide con el nombre que registra el webservice] → se verifica
  contra `PARAMS_METODOS_WEBSERV` al crear la plantilla (gotcha de `jk3-javascript-conventions`).

## Migration Plan

1. Aplicar en DESARROLLO los scripts de `db-scripts/solicitud_renuncia_titular/pendientes/` en
   orden (01 tabla, 02 tipo de documento, 03 SPs), con el ok del desarrollador (`jkmate-apply`).
2. Crear los webservices y el reporte. Recién después, aplicar el script 04 (plantilla de
   notificación).
3. El pase a La Naturaleza va por migraciones y el VCS: formulario, webservices y reporte enviados a
   la central.
4. Rollback: los `DROP`/`DELETE` inversos están en el encabezado de cada script. No hay objetos
   existentes modificados.

## Open Questions

- Texto fijo del cuerpo del mail (supuesto de la cotización: se acuerda con el cliente). Se carga en
  `PLANTILLAS_NOTIFICACIONES.PLANTILLA`/`ASUNTO`; un texto provisorio no cambia las tasks.
