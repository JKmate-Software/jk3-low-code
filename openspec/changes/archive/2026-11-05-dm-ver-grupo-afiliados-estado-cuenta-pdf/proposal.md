## Why

En `abm/ver_grupo_afiliados` (autoconsulta del afiliado) hoy solo se puede bajar el certificado del
grupo (`ReporteGrupoAfiliadoConfig`). El afiliado no tiene forma de ver el estado de cuenta de su
cuota periódica, que ya existe como reporte (`ReporteConfigCuotasPeriodicas`, "Reporte estado de
mantenimiento") y se usa desde formularios internos.

## What Changes

- Nueva columna "Ver estado de cuenta" (campo `ESTADO_CUENTA`) en la grilla `GRILLA_SOLICITUDES`,
  con un botón por fila.
- Al hacer clic, se obtiene la empresa de la configuración con el webservice
  `PROC_EMPRESA_CRED_CONFIG` (`TABLA: 'CUOTAS_PERIODICAS'`, `CODIGO: COD_CONFIGURACION`) y se genera
  `ReporteConfigCuotasPeriodicas` en PDF (`PCOD_CONFIGURACION`, `COD_EMPRESA_ENTRADA`) vía
  `stimulsoft/getreportpdf`, abriéndolo en una pestaña nueva.
- Si la consulta de empresa falla o no devuelve filas, el PDF se genera igual sin
  `COD_EMPRESA_ENTRADA` (mismo criterio que los demás formularios que usan el reporte).
- El botón de certificado existente (`ACCIONES`) no cambia.
- Se oculta la columna de selección (`_SEL_`) de `GRILLA_SOLICITUDES` con
  `FuncionesGrillas.ocultarSeleccion`: el formulario no usa selección de filas.

**Fuera de alcance**: validar en el servidor que el `COD_CONFIGURACION` pedido pertenezca al
afiliado logueado. Es un riesgo que ya existe con el certificado y se trata aparte.

## Capabilities

### New Capabilities
- `ver_grupo_afiliados/estado-cuenta-grupo-afiliado`: impresión en PDF del estado de cuenta de cada
  grupo (configuración de cuota periódica) desde la grilla de autoconsulta del afiliado.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/111741679-ver_grupo_afiliados/` (`abm/ver_grupo_afiliados`):
  grilla `GRILLA_SOLICITUDES` (1117411957) y evento `eventos/111741679-FORM_SCRIPTS.js`
  (`cargarSolicitudes()` + función nueva).
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` (columna `ESTADO_CUENTA`),
  `linkear_reporte_formulario`, `linkear_webservice_formulario`, `compilar_y_previsualizar`. El JS
  de `FORM_SCRIPTS` (evento existente) se edita escribiendo el archivo completo.
- **BD**: sin cambios de esquema. No se modifica ningún SP, webservice ni reporte existente.
- **Dependencias nuevas a declarar** en `dependencias/dependencias.json`: reporte
  `ReporteConfigCuotasPeriodicas` (COD_REPORTE_WEB 1008416) y webservice `PROC_EMPRESA_CRED_CONFIG`
  (COD_METODO_WEBSERVICE 10084423).
- **Otros consumidores del reporte** (sin impacto, solo se consume): `abm/abm_config_cuotas_periodicas`,
  `abm/consultageneralcliente`, `abm/ConsultaMostradorServiciosSociales`, `abm/ficha_visaciones`,
  `abm/infoparcelas`.
- **Precondición**: el formulario tiene que estar tomado en esta instancia para que la escritura del
  evento llegue a la BD.
