## 1. Base de datos (DESARROLLO)

- [x] 1.1 Macro `CRMREPCOTZ` en `CONFIGURACION_GENERAL`, vacía: script
  `db-scripts/widget_envio_cotizacion_crm/pendientes/01-macro-crmrepcotz.sql` (INSERT idempotente,
  inverso en el encabezado). Verificar con
  `SELECT MACRO, VALOR_CARACTER FROM CONFIGURACION_GENERAL WHERE MACRO = 'CRMREPCOTZ'`: una fila, con
  valor vacío.
- [x] 1.2 SP nuevo `PROC_GET_COTIZ_PROPUESTA`: script
  `db-scripts/widget_envio_cotizacion_crm/pendientes/02-proc-get-cotiz-propuesta.sql`.
  - Verificar con `SELECT * FROM PROC_GET_COTIZ_PROPUESTA(<cotización de DESARROLLO con CANT_MESES > 1>)`:
    - `NRO_COTIZACION` = `COT-<año>-<6 dígitos>`;
    - `FECHA_VALIDEZ` = `FECHA_EMISION + 14`;
    - `MONTO_DIARIO` = `CEILING(MONTO_CUOTA / 3000) * 100`;
    - `FECHA_SEGUNDA_CUOTA` según `DET_CONDICIONES_VENTAS` de su condición.
  - Verificar también con `NULL` → `RESULTADO = 0`.
- [x] 1.3 Verificar los bordes de `PROC_GET_COTIZ_PROPUESTA` con cotizaciones de DESARROLLO elegidas por
  `SELECT`:
  - una de contado (`CANT_MESES` 1) → `FECHA_SEGUNDA_CUOTA` nula;
  - un vendedor con `TELEFONO_MOVIL` con `+`, espacios o guiones (por ejemplo '+595 981-308915') →
    `URL_WHATSAPP` = `https://wa.me/595981308915`;
  - un vendedor sin móvil → `URL_WHATSAPP` nula;
  - un vendedor sin usuario con foto → `FOTO_URL` nula.
  Verificado el 2026-12-17: 87 (contado, 2.a cuota nula, wa.me/595981308915, foto), 55 (sin móvil ni foto:
  `URL_WHATSAPP` y `FOTO_URL` nulas) y 84 (crédito, 2.a cuota 04/10/2026; sin `URL_BASE_IN`, `FOTO_URL` nula).
- [x] 1.4 Foto del vendedor por URL (la ruta que guarda `abm/usuarios` en `USUARIOS.FOTO_USUARIO`, p. ej.
  `Files/attachments/...`): script
  `db-scripts/widget_envio_cotizacion_crm/aplicados/20261217-03-proc-get-cotiz-propuesta-foto-url.sql`
  (respaldo en `rollback/20261217-03-proc-get-cotiz-propuesta-foto-url-rollback.sql`). Agrega el parámetro
  opcional `URL_BASE_IN` y reemplaza `FOTO_VENDEDOR` (BLOB) por `FOTO_URL`: ruta `http(s)` tal cual, ruta
  relativa con `URL_BASE_IN` delante, sin ruta o sin base → nula (logo).
- [x] 1.5 Webservice `PROC_GET_COTIZ_PROPUESTA`: parámetro `URL_BASE_IN` (VarChar 500) y SSQL
  `SELECT * FROM PROC_GET_COTIZ_PROPUESTA(@COD_COTIZACION_MOV_IN, @URL_BASE_IN)`; `verPDF()` manda
  `URL_BASE_IN: WebapiJKMT.webservice` para `crm_cotizacion_propuesta`; el reporte carga la foto con
  `ImageURL` = `FOTO_URL` y muestra el logo cuando viene vacía.

## 2. Webservice y reporte

- [x] 2.1 Crear el webservice `PROC_GET_COTIZ_PROPUESTA` con `crear_webservice_desde_procedure`
  (`nombreProcedure: PROC_GET_COTIZ_PROPUESTA`). Verificar con `consultar_parametros_webservice` que el
  parámetro quedó registrado como `COD_COTIZACION_MOV_IN`.
- [x] 2.2 Leer el JSON de la v6 de `crm_cotizacion_valle_angeles` de Jardín de la Paz
  (`SELECT REPORTE FROM REPORTES_WEB WHERE COD_REPORTE_WEB_COD = 872`, `firebird-clientes`,
  `base: jardines-paraguay-test`, solo lectura). Crear `crm_cotizacion_propuesta` con `crear_reporte` y
  ese JSON como base (D2). Verificar con `consultar_reporte_por_nombre` que existe.
  - Hecho distinto: el reporte (`COD_REPORTE_WEB` 11174227) se armó sobre la plantilla estándar y no sobre la v6, porque el layout se rehízo entero. De la v6 solo se tomaron los nombres de datasets y columnas.
- [x] 2.3 Asignar al reporte, con `agregar_webservice_reporte`, los 6 datasets: `ws_crm_convenio`,
  `ws_crm_mostrar_carro`, `ws_crm_mostrar_cotizacion`, `PROC_DATOS_PLAN_COTIZ_TOOL`,
  `PROC_GET_COTIZ_REPORTE_PRODUCTO` y `PROC_GET_COTIZ_PROPUESTA`. Verificar con
  `listar_webservices_del_reporte`: 6 métodos.
  - Hecho distinto: se asignaron solo los 3 datasets que usa el layout (`PROC_GET_COTIZ_PROPUESTA` 111742040, `PROC_GET_COTIZ_REPORTE_PRODUCTO` 111741446 y `PROC_DATOS_PLAN_COTIZ_TOOL` 11174827). Los otros 3 agregaban consultas sin uso.
