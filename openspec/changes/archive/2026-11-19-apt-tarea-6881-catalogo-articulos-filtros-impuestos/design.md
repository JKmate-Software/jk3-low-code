# Design

## Context

- `abm/catalogos_articulos` (111741531) tiene un solo control activo: `btnExportarExcel` (111748988, botón 25).
  Su click llama al webservice `PROC_DATOS_ARTICULOS` (111741267, `SELECT * FROM PROC_DATOS_ARTICULOS`, sin
  parámetros) y arma el Excel con `XLSX` (`generateAsExcel` en `FORM_SCRIPTS`), con `alert` en el error.
- `btnImprimir` (111748987) no está en `form.json`; queda su `.js` huérfano. Fuera de alcance (decisión del
  desarrollador).
- El reporte `reporteCatalogoArticulos` (11174144) usa el mismo webservice como dataset.
- El backend completa con null los parámetros de un webservice que no se informan.
- Ningún SP, trigger ni vista depende de `PROC_DATOS_ARTICULOS` (`RDB$DEPENDENCIES` vacío). El reporte
  `reporteCatalogoArticulos` está vacío.
- `PARCELA.COD_ARTICULO` está indexada; en DESARROLLO 29.833 de ~39.000 artículos figuran en `PARCELA`.
- Para los combos ya existen `PROC_GET_AGRUPACIONES` (`COD_AGRUPACION`, `DESCRIPCION`, ...) y
  `PROC_GET_SUBGRUPO_X_AGRUPACION(COD_AGRUPACION_ENTRA)` (devuelve el código del subgrupo en una columna llamada
  `COD_AGRUPACION`, y `DESCRIPCION` con prefijo).
- Precedente de `WebapiJKMT.exportar`: `amo-consulta-afectacion-cuentas-contables` (design D7): re-ejecuta el
  webservice en el servidor (`Export/GenerarExcel`) y exporta todas las columnas de salida; sin `callbackError`
  cae en `armarExcel` sin `this.` y falla.

## Goals / Non-Goals

**Goals:** filtros, impuestos de venta, jerarquía de cuentas y exportación por convención (ver specs).

**Non-Goals:** botón Imprimir o cambios al layout del reporte Stimulsoft; reordenar o renombrar columnas
existentes; unificar los cuatro bloques del SP en una sola consulta.

## Decisions

### D1 — Parámetros nuevos en el mismo SP, sin `DEFAULT`
`P_COD_AGRUPACION INTEGER`, `P_COD_SUBGRUPO INTEGER`, `P_OMITIR_PARCELAS SMALLINT`; nulo = sin filtro. Sin
`DEFAULT` (decisión del desarrollador): las llamadas pasan por el webservice y el backend completa con null lo que
no se informa; no hay consumidores por SQL directo. Se descartó crear un SP nuevo (`PROC_LIST_...`): la tarea pide
ajustar este SP. Los filtros se aplican sobre `S.COD_AGRUPACION` y `A.COD_SUBGRUPO`, en los cuatro bloques.

### D2 — Sin `RESULTADO`/`MENSAJE_ERROR`
Apartamiento de `firebird-conventions`, con el mismo criterio que `PROC_LIST_AFECTACION_CUENTAS`: no hay nada que
validar (filtros opcionales; un código inexistente da cero filas) y `WebapiJKMT.exportar` exportaría las dos
columnas técnicas en cada fila del Excel; además el reporte las vería.

