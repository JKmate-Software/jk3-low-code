# Tasks

## 1. Base de datos

- [ ] 1.1 Extraer el estado actual de `PROC_DATOS_ARTICULOS` con `extract_ddl` (`jk3-TEPIC`) a
  `db-scripts/catalogos_articulos/rollback/PROC_DATOS_ARTICULOS-rollback.sql` (con `SET TERM`), y del webservice
  111741267 su SSQL actual (`SELECT * FROM PROC_DATOS_ARTICULOS`, sin parámetros) en el encabezado. Verificar
  que el archivo existe y contiene el `CREATE OR ALTER` sin parámetros de entrada.
- [ ] 1.2 Crear `PRV_GET_TIPOS_IMP_ARTICULO` con `db-scripts/catalogos_articulos/pendientes/01-prv-get-tipos-imp-articulo.sql`.
  Verificar con `EXECUTE PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO('5006')` (o `SELECT` sobre `RDB$PROCEDURES`) que
  existe y devuelve `IVA  16%: IVA 16%`.
- [ ] 1.3 Modificar `PROC_DATOS_ARTICULOS` con `db-scripts/catalogos_articulos/pendientes/02-proc-datos-articulos.sql`.
  Verificar: `SELECT COUNT(*) FROM PROC_DATOS_ARTICULOS` igual al conteo previo (anotarlo antes de aplicar);
  `PROC_DATOS_ARTICULOS(<agrupación>, NULL)` solo trae esa `AGRUPACION`; `(<agrupación>, <subgrupo>)` solo ese
  subgrupo; `COD_CUENTA_VENTA_1` = `JERARQUIA_DESCRIPCION`; `CONDICION_IMPUESTO_VENTA` sin espacios finales;
  medir el tiempo sin filtros.

## 2. Webservice y consumidores

- [ ] 2.1 `modificar_webservice` sobre `PROC_DATOS_ARTICULOS` (111741267): SSQL
  `SELECT * FROM PROC_DATOS_ARTICULOS(@P_COD_AGRUPACION, @P_COD_SUBGRUPO)`; `agregar_parametro_webservice`
  `P_COD_AGRUPACION` y `P_COD_SUBGRUPO` (`Integer`). Verificar con `consultar_parametros_webservice` que los
  nombres registrados son exactamente esos.
- [ ] 2.2 Verificar `abm/ordenescompra` (`CONTROL_FORM_111748358_CLICKBUSCAR`): confirmar si llama al webservice
  `PROC_DATOS_ARTICULOS` o solo a `PROC_DATOS_ARTICULOS_RET`. Si lo llama, comprobar que sin parámetros sigue
  devolviendo datos. Dejar el resultado anotado en esta task.
- [ ] 2.3 Abrir `reporteCatalogoArticulos` con `abrir_vista_previa_reporte` (o `capturar_vista_previa_reporte`) y
  verificar que sigue generando con todos los artículos y las cuentas con jerarquía.
- [ ] 2.4 Declarar en `dependencias/dependencias.json` el webservice `PROC_DATOS_ARTICULOS`
  (`linkear_webservice_formulario`), mostrando antes la tabla de dependencias y pidiendo ok.

## 3. Formulario

- [ ] 3.1 Confirmar en `skills/esquema-eventos.json` (`relaciones_controles`) qué eventos admite el tipo 17 y que
  `PROC_GET_AGRUPACIONES` / `PROC_GET_SUBGRUPO_X_AGRUPACION` sirven como `DATASET` de SELECT AJAX (formato del
  `DATASET` según `skills/add_control.md`).
- [ ] 3.2 `crear_control` `selAgrupacion` (tipo 17, título "Agrupación", `RESPONSIVE` `col-md-4`, `DATASET`
  `PROC_GET_AGRUPACIONES`) y `selSubgrupo` (tipo 17, título "Subgrupo", `RESPONSIVE` `col-md-4`, `DATASET`
  `PROC_GET_SUBGRUPO_X_AGRUPACION`); `mover_control` para que queden antes de `btnExportarExcel`.
- [ ] 3.3 En `eventos/111741531-FORM_SCRIPTS.js` (código completo, releído en frío contra el original): agregar
  `inicializarFiltros()`/handler de cascada (D7) y `exportarCatalogo()` (D8); comentar `generateAsExcel` con
  fecha. Enganchar la cascada con `crear_evento_control` `onSelectItem` en `selAgrupacion` si 3.1 lo admite; si
  no, desde un evento de carga del formulario creado con `crear_evento_formulario`.
- [ ] 3.4 Reescribir `eventos/111741531-111748988-BTNEXPORTAREXCEL_CLICK.js` para que solo llame
  `exportarCatalogo()`; releer en frío.
- [ ] 3.5 `compilar_y_previsualizar(111741531)` con `exitoso: true`; luego, en lectura fresca, buscar
  `selAgrupacion`, `selSubgrupo` y `btnExportarExcel` en `form.json` (tipo 17, `DATASET`, orden) y en
  `form.html` (renderizados como SELECT AJAX, no `hidden`).

## 4. Pruebas

- [ ] 4.1 Testing automatizado (Playwright): `catalogos_articulos` ya está en `playwright/formularios.json`, el
  smoke genérico lo cubre; correr `npm test -- -g "catalogos_articulos"` y verificar que pasa.
- [ ] 4.2 Testing con Claude in Chrome sobre el formulario en DESARROLLO: elegir agrupación → el subgrupo se
  limpia y solo ofrece los de esa agrupación; limpiar agrupación → subgrupo limpio; exportar con y sin filtros
  (Excel con `CONDICION_IMPUESTO_VENTA`, `TIPOS_IMPUESTO` y cuentas con jerarquía); si `WebapiJKMT.exportar` no
  está publicado, verificar el `BSAlert` de no disponible. Registrar lo visto.
- [ ] 4.3 Verificación manual (solo lo que no cubre lo anterior): abrir el Excel descargado y confirmar con el
  desarrollador, con captura, columnas y filtrado.

## Workflow follow-up

- Archivar con `jkmate-archive` (comentario de cierre en la tarea #6881 y migración de los DDL aplicados).
