## 1. Preparación

- [x] 1.1 Confirmar que `abm/ver_grupo_afiliados` (111741679) está tomado en la instancia (archivos de `skills/` con contenido, escritura de eventos llega a la BD); si no, pedirle al desarrollador que lo tome. Leer `JK3-ADA/Forms/111741679-ver_grupo_afiliados/AGENTS.md`.

## 2. Dependencias

- [x] 2.1 Linkear el reporte `ReporteConfigCuotasPeriodicas` (COD_REPORTE_WEB 1008416) con `linkear_reporte_formulario`; verificar que aparece en `listar_reportes_del_formulario` y en `dependencias/dependencias.json`.
- [x] 2.2 Linkear el webservice `PROC_EMPRESA_CRED_CONFIG` (COD_METODO_WEBSERVICE 10084423) con `linkear_webservice_formulario`; verificar con `listar_webservices_del_formulario` y en `dependencias/dependencias.json`.

## 3. Estructura

- [x] 3.1 Agregar en `GRILLA_SOLICITUDES` (1117411957) la columna `ESTADO_CUENTA`, título "Ver estado de cuenta", `COD_TIPO_CONTROL` 1, no editable, después de `ACCIONES`, con `agregar_columna_grilla`.
- [x] 3.2 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío que `form.json`/`form.html` tienen la columna `ESTADO_CUENTA` en `GRILLA_SOLICITUDES`.

## 4. Eventos

- [x] 4.1 En `eventos/111741679-FORM_SCRIPTS.js`, dentro de `cargarSolicitudes()`, armar `item.ESTADO_CUENTA` con un botón que llame a `verEstadoCuenta(COD_CONFIGURACION)`; escribir el archivo completo.
- [x] 4.2 Agregar `verEstadoCuenta(codConfiguracion)`: `spinner` visible, `WebserviceJKMT.Ejecutar("PROC_EMPRESA_CRED_CONFIG", { TABLA: 'CUOTAS_PERIODICAS', CODIGO })` asincrónico; en éxito y en error, `WebapiJKMT.llamada` a `stimulsoft/getreportpdf` con `_nombreReporte_: "ReporteConfigCuotasPeriodicas"`, `folder: "others"`, `codUsuario`, `PCOD_CONFIGURACION` y `COD_EMPRESA_ENTRADA` solo si hay empresa; `window.open` del PDF; error con `BSAlert`.
- [x] 4.3 Releer en frío `FORM_SCRIPTS.js` contra el original: `cargarSolicitudes()` y `descargarCertificado()` intactos más lo nuevo. `compilar_y_previsualizar` con `exitoso: true`.

- [x] 4.4 En `cargarSolicitudes()`, después de `FuncionesGrillas.llenarGrilla("GRILLA_SOLICITUDES", ...)`, llamar a `FuncionesGrillas.ocultarSeleccion("GRILLA_SOLICITUDES")` para ocultar la columna `_SEL_` (la propiedad `SELECCION = 0` ya está en BD pero el compilador no emite `data-seleccion`). Releer en frío y `compilar_y_previsualizar` con `exitoso: true`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 ~~`ver_grupo_afiliados` ya está en `playwright/formularios.json`: correr el smoke genérico con `npm test -- -g "ver_grupo_afiliados"` y verificar que pasa. No hay spec nuevo que escribir.~~ **Anulada por el desarrollador (2026-11-05)**: no se corre Playwright en este change; la verificación queda en 6.1.

## 6. Verificación manual

- [x] 6.1 Con un usuario afiliado con grupos activos: el botón de `ESTADO_CUENTA` abre el PDF de `ReporteConfigCuotasPeriodicas` con los datos del grupo y de la empresa en el encabezado; el botón de certificado sigue funcionando; la grilla no muestra la columna de selección. Confirmación del desarrollador (con captura o descripción de lo visto).