### D3 — `IMPUESTOS_COMPRAS` / `IMPUESTOS_VENTAS` concatenados, vía `PRV_GET_TIPOS_IMP_ARTICULO`
Decisión del desarrollador: una columna, una fila por artículo. Firebird 3 no admite referencias externas en
tablas derivadas (no hay `LATERAL`) ni garantiza el orden de `LIST()`, así que se arma en un privado no
selectable con un `FOR SELECT ... ORDER BY COD_TIPO_ALICUOTA` y se llama con `EXECUTE PROCEDURE` en el `DO` de
cada bloque. Se muestra solo `ALICUOTAS.DESCRIPCION` de venta, separador ` / `; si el tipo no tiene alícuota de
venta cae al nombre del tipo y, si tampoco lo tiene, a `Tipo <cod>`. Revisión 2026-11-19 (pedido del
desarrollador al ver el Excel): el formato anterior `<TIPOS_ALICUOTAS.NOMBRE>: <alícuota>` se veía duplicado
(`IVA  16%: IVA 16%`), porque casi siempre coinciden. La columna de salida se llama `IMPUESTOS` (antes
`TIPOS_IMPUESTO`); el privado conserva su firma. Scripts: `pendientes/03-prv-get-tipos-imp-articulo.sql` y
`pendientes/04-proc-datos-articulos-impuestos.sql`.
Segunda revisión 2026-11-19 (datos que pide el contador, los mismos que muestra el ABM de artículos: Condición
Venta, Compra y Venta): el privado devuelve dos salidas, `IMPUESTOS_COMPRAS` (`COD_ALICUOTA_COMPRA`) e
`IMPUESTOS_VENTAS` (`COD_ALICUOTA_VENTA`), con el mismo criterio de respaldo (nombre del tipo, `Tipo <cod>`) y el
mismo orden en las dos. En `PROC_DATOS_ARTICULOS`, `IMPUESTOS` se reemplaza por esas dos columnas y
`CONDICION_IMPUESTO_VENTA` pasa a llamarse `CONDICION_IMPUESTO` (mismo dato). Scripts:
`pendientes/05-prv-get-tipos-imp-articulo-compra-venta.sql` y `pendientes/06-proc-datos-articulos-compra-venta.sql`,
uno detrás del otro (entre los dos, `PROC_DATOS_ARTICULOS` queda inválido).

### D4 — Jerarquía de cuentas por `LEFT JOIN`
`COD_CUENTA_*` pasan a `CUENTAS.JERARQUIA_DESCRIPCION` (VARCHAR(102), entra en las VARCHAR(150) actuales). Las 14
subconsultas por bloque se reemplazan por `LEFT JOIN CUENTAS`/`TIPOS_CUENTAS` (mismo resultado, menos lecturas).
Se mantiene el nombre de columna para no romper al reporte ni a otros consumidores.

### D5 — Columnas nuevas al final
`CONDICION_IMPUESTO` (con `TRIM`: en la base hay `'Exento '` con espacio), `IMPUESTOS_COMPRAS` e `IMPUESTOS_VENTAS` van al final
de `RETURNS`. Agregar al final es riesgo BAJO para consumidores que leen por nombre.

### D6 — Webservice `PROC_DATOS_ARTICULOS` con parámetros
`modificar_webservice` (111741267): SSQL `SELECT * FROM PROC_DATOS_ARTICULOS(@P_COD_AGRUPACION,
@P_COD_SUBGRUPO, @P_OMITIR_PARCELAS)`, y `agregar_parametro_webservice` para los tres (`Integer`, `Integer`,
`Smallint`). Verificar luego con
`consultar_parametros_webservice` que los nombres registrados coinciden (gotcha de la convención JS). Mismo nombre
de webservice: el reporte y `exportar` (que re-ejecuta por nombre) toman el cambio sin tocar nada más.

