# Tasks

## 1. Stored procedure

- [x] 1.1 Extraer el DDL actual de `PROC_GET_HISTORIAL_COMPRAS_ART` con `extract_ddl` (`jk3-FuturoDesarrollo`) a `db-scripts/articulos/rollback/PROC_GET_HISTORIAL_COMPRAS_ART-rollback.sql` (con `SET TERM`), y verificar que el archivo coincide con el DDL vigente (sin `NRO_COMPROBANTE`, filtro `D.COD_ARTICULO = COD_ARTICULO`)
- [x] 1.2 Aplicar `db-scripts/articulos/pendientes/PROC_GET_HISTORIAL_COMPRAS_ART.sql` en DESARROLLO (flujo de confirmación de `jkmate-apply`) y verificar con `firebird-desarrollo`: `SELECT COUNT(*) FROM PROC_GET_HISTORIAL_COMPRAS_ART('XXNOEXISTEXX', NULL)` → 0; `SELECT * FROM PROC_GET_HISTORIAL_COMPRAS_ART('INSER23', NULL)` → 10 filas con `NRO_COMPROBANTE` informado, todas de `INSER23` (contrastar contra `DET_COMPROBANTES_PROVEEDORES`); con `FECHA_DESDE` informada solo filas con `FECHA` >= esa fecha

## 2. Grilla selgrid_historial

- [x] 2.1 `agregar_columna_grilla` en la grilla `100012995` (`selgrid_historial`): `CAMPO` `NRO_COMPROBANTE`, `TITULO` "Nro. Comprobante", tipo TEXT (`COD_TIPO_CONTROL` 1), `POSICION` 2, `EDITABLE` 0, `OCULTA` 0, `RESPONSIVE` `col-md-3`
- [x] 2.2 `modificar_columna_grilla`: `CONTROL_GRID_100012995_2` (Fecha compra) a `POSICION` 3 y `CONTROL_GRID_100012995_3` (Precio compra $) a `POSICION` 4

## 3. Eventos

- [x] 3.1 En `eventos/1111111731-FORM_SCRIPTS.js` agregar `cargarHistorialPreciosCompras()`: `WebserviceJKMT.Ejecutar('getHistorialComprasArt', { COD_ARTICULO: prefijo_codigo + COD_ARTICULO }, ...)` (sin `FECHA_DESDE`), loop con `let`, formateo de `FECHA`/`PRECIO` como hoy, `FuncionesGrillas.llenarGrilla('selgrid_historial', ...)`, ocultar columna 0 y `BSAlert` en el callback de error (sin datos es válido: artículo sin compras, comentarlo). Escribir el archivo completo y releerlo en frío contra el original
- [x] 3.2 En `eventos/1111111731-FORM_ONLOADRECORD.js`: comentar (con fecha) el bloque `getHistorialComprasArt` dentro de `estado == "3"`; invocar `cargarHistorialPreciosCompras()` cuando `ABMForm.estado` es "1" o "3", y `FuncionesGrillas.limpiarGrilla('selgrid_historial')` cuando es "2". Escribir el archivo completo y releerlo en frío contra el original (el resto del evento sin cambios)

- [x] 3.3 Precio compra $ con formato por clase (EVT-01 / GRID-02, agregado en la implementación a pedido del desarrollador): `modificar_columna_grilla` `CONTROL_GRID_100012995_3` con `CLASE` `jk_Numero`, y en `cargarHistorialPreciosCompras()` comentar el `formatearValor(PRECIO)`; compilar y verificar `"CLASE": "jk_Numero"` en `form.json` y `"CLASS":"jk_Numero"` en `GRID_COLUMNAS_100012995` de `form.html`

## 4. Compilación y verificación

- [x] 4.1 `compilar_y_previsualizar` del formulario `1111111731` con `exitoso: true`; en lectura fresca, verificar en `form.json` la columna `NRO_COMPROBANTE` de `100012995` con `POSICION` 2 y Fecha/Precio en 3/4, y en `form.html` que `GRID_COLUMNAS_100012995` incluye `NRO_COMPROBANTE` en ese orden
- [x] 4.2 Testing automatizado (Playwright): `abm/articulos` (`1111111731`) ya está en `playwright/formularios.json`, el smoke genérico lo cubre; correr `npm test -- -g "articulos"` y verificar que pasa
  - 2026-11-17: `node playwright/run-tests.js -g "1111111731-articulos" --project=DESARROLLO` falla con `pageerror: google is not defined` (Google Maps no cargado en `api/cMapJKMT.js`, de la plataforma). Es del entorno, no del change: `111741510-alta_costos_articulos` y `1118515003-asignar_modelos_articulos`, que no se tocaron, fallan igual. Por decisión del desarrollador se da por cubierta con la verificación manual (4.3); repetir el smoke cuando se corrija la carga de Google Maps.
- [x] 4.3 Verificación manual (confirmación del desarrollador, preferentemente con captura): navegar un artículo con compras (p. ej. `INSER23`) sin entrar en edición → "Historial Precios Compras" muestra Proveedor / Nro. Comprobante / Fecha compra / Precio compra $; entrar en edición → mismas filas; pasar a alta → grilla vacía; navegar un artículo sin compras → grilla vacía sin error
  - 2026-11-17: confirmado por el desarrollador ("verificado, todo ok"), con captura de `INSER23`: 10 filas MIMAX S.A con Nro. Comprobante (N-0011-00001698 ... 001-006-0087507), Fecha compra y Precio compra $ formateado (55.454,55 / 88.727,27), coincidentes con `PROC_GET_HISTORIAL_COMPRAS_ART('INSER23', NULL)`.

## Workflow follow-up

- Archivar el change con `jkmate-archive` una vez verificado.
