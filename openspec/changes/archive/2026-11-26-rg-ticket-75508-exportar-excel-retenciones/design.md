## Context

- `BTNEXPORTAR_CLICK` valida los filtros, llama `wsListRetenciones` (`PROC_LIST_RETENCIONES`, DATASET_SQL)
  con `EXPORTAR = 1`, activa la pestaña (`#TAB_DATOS_EXP`) y llena `GRILLA_DATOS_EXPORTAR` (SELGRID). No
  descarga nada, ignora `RESULTADO`/`MENSAJE_ERROR` y usa `alert` en el callback de error.
- `BTNIMPRIMIR_CLICK` repite las mismas validaciones y arma los parámetros del reporte Stimulsoft.
- `FORM_SCRIPTS` hoy solo inicializa las fechas al mes actual.
- `PROC_LIST_RETENCIONES` pone `RESULTADO = 1` en las filas válidas y devuelve una sola fila con
  `RESULTADO = 0` y `MENSAJE_ERROR` ante una configuración inválida. Con `EXPORTAR = 1` rechaza IVA/IIBB
  "A favor del Contribuyente" (comprobado en DESARROLLO: IVA 1/3, enero 2025 →
  "Esta configuración no genera archivo para exportar"). Con `EXPORTAR = 0` solo cambia `LINEA` (vacía).
- `NRO_COMPROBANTE_RET`/`NRO_COMPROBANTE_PAGO` son `CHAR(15)` y llegan con espacios de relleno; `FECHA`
  llega en ISO.
- `XLSX` (SheetJS) ya está disponible en la plataforma: lo usan `api/cFuncionesGrillas.js`
  (`exportExcel`), `cWebapiJKMT.js` y formularios como `111741696-reporte_proveedores` sin cargarlo en su
  HTML.

## Goals / Non-Goals

**Goals:**
- Separar "ver en pantalla" (Listar) de "bajar Excel" (Exportar) con una sola lógica de validación y
  consulta.
- Que ninguna configuración falle en silencio.

**Non-Goals:**
- Generar el archivo de texto de importación fiscal (`LINEA`) para AFIP/ARCA o DGR.
- Cambiar `PROC_LIST_RETENCIONES`, `wsListRetenciones` o el reporte de "Imprimir".
- Refactorizar `BTNIMPRIMIR_CLICK` para usar las funciones nuevas (queda igual, para no tocar el
  reporte).

## Decisions

1. **Funciones compartidas en `FORM_SCRIPTS`** (convención JK3: funciones en SCRIPT, eventos cortos):
   - `validarFiltrosRetenciones()`: devuelve `true`/`false` y muestra el `BSAlert` del filtro faltante,
     con los mismos textos de hoy.
   - `consultarRetenciones(alObtener)`: llama `wsListRetenciones` con `EXPORTAR: 0` y fechas
     `moment(..., "DD/MM/YYYY").format("YYYY-MM-DD")`. Si hay una fila con `RESULTADO == 0` →
     `BSAlert(MENSAJE_ERROR)`; si el array está vacío → `BSAlert("No hay retenciones para los filtros
     seleccionados.")`; si no, `alObtener(resultados)`. Callback de error → `BSAlert(error)`.
   - `prepararFilasRetenciones(resultados)`: recorta espacios de textos y formatea `FECHA` a
     `DD/MM/YYYY` controlando el vacío. Excepción de EVT-03: la grilla es de solo lectura y no devuelve
     valores.
   - `exportarRetencionesExcel(resultados)`: arma el array con las 10 columnas y sus títulos, en el
     orden de la grilla. `FECHA` va como número de serie de Excel del día (`serialExcel`, calculado en
     UTC) con formato de celda `dd/mm/yyyy`, para que Excel ordene y filtre por fecha. Un `Date` local
     (`cellDates`) se descartó: SheetJS lo pasa a UTC y en GMT-3 corre la fecha un día (29/01 -> 28/01). Los importes van como
     `Number`. Usa `XLSX.utils.json_to_sheet` + `book_append_sheet(..., "Retenciones")` + `XLSX.writeFile`.
   - Alternativa descartada: `exportExcel("GRILLA_DATOS_EXPORTAR")` de `cFuncionesGrillas.js`. Depende de
     la versión de la API instalada en cada cliente, lee la DataTable (que se inicializa de forma
     asíncrona) y obligaría a listar antes de exportar.
2. **Nombre del archivo**: `retenciones_<impuesto>_<desde>_<hasta>.xlsx`. `<impuesto>` es el texto de
   `#selImpuesto_JKSEARCH` en minúsculas, sin tildes y con `_` en lugar de espacios o símbolos (si
   queda vacío, el código `TIPO_IMPUESTO`); las fechas van en `YYYYMMDD`.
3. **`EXPORTAR = 0` en los dos botones**: el Excel no usa `LINEA`, y el 1 solo agrega el bloqueo de
   IVA/IIBB contribuyente.
4. **`btnListar`**: `crear_control` tipo 25 (BUTTON), título `<i class="fas fa-list"></i> Listar`,
   `RESPONSIVE: col-md-2`, mismo padre que `btnImprimir`/`btnExportar`, `ORDEN` anterior a `btnImprimir`
   (4); si hace falta, se corre con `mover_control`. Su `click` (en `relaciones_controles` del tipo 25,
   como los existentes) llama `validarFiltrosRetenciones()` y luego `consultarRetenciones`, que hace
   `$("#TAB_DATOS_EXP").click()` y `FuncionesGrillas.llenarGrilla("GRILLA_DATOS_EXPORTAR",
   prepararFilasRetenciones(resultados))`.
5. **`BTNEXPORTAR_CLICK`** se reescribe completo: valida, consulta y llama
   `exportarRetencionesExcel`. No toca la grilla ni la pestaña. El código anterior queda comentado con
   fecha (convención: no borrar código).
6. **Rótulos**: `modificar_control` sobre `DATOS_EXP` (111746701) → "Retenciones";
   `modificar_columna_grilla` sobre `RETENCION_GANANCIA` de `GRILLA_DATOS_EXPORTAR` (111746703) →
   "Retención". Los ID y CAMPO no cambian.

## Risks / Trade-offs

- **Usuarios acostumbrados a "Exportar" para ver la grilla** → ahora baja un archivo. Mitigación: el
  botón "Listar" queda al lado y el mensaje de cierre al cliente lo explica.
- **`XLSX` no cargado en algún cliente** → la descarga fallaría con `XLSX is not defined`. Mitigación:
  verificar en la vista previa; si no estuviera, se avisa (no se carga desde un CDN).
- **El ID de la pestaña `#TAB_DATOS_EXP`** depende del ID del control `DATOS_EXP`: como solo cambia el
  título, el selector sigue igual. Se verifica en `form.html` tras compilar.
- **El "Exportación sin cambios" de la spec del impreso** suponía un archivo `LINEA` que nunca se
  descargó: se reescribe ese escenario (delta MODIFIED) para que diga que el Excel trae las mismas
  retenciones que el impreso.
