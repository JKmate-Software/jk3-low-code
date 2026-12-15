# Tasks

## 1. Formulario y webservice

- [ ] 1.1 Crear el formulario `abm/reporte_consumo_bodega` ("Reporte de Consumo de Bodega"), no ABM, con
  `jkmate-form-catalogo` (`crear_formulario`), módulo Stock y categoría Stock (design.md D1).
  Verificar que queda montado en `JK3-ADA/Forms/<codProceso>-reporte_consumo_bodega/` y anotar el `codProceso` acá.
- [ ] 1.2 Leer el `AGENTS.md` del formulario nuevo (catálogo de skills, esquema de controles y eventos) antes de
  tocar nada en él.
- [ ] 1.3 `crear_webservice_desde_procedure` con `PROC_LIST_STOCK_CONSUMOS`, linkeado al formulario. Verificar
  `reutilizado: false`, que figura en `dependencias/dependencias.json` y los nombres de parámetro en
  `PARAMS_METODOS_WEBSERV` (`P_ANIO`, `P_COD_DEPOSITO`, `P_COD_AGRUPACION`). Si difieren, anotarlos en design.md
  D4 antes del grupo 3.

## 2. Controles (tools MCP)

- [ ] 2.1 `crear_control` `txtAnio`: INPUT INT (24), título "Año", `RESPONSIVE: col-md-2`.
- [ ] 2.2 `crear_control` `selDeposito`: SELECT AJAX (17), título "Depósito", `RESPONSIVE: col-md-4`, `DATASET`
  sobre `PROC_GET_DEPOSITOS` (`COD_DEPOSITO` / `DESCRIPCION`), sin selección por defecto.
- [ ] 2.3 `crear_control` `selAgrupacion`: SELECT AJAX (17), título "Agrupación", `RESPONSIVE: col-md-4`, `DATASET`
  sobre `PROC_GET_AGRUPACIONES` (`COD_AGRUPACION` / `DESCRIPCION`), sin selección por defecto.
- [ ] 2.4 `crear_control` `btnDescargarExcel`: BUTTON (25), título
  `<i class="fas fa-file-excel"></i> Descargar Excel`, `RESPONSIVE: col-md-2`.
- [ ] 2.5 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html`: los cuatro
  controles con su tipo, `RESPONSIVE` y `DATASET`. Si `crear_control` dio "No se obtuvo ID", completar las
  propiedades con `modificar_control`.

## 3. Lógica y eventos

- [ ] 3.1 `crear_evento_formulario` `SCRIPT` con `obtenerFiltrosConsumo()`, `descargarConsumoBodega()` y
  `exportarConsumoExcel(resultados, anio)` según design.md D4: parámetros opcionales omitidos si están vacíos,
  `BSAlert` en los tres caminos de fallo, 39 columnas con encabezados en español, números con `Number(...)`.
  Releer en frío el `.js` generado.
- [ ] 3.2 `crear_evento_formulario` `onLoad`: `txtAnio` con el año en curso.
- [ ] 3.3 `crear_evento_control` `click` de `btnDescargarExcel` que llama `descargarConsumoBodega()`. Antes,
  verificar que `click` figura en `relaciones_controles` del tipo 25 en `skills/esquema-eventos.json`.
- [ ] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en `form.html` que el `SCRIPT`, el
  `onLoad` y el `click` quedaron compilados.

## 4. Verificación funcional (DESARROLLO)

- [ ] 4.1 Al abrir: `txtAnio` = año en curso, combos vacíos y con datos al desplegarlos.
- [ ] 4.2 Año vacío: aparece "Ingrese el año." y no se llama al webservice.
- [ ] 4.3 Solo año (año cerrado con movimientos): se descarga `consumo_bodega_<anio>.xlsx`, hoja "Consumo bodega",
  39 columnas, Bodega = "TODAS LAS BODEGAS". La cantidad de filas coincide con
  `SELECT COUNT(*) FROM PROC_LIST_STOCK_CONSUMOS(<anio>, NULL, NULL)`.
- [ ] 4.4 Con depósito y agrupación: la cantidad de filas coincide con el `SELECT COUNT(*)` con esos códigos, y
  Bodega = descripción del depósito.
- [ ] 4.5 Año 2030: aparece el `MENSAJE_ERROR` del SP ("El anio 2030 todavia no empieza.") y no se descarga nada.
- [ ] 4.6 Filtros sin datos (p. ej. una agrupación sin artículos): aparece "No hay datos de consumo para los filtros
  seleccionados." y no se descarga nada.

## Testing automatizado (Playwright)

- [ ] T.1 Agregar `abm/reporte_consumo_bodega` (con su `codProcesoSistema` y módulo) a `playwright/formularios.json`:
  lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`), sin spec puntual. Correr
  `npm test -- -g "reporte_consumo_bodega"` y registrar el resultado.

## Testing con Claude in Chrome

- Si la extensión está conectada: ejercitar el grupo 4 (descarga, `typeof XLSX`, consola sin errores propios). Si no,
  usar un script Playwright descartable con los helpers del proyecto, y borrarlo al terminar.

## Verificación manual

- Abrir el `.xlsx` en Excel y confirmar que los encabezados se leen bien y que las columnas numéricas suman (no son
  texto). Requiere confirmación del desarrollador, con captura o descripción de lo visto.

## Workflow follow-up

- Antes de publicar en Santa Rosa: confirmar que `PROC_LIST_STOCK_CONSUMOS` existe en esa base (`firebird-clientes`,
  solo lectura). Si falta, llevarlo con la migración del archive.
- Enviar el formulario al VCS con `jkmate-form-checkout` y archivar con `jkmate-archive`.