- [x] 2.4 Rearmar el layout con `modificar_json_reporte`, siempre con el JSON completo (D7), y releerlo
  con `obtener_json_reporte` tras cada cambio. Secciones:
  - encabezado: "PROPUESTA PERSONALIZADA", `NRO_COTIZACION`, prospecto, emisión, "Precio garantizado
    hasta";
  - plan con frase fija;
  - recuadro "SU CUOTA MENSUAL" con "Menos de Gs. `MONTO_DIARIO_FMT` por día" y cuotas fijas, oculto en
    contado;
  - "Todo lo que incluye su plan": HTML de `CARACTERISTICAS` en 1 columna, `AllowHtmlTags` + `CanGrow`;
  - "Su inversión", con reconocimiento y anticipo según `MUESTRA_*` y la 2.a cuota oculta si
    `FECHA_SEGUNDA_CUOTA` es nula;
  - pie: foto `FOTO_URL` o logo, nombre, email, WhatsApp y QR (`StiBarCode` QR con `URL_WHATSAPP`),
    ocultos sin móvil; texto fijo "Asesor Previsor · Casa Central Asunción" junto al nombre.
  Verificar con `abrir_vista_previa_reporte` / `capturar_vista_previa_reporte` sobre una cotización de
  DESARROLLO.
  Hecho en las versiones 6 a 10 del reporte (la 10, `COD_REPORTE_WEB_COD` 34273, es la vigente), cada una
  verificada en `REPORTES_WEB` (largo y contenido); el desarrollador validó el PDF en 4.2 y 6.1.

## 3. Formulario `abm/widget_envio_cotizacion_crm`

- [x] 3.1 Tomar el formulario 111741598 con `jkmate-form-checkout` (`tomar_formulario_vcs`; hoy en
  "SOLICITUD APROBADA") y leer su `AGENTS.md`. Verificar que queda montado en
  `JK3-ADA/Forms/111741598-widget_envio_cotizacion_crm/`.
- [x] 3.2 Declarar la macro `CRMREPCOTZ` como `REQUISITS` del formulario (D1) según el `AGENTS.md`
  y las skills del formulario.
  - Si el formulario no admite macros en `REQUISITS`, leerla con `ws_crm_varibles_moneda`
    (`MACRO: "CRMREPCOTZ"`), linkeado al formulario con `linkear_webservice_formulario`, con `BSAlert`
    en el callback de error.
  - Verificar el mecanismo elegido en `dependencias/dependencias.json`.
  - Hecho con la alternativa: no hay tool para `REQUISITS`. La macro se lee con `ws_crm_varibles_moneda` (ya linkeado), igual que `crm_cotizar_ss`.
- [x] 3.3 Modificar `verPDF()` en el `.js` de `FORM_SCRIPTS` (evento existente: escribir el código
  completo y releerlo en frío contra el original). En la rama `cod_cotizacion_mov`, usar el reporte de
  `CRMREPCOTZ` y, si está vacía, `crm_cotizacion_valle_angeles`. Las ramas `crm_multicotiz_ss` y
  `crm_reporte_contrato_tmp` quedan igual. Verificar con un diff del evento contra la versión anterior:
  solo cambia esa rama.
- [x] 3.4 Linkear `crm_cotizacion_propuesta` al formulario con `linkear_reporte_formulario`. Verificar
  con `listar_reportes_del_formulario` y en `dependencias/dependencias.json`.
- [x] 3.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.json` /
  `form.html` el `ID` del formulario y que `FORM_SCRIPTS` tiene el `verPDF()` nuevo.

## 4. Verificación integrada

- [x] 4.1 Sin macro (`CRMREPCOTZ` vacía): abrir `abm/widget_envio_cotizacion_crm?cod_cotizacion_mov=<n>`,
  pulsar ver PDF y confirmar que abre `crm_cotizacion_valle_angeles`, como antes.
- [x] 4.2 Con `CRMREPCOTZ = crm_cotizacion_propuesta`, cargada temporalmente en DESARROLLO: ver el PDF
  generado por `getreportpdf`, no solo el visor.
  - Verificar cada escenario del spec: número, validez, monto diario, características sin cortes,
    reconocimiento y anticipo ocultos en 0, 2.a cuota en crédito y omitida en contado, foto o logo,
    QR que abre `https://wa.me/...` y el texto fijo "Asesor Previsor · Casa Central Asunción".
  - Al terminar, volver a dejar la macro vacía.
  Probadas 4.1 y 4.2 el 2026-12-17. A pedido del desarrollador, la macro quedó otra vez en
  `crm_cotizacion_propuesta` en DESARROLLO (no en el script 1.1, que la crea vacía).

## 5. Testing automatizado (Playwright)

- [x] 5.1 **Anulada** por el desarrollador el 2026-12-17 (no se corre). `widget_envio_cotizacion_crm` ya está en `playwright/formularios.json` (ritual smoke genérico,
  sin spec puntual). Correr `npm test -- -g "widget_envio_cotizacion_crm"` y confirmar que el formulario
  abre y sus controles responden.

## 6. Verificación manual

- [x] 6.1 Visual del PDF (layout, jerarquía, QR escaneable con el teléfono), con un plan de características
  largas y un vendedor con foto. El desarrollador confirma con una captura del PDF.