### D7 — Combos SELECT AJAX en cascada
Dos controles `COD_TIPO_CONTROL` 17 (CTRL-01) con `RESPONSIVE` `col-md-4`, antes del botón: `selAgrupacion`
(`DATASET` `PROC_GET_AGRUPACIONES`) y `selSubgrupo` (`DATASET` `PROC_GET_SUBGRUPO_X_AGRUPACION`, siempre
habilitado). La cascada sigue EVT-04 (`docs/convenciones/preferencias-formularios.md`), no el patrón de
`skills/api/api-selectores.md`: con ese patrón (`filtros` sobre `$("#selSubgrupo").SelectJKMT()` y
`enabled()`/`disabled()`) el subgrupo quedaba vacío. En `onSelectItem` de la agrupación, con valor:
`JKSelectInstances["selSubgrupo"].filtros = { COD_AGRUPACION_ENTRA: value }`; sin valor: `filtros = {}` y
`clean()`. Sin `autosearch()` (no se pidió) y sin deshabilitar el subgrupo. `inicializarFiltros()` usa la misma
instancia (`filtros = {}`, `clean()`). `selSubgrupo` lleva `CAMPO_FILTRO` = `COD_AGRUPACION_ENTRA`: sin esa
propiedad el servidor no pasa el filtro al `DATASET` y el subgrupo devuelve `[]` (era la causa real del bug). El handler va en
una función de `FORM_SCRIPTS`; se engancha con `crear_evento_control` (`onSelectItem`, si figura para el tipo 17
en `relaciones_controles` de `esquema-eventos.json`) o, si no, asignando `SelectJKMT().onSelectItem` desde una
función de inicialización. Valor del subgrupo: la columna `COD_AGRUPACION` del dataset (es el `COD_SUBGRUPO`).

### D8 — Exportación
`BTNEXPORTAREXCEL_CLICK` solo llama `exportarCatalogo()` (en `FORM_SCRIPTS`):
- Controla `typeof WebapiJKMT.exportar === 'function'`; si no, `BSAlert` y sale.
- Arma un objeto nuevo con `P_COD_AGRUPACION`/`P_COD_SUBGRUPO` solo si tienen valor y
  `P_OMITIR_PARCELAS: 1` solo si `chkOmitirParcelas` está marcado (nulos omitidos).
- `WebapiJKMT.exportar('PROC_DATOS_ARTICULOS', params, { _nombreArchivo_: 'Catalogo Articulos' }, ok, error)`;
  `error` muestra `BSAlert` con el detalle.
- `generateAsExcel` queda comentado con fecha (no se borra código).

### D9 — Checkbox "Omitir parcelas"
`chkOmitirParcelas`, INPUT CHECK (`COD_TIPO_CONTROL` 2), `RESPONSIVE` `col-md-4`, junto a los combos,
desmarcado al abrir (el listado completo es el comportamiento actual). Filtro en cada bloque:
`COALESCE(:P_OMITIR_PARCELAS, 0) = 0 OR NOT EXISTS (SELECT 1 FROM PARCELA P WHERE P.COD_ARTICULO =
A.COD_ARTICULO)`, que usa el índice de `PARCELA.COD_ARTICULO`. Un artículo con varias parcelas no se duplica
(es `NOT EXISTS`, no un join).

## Risks / Trade-offs

- [El reporte `reporteCatalogoArticulos` comparte el webservice] → está vacío; el backend le completa con null
  los parámetros nuevos. Sin verificación propia.
- [`abm/ordenescompra` figura como consumidor] → probable falso positivo de `CONTAINING` por
  `PROC_DATOS_ARTICULOS_RET`; se verifica en tasks y, si de verdad usa este webservice, el backend completa con
  null los parámetros nuevos.
- [Alguien ejecuta el SP por SQL directo sin parámetros] → falla (sin `DEFAULT`); hoy no hay ningún objeto de
  base que lo haga.
- [`WebapiJKMT.exportar` no publicado en el runtime de DESARROLLO (V4 del change de afectación)] → control de
  `typeof` con `BSAlert`; la prueba end-to-end del Excel depende de esa publicación.
- [Rendimiento: ~39.000 artículos, una llamada al privado por fila] → consulta indexada por PK de
  `ARTICULOS_TIPOS_ALICUOTAS`; medir el tiempo sin filtros al probar.

## Migration Plan

1. Extraer rollback de `PROC_DATOS_ARTICULOS`. 2. Aplicar `01-` y `02-` (con confirmación, `jkmate-apply`).
3. Webservice y formulario. Rollback: aplicar `rollback/PROC_DATOS_ARTICULOS-rollback.sql`, restaurar el SSQL
del webservice sin parámetros y `DROP PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO`.
