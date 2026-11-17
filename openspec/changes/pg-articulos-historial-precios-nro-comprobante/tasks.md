# Tasks

## 1. Stored procedure

- [ ] 1.1 Extraer el DDL actual de `PROC_GET_HISTORIAL_COMPRAS_ART` con `extract_ddl` (`jk3-FuturoDesarrollo`) a `db-scripts/articulos/rollback/PROC_GET_HISTORIAL_COMPRAS_ART-rollback.sql` (con `SET TERM`), y verificar que el archivo coincide con el DDL vigente (sin `NRO_COMPROBANTE`, filtro `D.COD_ARTICULO = COD_ARTICULO`)
- [ ] 1.2 Aplicar `db-scripts/articulos/pendientes/PROC_GET_HISTORIAL_COMPRAS_ART.sql` en DESARROLLO (flujo de confirmación de `jkmate-apply`) y verificar con `firebird-desarrollo`: `SELECT COUNT(*) FROM PROC_GET_HISTORIAL_COMPRAS_ART('XXNOEXISTEXX', NULL)` → 0; `SELECT * FROM PROC_GET_HISTORIAL_COMPRAS_ART('INSER23', NULL)` → 10 filas con `NRO_COMPROBANTE` informado, todas de `INSER23` (contrastar contra `DET_COMPROBANTES_PROVEEDORES`); con `FECHA_DESDE` informada solo filas con `FECHA` >= esa fecha

## 2. Grilla selgrid_historial

- [ ] 2.1 `agregar_columna_grilla` en la grilla `100012995` (`selgrid_historial`): `CAMPO` `NRO_COMPROBANTE`, `TITULO` "Nro. Comprobante", tipo TEXT (`COD_TIPO_CONTROL` 1), `POSICION` 2, `EDITABLE` 0, `OCULTA` 0, `RESPONSIVE` `col-md-3`
- [ ] 2.2 `modificar_columna_grilla`: `CONTROL_GRID_100012995_2` (Fecha compra) a `POSICION` 3 y `CONTROL_GRID_100012995_3` (Precio compra $) a `POSICION` 4

## 3. Eventos

- [ ] 3.1 En `eventos/1111111731-FORM_SCRIPTS.js` agregar `cargarHistorialPreciosCompras()`: `WebserviceJKMT.Ejecutar('getHistorialComprasArt', { COD_ARTICULO: prefijo_codigo + COD_ARTICULO }, ...)` (sin `FECHA_DESDE`), loop con `let`, formateo de `FECHA`/`PRECIO` como hoy, `FuncionesGrillas.llenarGrilla('selgrid_historial', ...)`, ocultar columna 0 y `BSAlert` en el callback de error (sin datos es válido: artículo sin compras, comentarlo). Escribir el archivo completo y releerlo en frío contra el original
- [ ] 3.2 En `eventos/1111111731-FORM_ONLOADRECORD.js`: comentar (con fecha) el bloque `getHistorialComprasArt` dentro de `estado == "3"`; invocar `cargarHistorialPreciosCompras()` cuando `ABMForm.estado` es "1" o "3", y `FuncionesGrillas.limpiarGrilla('selgrid_historial')` cuando es "2". Escribir el archivo completo y releerlo en frío contra el original (el resto del evento sin cambios)

## 4. Compilación y verificación

- [ ] 4.1 `compilar_y_previsualizar` del formulario `1111111731` con `exitoso: true`; en lectura fresca, verificar en `form.json` la columna `NRO_COMPROBANTE` de `100012995` con `POSICION` 2 y Fecha/Precio en 3/4, y en `form.html` que `GRID_COLUMNAS_100012995` incluye `NRO_COMPROBANTE` en ese orden
- [ ] 4.2 Testing automatizado (Playwright): `abm/articulos` (`1111111731`) ya está en `playwright/formularios.json`, el smoke genérico lo cubre; correr `npm test -- -g "articulos"` y verificar que pasa
- [ ] 4.3 Verificación manual (confirmación del desarrollador, preferentemente con captura): navegar un artículo con compras (p. ej. `INSER23`) sin entrar en edición → "Historial Precios Compras" muestra Proveedor / Nro. Comprobante / Fecha compra / Precio compra $; entrar en edición → mismas filas; pasar a alta → grilla vacía; navegar un artículo sin compras → grilla vacía sin error

## Workflow follow-up

- Archivar el change con `jkmate-archive` una vez verificado.
