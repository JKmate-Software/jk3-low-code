## 1. Base de datos (DESARROLLO, con confirmación del desarrollador en `jkmate-apply`)

- [ ] 1.1 Aplicar `db-scripts/solicitud_renuncia_titular/pendientes/01-tabla-solicitudes-renuncia-titular.sql` (tabla `SOLICITUDES_RENUNCIA_TITULAR` + `GEN_SOLICITUDES_RENUNCIA_TIT`); verificar con `SELECT` en `RDB$RELATIONS`/`RDB$GENERATORS`
- [ ] 1.2 Aplicar `db-scripts/solicitud_renuncia_titular/pendientes/02-tipo-documento-escaneo-renuncia.sql`; verificar que `TIPOS_DOCUMENTOS_ESCANEOS` tiene una sola fila 'SOLICITUD RENUNCIA TITULARIDAD'
- [ ] 1.3 Aplicar `db-scripts/solicitud_renuncia_titular/pendientes/03-sps-solicitud-renuncia.sql` (6 SPs); verificar con `SELECT * FROM PROC_LIST_CONTRATOS_RENUNCIA(<legajo real>)` y `PROC_LIST_TITULARES_RENUNCIA(<contrato real>)` con datos reales de DESARROLLO (contrato viejo y nuevo si hay)

## 2. Formulario `abm/solicitud_renuncia_titular`

- [ ] 2.1 Crear el formulario común "Solicitud de renuncia de titularidad" en el menú Ventas con `jkmate-form-catalogo` (ok del desarrollador); verificar que queda montado en `JK3-ADA/Forms/<cod>-solicitud_renuncia_titular/` y leer su `AGENTS.md`
- [ ] 2.2 `crear_webservice_desde_procedure` para `PROC_LIST_CONTRATOS_RENUNCIA`, `PROC_LIST_TITULARES_RENUNCIA`, `PROC_INS_SOLICITUD_RENUNCIA`, `PROC_UPD_PDF_SOLIC_RENUNCIA`, `PROC_GET_SOLICITUD_RENUNCIA` y `PROC_LIST_TIT_SOLIC_RENUNCIA`, linkeados al formulario; verificar nombres de parámetros en `PARAMS_METODOS_WEBSERV` y que figuran en `dependencias/dependencias.json`
- [ ] 2.3 `crear_control`: `TXT_PROPUESTA` (INPUT INT, "Propuesta N°"), `BTN_BUSCAR`, SELGRID `GRILLA_CONTRATOS` (columnas con `agregar_columna_grilla`: Contrato, Sepultura, Nivel, Manzana, Sector, Fecha adquisición; `COD_CONTRATO` oculto), SELGRID multiselección `GRILLA_TITULARES` (Apellido y nombre, DNI, Carácter, E-mail; `COD_CLIENTE` y `COD_CARACTER_TITULAR` ocultos) y `BTN_GENERAR` ("Generar solicitudes"); IDs de grilla en mayúsculas y anchos solo con `RESPONSIVE`
- [ ] 2.4 `compilar_y_previsualizar` (`exitoso: true`) y verificar en fresco los IDs de 2.3 en `form.json`/`form.html`

## 3. Reporte `reporteSolicitudRenunciaTitular`

- [ ] 3.1 `crear_reporte` + `agregar_webservice_reporte` con `PROC_GET_SOLICITUD_RENUNCIA` (cabecera) y `PROC_LIST_TIT_SOLIC_RENUNCIA` (banda de titulares, sin límite de renglones); `linkear_reporte_formulario`
- [ ] 3.2 Diseñar con `modificar_json_reporte` el formato de `workspace/75685/SOLICITUD DE RENUNCIA 1.pdf`: logo, Solicitud N° y fecha, Datos del solicitante (incl. "Actúa en calidad de"), Datos de la sepultura, titulares, "Documentación que aporta", texto legal y firmas; aplicar `docs/convenciones/preferencias-reportes.md`; verificar con `capturar_vista_previa_reporte` para una solicitud de prueba con 3 titulares

## 4. JS del formulario

