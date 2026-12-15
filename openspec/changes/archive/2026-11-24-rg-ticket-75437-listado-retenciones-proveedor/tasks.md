## 1. Preparación

- [x] 1.1 Traer el JSON actual con `obtener_json_reporte(1117490)` y guardarlo como backup en el scratchpad
  (`reporteConfigListadoRetenciones-original.json`). Verificar que contiene `GroupHeaderBand1` (cond
  `{wsListRetenciones.CODIGO_PROVEEDOR}`), `Text18` y `Text8` con las medidas del design.
- [x] 1.2 Leer `skills/editar_json_reporte.md` de un formulario montado (p. ej.
  `JK3-ADA/Forms/1000010203-profesionales/skills/`) antes de editar. Verificación: confirmar que el flujo
  `obtener_json_reporte` → `modificar_json_reporte` → captura con permiso aplica a este caso.

## 2. Edición del JSON del reporte

- [x] 2.1 Cabecera de proveedor (`GroupHeaderBand1`): agregar `Proveedor: {wsListRetenciones.CODIGO_PROVEEDOR} -
  {wsListRetenciones.RAZON_SOCIAL}` y `CUIT: {wsListRetenciones.CUIT}` en una primera línea, bajar los títulos
  de columna a la segunda, quitar los títulos "Proveedor" (`Text3`) y "Cuit" (`Text4`) y aumentar la altura
  de la banda (design, decisión 1). Verificación: en el JSON editado, `GroupHeaderBand1` tiene los dos campos
  nuevos y ningún componente se superpone (comparar `ClientRectangle`).
- [x] 2.2 Detalle (`Data`): quitar `Text18` (`CODIGO_PROVEEDOR`) y `Text19` (`CUIT`) y reubicar `Text20`–`Text25`
  y sus títulos con las X y los anchos de la tabla del design (decisión 2). Verificación: títulos y campos de
  cada columna comparten X y ancho; Total P., Base y Retenido miden 2,8 cm.
- [x] 2.3 Pies: llevar `Text26`/`Text27`, `Text29`/`Text30` y `Text32`/`Text33` a la X y el ancho de Base y de
  Impuesto Retenido; cambiar `Text17` a "Total Regimen:" y `Text28` a "Total Proveedor:" (decisiones 2 y 4).
  Verificación: las expresiones `Sum(...)` quedan iguales; solo cambian posición, ancho y etiqueta.
- [x] 2.4 Título: ensanchar `Text8` (`{INFO_REPORTE.DESCRIPCION}`) a ≈ X 1.1, ancho 16.0, centrado (decisión 3).
  Verificación: queda dentro del recuadro (líneas verticales en X 1 y 17.2).
- [x] 2.5 Comparar el JSON editado con el backup (diff de componentes por `Name`): solo deben cambiar los
  componentes de 2.1–2.4. Después, `modificar_json_reporte(1117490, json)` y releer en frío con
  `obtener_json_reporte` para confirmar que quedó persistido.

## 3. Verificación

- [x] 3.1 Con permiso del desarrollador, `capturar_vista_previa_reporte` / `abrir_vista_previa_reporte` del reporte
  con los datos reales de DESARROLLO: impuesto Gananciales (2), cómputo "A favor del Contribuyente" (3),
  período 01/01/2025–31/01/2025 (única retención de la base, 29/01/2025). Verificación: se ve
  "Proveedor: <código> - <razón social>" y "CUIT: ..." en la cabecera, importes completos, título completo,
  "Total Regimen:" antes de "Total Proveedor:".
- [x] 3.2 Imprimir desde `abm/config_listado_retenciones` (`btnImprimir`) con la misma configuración y confirmar
  que el reporte abre sin errores; `btnExportar` sigue generando el mismo archivo (columna `LINEA` de
  `PROC_LIST_RETENCIONES`, que no cambia).

## Testing automatizado (Playwright)

- `abm/config_listado_retenciones` (111741409) ya está en `playwright/formularios.json`: lo cubre el smoke
  genérico (`playwright/specs/_smoke.spec.js`), sin spec nuevo. Correr `npm test -- -g "config_listado_retenciones"`
  (abre el formulario y responden sus controles; no valida el contenido del reporte).

## Verificación manual

- [x] M.1 Diseño del PDF (visual/layout, no automatizable): el desarrollador confirma con captura que el nombre
  del proveedor, los importes y el título se leen completos y sin superposiciones (tarea 3.1).
- [x] M.2 Casos que DESARROLLO no tiene (varios proveedores, un proveedor con dos regímenes, importes de cientos
  de millones): confirmar con la impresión en Flores al instalar la versión (01/11/2026–30/11/2026, impuesto 2,
  cómputo 3: incluye a PARQUE DEL DESCANSO S.A. con Base 36.931.775,75), con captura del desarrollador.
