## 1. Respaldo y copia de trabajo

- [ ] 1.1 Con `obtener_json_reporte` (`codReporteWeb` 11174172) guardar el JSON vigente de DESARROLLO en
  `db-scripts/contrato_mantencion_perpetua_vu/rollback/contratoMantencionPerpetuaVU-rollback.json`.
  Compararlo (hash del contenido) contra `REPORTES_WEB.REPORTE` de `COD_REPORTE_WEB_COD` 1186 en
  `valles-unidos-test` (solo lectura). Verificar: archivo JSON válido con 5 `StiPage`; si difiere del
  cliente, parar y avisar al desarrollador antes de seguir.
- [ ] 1.2 Copiar el respaldo a
  `db-scripts/contrato_mantencion_perpetua_vu/trabajo/contratoMantencionPerpetuaVU-formato-carta.json`.
  Verificar que ambos archivos son idénticos y que el respaldo no se vuelve a tocar.

## 2. Transformación de la copia de trabajo

- [ ] 2.1 Página y márgenes: papel Carta (21,59 × 27,94), márgenes 3 / 2 / 2,5 / 2,5 (design, decisión
  4). Verificar en el JSON que todas las páginas tienen esos valores.
- [ ] 2.2 Reestructurar a una página que fluye (design, decisión 3): `ReportTitleBand` (logo `Image10`,
  `Text8`, `Text1`/`Text2`/`Text119`/`Text120`), banda de grilla de datos, cláusulas de las hojas 1-5 en
  bandas `CanGrow`/`CanBreak` en el mismo orden, banda de firmas con `KeepTogether`, `PageFooterBand`
  único (`Image5` + `Text3`). Verificar con un script que la lista de textos (`Text.Value`) del JSON
  nuevo es la misma que la del respaldo, en el mismo orden (salvo el pie, que queda una sola vez).
- [ ] 2.3 Fuentes, interlineado y alineación: `Arial;12;;` en cuerpo y grilla, `Arial;14;Bold;` en
  títulos, `LineSpacing` 1,5 en el cuerpo, `<div align="justify">` en todas las cláusulas (incluida
  `Text9`). Verificar con un script que ningún `StiText` (salvo el pie) queda con fuente sin familia ni
  con tamaño menor a 12.
- [ ] 2.4 Grilla de datos de la hoja 1 (titular, precio, forma de pago): filas a ~0,65 cm, anchos y
  primitivas reescalados a 16,59 cm, valores con `CanGrow`/`WordWrap` (design, decisión 5). Verificar
  que ningún componente excede el ancho útil (x + ancho ≤ 16,59).

## 3. Carga y validación en DESARROLLO

- [ ] 3.1 Subir la copia de trabajo con `modificar_json_reporte` (`codReporteWeb` 11174172). Verificar
  con un `SELECT` por `firebird-desarrollo` que hay una fila nueva en `REPORTES_WEB` con
  `COD_MODIFICACION` + 1 y el largo del JSON nuevo.
- [ ] 3.2 `abrir_vista_previa_reporte` de `contratoMantencionPerpetuaVU`; ajustar en el diseñador lo que
  haga falta de la grilla y volver a guardar la copia de trabajo con `obtener_json_reporte`. Verificar
  sin superposiciones ni componentes fuera de márgenes (pedir permiso antes de
  `capturar_vista_previa_reporte`).

## 4. Testing

Testing automatizado (Playwright): no aplica. El change no toca formularios (no hay entrada en
`playwright/formularios.json`); el smoke genérico no ejercita reportes.

Verificación manual (layout y PDF, no automatizable). DESARROLLO no tiene contratos de Mantención
Perpetua, así que la prueba con datos reales se hace en `valles-unidos-test` tras el pase. Cada ítem
requiere confirmación del desarrollador, preferentemente con captura:

- [ ] 4.1 PDF de un contrato de Mantención Perpetua Integral (tipo 113) y uno Simple (111): Carta,
  márgenes, Arial 12/14, interlineado 1,5, justificado (escenarios del spec).
- [ ] 4.2 Ninguna cláusula cortada ni superpuesta al pasar de página; firmas juntas en la misma hoja.
- [ ] 4.3 Comparar el texto del PDF nuevo con el generado con el respaldo para el mismo contrato:
  mismas cláusulas, datos y firmas, en el mismo orden.
- [ ] 4.4 Grilla con el contrato de domicilio/e-mail más largo disponible: sin desbordes.