- [ ] 4.1 Verificar en runtime (vista previa del formulario) el objeto de reportes (`ReporteJKMT`/`ReportesJKMT`) y cómo exportar `reporteSolicitudRenunciaTitular` a PDF base64 con Stimulsoft (`exportDocumentAsync` con `StiExportFormat.Pdf`) y cómo obtener el `COD_USUARIO` de sesión; anotar el resultado en `design.md` (decisión 4). Si no se puede exportar, parar y consultar al desarrollador
- [ ] 4.2 `crear_evento_formulario` `FORM_SCRIPTS` con las funciones: `buscarContratos`, `cargarTitulares`, `generarSolicitudes` (una llamada a `PROC_INS_SOLICITUD_RENUNCIA` por titular seleccionado, en secuencia), `generarPdfSolicitud` (reporte → base64), `subirPdf` (patrón `crm_adjuntar_archivos`: `WebapiJKMT.llamada` a `archivos/recibirarchivobase64`, `FOLDER: "jkmtweb3"`, ruta `WebapiJKMT.webservice + "/" + resultado.URL`) y `registrarPdf` (`PROC_UPD_PDF_SOLIC_RENUNCIA`); todo error con `BSAlert` (los tres caminos de `jk3-javascript-conventions`), parámetros nulos como `undefined`, un objeto de parámetros por llamada (EVT-02) y fechas en `ONPINTARCELDA` (EVT-03)
- [ ] 4.3 `crear_evento_formulario` `FORM_ONLOAD` que inicializa `GRILLA_CONTRATOS` y `GRILLA_TITULARES` vacías; `crear_evento_control` `click` de `BTN_BUSCAR` y `BTN_GENERAR`, y el evento de selección de fila de `GRILLA_CONTRATOS` (tipo confirmado en `skills/esquema-eventos.json` antes de crearlo) que llama a `cargarTitulares`
- [ ] 4.4 Al terminar, mostrar el resumen: N° de cada solicitud, si se archivó y si se programó el mail o el titular no tiene e-mail; si falló la subida, ofrecer "Reintentar PDF" para esas solicitudes (vuelve a `generarPdfSolicitud` → `registrarPdf` con el mismo `COD_SOLICITUD_RENUNCIA`)
- [ ] 4.5 `compilar_y_previsualizar` y verificación en fresco de `form.json`/`form.html` y de los `.js` en `eventos/`

## 5. Notificación por mail

- [ ] 5.1 Aplicar `db-scripts/solicitud_renuncia_titular/pendientes/04-plantilla-notificacion-renuncia.sql` (con ok del desarrollador) recién después de 2.2 y 3.1, verificando antes que los dos subselects del encabezado no devuelven NULL
- [ ] 5.2 Verificar que `PARAMS_EVENTOS_NOTIF.NOMBRE = 'P_COD_SOLICITUD_RENUNCIA'` coincide con el parámetro registrado del webservice `PROC_GET_SOLICITUD_RENUNCIA`; si no coincide, ajustar el SP `PROC_UPD_PDF_SOLIC_RENUNCIA` con un script nuevo en `pendientes/`

## 6. Prueba integral con datos reales de DESARROLLO

- [ ] 6.1 Generar solicitudes para dos titulares de un contrato real (uno con e-mail y otro sin): verificar 2 filas en `SOLICITUDES_RENUNCIA_TITULAR` con `RUTA_PDF`, 2 filas en `CONTRATOS_ESCANEOS` con el tipo nuevo, 1 evento en `EVENTOS_NOTIFICACIONES` con su `PARAMS_EVENTOS_NOTIF`, y el aviso de "sin e-mail" para el otro
- [ ] 6.2 Abrir Consulta General de Cliente (1002011519) de un titular del contrato y verificar que la solapa Escaneos lista la solicitud y abre el PDF
- [ ] 6.3 Casos de error: propuesta inexistente, propuesta con contrato dado de baja, `BTN_GENERAR` sin selección; cada uno con su `BSAlert`

## Testing automatizado (Playwright)

- [ ] 7.1 Agregar `abm/solicitud_renuncia_titular` a `playwright/formularios.json` y correr `npm test -- -g "solicitud_renuncia_titular"` (smoke genérico: abre y los controles responden); no requiere spec propio

## Testing con Claude in Chrome

- [ ] 7.2 Ejercitar el flujo completo de 6.1 en la instancia DESARROLLO y validar visualmente el PDF generado contra el formato del cliente (complemento de 3.2)

## Verificación manual

- [ ] 7.3 El desarrollador confirma (captura o descripción) que el PDF respeta el formato de La Naturaleza y que el mail llega con el adjunto (depende del servidor de correo)
