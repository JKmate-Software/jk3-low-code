## Context

`abm/ver_grupo_afiliados` (111741679) no es ABM (`NOMBRE_TABLA` vacío). `FORM_ONLOAD` llama a
`cargarSolicitudes()`, que llena la SELGRID `GRILLA_SOLICITUDES` con `PROC_GET_CUOTAS_PER_X_COD_CLI`
(`NRO_DOCUMENTO = _usuario.ALIAS`) y arma en `ACCIONES` un botón HTML que llama a
`descargarCertificado(cod)`. Esa función genera `ReporteGrupoAfiliadoConfig` en PDF con
`WebapiJKMT.llamada` (`controlador: "stimulsoft"`, `metodo: "getreportpdf"`) y abre la URL resultante.

Los otros 5 formularios que usan `ReporteConfigCuotasPeriodicas` siguen el mismo patrón: consultan
`PROC_EMPRESA_CRED_CONFIG` y luego llaman a `ReporteJKMT.stimulsoft(...)` (visor).

## Goals / Non-Goals

**Goals:**
- Reusar el mecanismo de PDF que ya usa este formulario, sin objetos de BD nuevos.

**Non-Goals:**
- Refactorizar `descargarCertificado` ni el `alert(error)` existente en `cargarSolicitudes()`.
- Validar del lado servidor la pertenencia del `COD_CONFIGURACION` al afiliado.

## Decisions

- **PDF con `getreportpdf` en vez del visor `ReporteJKMT.stimulsoft`**: es autoconsulta del afiliado y
  el formulario ya entrega el certificado así; mantiene una sola experiencia. Alternativa descartada:
  el visor, como en los formularios internos.
- **Columna propia `ESTADO_CUENTA`** (INPUT TEXT, `COD_TIPO_CONTROL` 1, no editable, contenido HTML
  armado en `cargarSolicitudes()` igual que `ACCIONES`) en vez de un segundo botón dentro de `ACCIONES`:
  pedido explícito del desarrollador, más visible.
- **Empresa con `PROC_EMPRESA_CRED_CONFIG`, asincrónico**: callback de éxito y de error encadenan la
  generación del PDF; si no hay fila o falla, se genera sin `COD_EMPRESA_ENTRADA` (se omite el campo, no
  se manda `null`). Mismo criterio que `abm/abm_config_cuotas_periodicas`.
- **Función nueva `verEstadoCuenta(codConfiguracion)`** en `FORM_SCRIPTS`; errores con `BSAlert`.
  Parámetros de `getreportpdf`: `_nombreReporte_`, `folder: "others"`, `codUsuario: _cod_usuario`,
  `PCOD_CONFIGURACION`, `COD_EMPRESA_ENTRADA`.

## Risks / Trade-offs

- [`ReporteConfigCuotasPeriodicas` tiene `ES_PDF = 0`] → `ReporteGrupoAfiliadoConfig` también y
  `getreportpdf` funciona igual; se verifica en la prueba manual.
- [El usuario de autoconsulta podría no tener acceso a los datos del reporte] → verificar con un usuario
  afiliado real, no solo con un usuario interno.
- [Pérdida de código al reescribir `FORM_SCRIPTS` en el VFS] → escribir el archivo completo y releerlo
  en frío contra el original (`cargarSolicitudes`, `descargarCertificado`).
