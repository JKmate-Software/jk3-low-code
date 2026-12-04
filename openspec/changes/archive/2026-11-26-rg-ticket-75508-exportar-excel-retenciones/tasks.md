## 1. Estructura del formulario (tools MCP)

- [x] 1.1 `crear_control` en `abm/config_listado_retenciones` (111741409): BUTTON (tipo 25), `ID: btnListar`,
  título `<i class="fas fa-list"></i> Listar`, `RESPONSIVE: col-md-2`, en la raíz (padre 0, como
  `btnImprimir`/`btnExportar`). Creado: `COD_PROCESO_SISTEMA_CONTROL` 1117412565
- [x] 1.2 Reordenar con `modificar_control` + `ORDEN` (el skill `move_control.md` desaconseja
  `mover_control` para reordenar): la plataforma renumeró los hermanos de la raíz, así que quedan
  TABCONTAINER 2, `btnListar` 3, `btnImprimir` 4, `btnExportar` 5
- [x] 1.3 `modificar_control` de `DATOS_EXP` (111746701): título "Retenciones" (el ID no cambia)
- [x] 1.4 `modificar_columna_grilla` de `GRILLA_DATOS_EXPORTAR` (111746703), campo `RETENCION_GANANCIA`:
  título "Retención"
- [x] 1.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html`:
  `btnListar` con su `COD_PROCESO_SISTEMA_CONTROL`, el orden de los botones, `id="TAB_DATOS_EXP"` intacto
  y los títulos nuevos

## 2. Lógica compartida (`eventos/111741409-FORM_SCRIPTS.js`)

- [x] 2.1 Agregar `validarFiltrosRetenciones()`, `consultarRetenciones(alObtener)` (`wsListRetenciones`
  con `EXPORTAR: 0`, `BSAlert` para `RESULTADO == 0`, para el resultado vacío y para el error de
  llamada), `prepararFilasRetenciones(resultados)` y `exportarRetencionesExcel(resultados)` según
  design.md (decisiones 1 y 2), conservando la inicialización de fechas existente
- [x] 2.2 Releer en frío el archivo completo contra el original (que no falte la inicialización de
  `fechaDesde`/`fechaHasta`)

## 3. Eventos de los botones

- [x] 3.1 `crear_evento_control` `click` de `btnListar` (verificar antes que `click` figura en
  `relaciones_controles` del tipo 25 en `skills/esquema-eventos.json`): validar filtros y luego consultar,
  con `$("#TAB_DATOS_EXP").click()` y `FuncionesGrillas.llenarGrilla("GRILLA_DATOS_EXPORTAR",
  prepararFilasRetenciones(resultados))`
- [x] 3.2 Reescribir `eventos/111741409-111746597-BTNEXPORTAR_CLICK.js` completo: validar, consultar y
  `exportarRetencionesExcel(resultados)`, sin tocar la grilla; el código anterior queda comentado con
  fecha. Releer en frío
- [x] 3.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en `form.html` que los dos
  eventos y las funciones de `FORM_SCRIPTS` quedaron compilados

## 4. Verificación funcional (datos de DESARROLLO)

- [x] 4.1 Listar del 01/01/2025 al 31/01/2025, Gananciales, "A favor del Contribuyente": la pestaña
  "Retenciones" muestra OMNI S.A. (1073741848, R-0005-00000002, 29/01/2025, 1.155.000 / 1.049.901 /
  100.000)
- [x] 4.2 Exportar con los mismos filtros, sin haber listado: se descarga
  `retenciones_<impuesto>_20250101_20250131.xlsx` con esa fila, fecha como fecha, importes numéricos,
  comprobante sin espacios, columna "Retención", y la grilla no cambia
- [x] 4.3 IVA + "A favor del Contribuyente" (Listar y Exportar): aparece "No hay retenciones para los
  filtros seleccionados." (ya no "Esta configuración no genera archivo para exportar" ni la fila vacía)
- [x] 4.4 Sin impuesto o sin cómputo: el `BSAlert` del filtro faltante, sin llamar al webservice
- [x] 4.5 "Imprimir" sigue generando el reporte igual que antes

Resultado (2026-11-26, DESARROLLO, script Playwright descartable con los helpers del proyecto): 4.1 grilla con
la fila de OMNI S.A. y pestaña "Retenciones" activa; 4.2 `retenciones_gananciales_20250101_20250131.xlsx`, hoja
"Retenciones", fecha 29/01/2025 como número de serie con formato `dd/mm/yyyy`, importes numéricos, grilla sin
cambios (la primera corrida mostró 28/01/2025 por la zona horaria; se corrigió con `serialExcel`); 4.3 y 4.4 con
los `BSAlert` esperados, sin descarga ni llamadas al webservice en 4.4; 4.5 abre
`/stimulsoft/previsualizar?_nombreReporte_=reporteConfigListadoRetenciones` sin errores. Sin errores de JS
propios; hay 3 recursos 404 al cargar la página, ajenos al formulario.

## Testing automatizado (Playwright)

- `abm/config_listado_retenciones` (111741409) ya está en `playwright/formularios.json`: lo cubre el smoke
  genérico (`playwright/specs/_smoke.spec.js`), sin spec nuevo. Correr
  `npm test -- -g "config_listado_retenciones"`. Corrido 2026-11-26 en DESARROLLO: 1 passed.

## Testing con Claude in Chrome

- No se usó: la extensión de Chrome no estaba conectada. Lo cubrió el script Playwright descartable del
  grupo 4 (errores de consola, `typeof XLSX`, descarga y contenido del `.xlsx`), borrado al terminar.

## Verificación manual

- Abrir el `.xlsx` descargado en Excel y confirmar que la fecha se ordena como fecha y los importes
  suman (el contenido de la celda no es inspeccionable desde el navegador). Requiere confirmación del
  desarrollador, con captura o descripción de lo visto.
- Confirmado 2026-11-26: la cliente (Rosita, PARQUE DEL DESCANSO) validó que el ticket 75508 quedó
  resuelto.
