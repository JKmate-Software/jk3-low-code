# Design

## Context

- `abm/catalogos_articulos` (111741531) tiene un solo control activo: `btnExportarExcel` (111748988, botón 25).
  Su click llama al webservice `PROC_DATOS_ARTICULOS` (111741267, `SELECT * FROM PROC_DATOS_ARTICULOS`, sin
  parámetros) y arma el Excel con `XLSX` (`generateAsExcel` en `FORM_SCRIPTS`), con `alert` en el error.
- `btnImprimir` (111748987) no está en `form.json`; queda su `.js` huérfano. Fuera de alcance (decisión del
  desarrollador).
- El reporte `reporteCatalogoArticulos` (11174144) usa el mismo webservice como dataset.
- Firebird 3.0.10: admite `DEFAULT` en parámetros de entrada de procedures.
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

### D1 — Parámetros opcionales con `DEFAULT NULL` en el mismo SP
`P_COD_AGRUPACION INTEGER = NULL`, `P_COD_SUBGRUPO INTEGER = NULL`. Quien ejecute `SELECT * FROM
PROC_DATOS_ARTICULOS` sin paréntesis sigue funcionando. Se descartó crear un SP nuevo (`PROC_LIST_...`): la tarea
pide ajustar este SP y el reporte debe ver los mismos datos que el Excel. Los filtros se aplican sobre
`S.COD_AGRUPACION` y `A.COD_SUBGRUPO`, en cada uno de los cuatro bloques.

### D2 — Sin `RESULTADO`/`MENSAJE_ERROR`
Apartamiento de `firebird-conventions`, con el mismo criterio que `PROC_LIST_AFECTACION_CUENTAS`: no hay nada que
validar (filtros opcionales; un código inexistente da cero filas) y `WebapiJKMT.exportar` exportaría las dos
columnas técnicas en cada fila del Excel; además el reporte las vería.

### D3 — `TIPOS_IMPUESTO` concatenado, vía `PRV_GET_TIPOS_IMP_ARTICULO`
Decisión del desarrollador: una columna, una fila por artículo. Firebird 3 no admite referencias externas en
tablas derivadas (no hay `LATERAL`) ni garantiza el orden de `LIST()`, así que se arma en un privado no
selectable con un `FOR SELECT ... ORDER BY COD_TIPO_ALICUOTA` y se llama con `EXECUTE PROCEDURE` en el `DO` de
cada bloque. Formato `<TIPOS_ALICUOTAS.NOMBRE>: <ALICUOTAS.DESCRIPCION de venta>`, separador ` / `; el nombre
del tipo nulo cae a `Tipo <cod>`. En DESARROLLO sale p. ej. `IVA  16%: IVA 16%` (nombre del tipo y de la
alícuota coinciden); se deja así porque son datos distintos (tipo vs. alícuota) y pueden diferir.

### D4 — Jerarquía de cuentas por `LEFT JOIN`
`COD_CUENTA_*` pasan a `CUENTAS.JERARQUIA_DESCRIPCION` (VARCHAR(102), entra en las VARCHAR(150) actuales). Las 14
subconsultas por bloque se reemplazan por `LEFT JOIN CUENTAS`/`TIPOS_CUENTAS` (mismo resultado, menos lecturas).
Se mantiene el nombre de columna para no romper al reporte ni a otros consumidores.

### D5 — Columnas nuevas al final
`CONDICION_IMPUESTO_VENTA` (con `TRIM`: en la base hay `'Exento '` con espacio) y `TIPOS_IMPUESTO` van al final
de `RETURNS`. Agregar al final es riesgo BAJO para consumidores que leen por nombre.

### D6 — Webservice `PROC_DATOS_ARTICULOS` con parámetros
`modificar_webservice` (111741267): SSQL `SELECT * FROM PROC_DATOS_ARTICULOS(@P_COD_AGRUPACION,
@P_COD_SUBGRUPO)`, y `agregar_parametro_webservice` para ambos (`Integer`). Verificar luego con
`consultar_parametros_webservice` que los nombres registrados coinciden (gotcha de la convención JS). Mismo nombre
de webservice: el reporte y `exportar` (que re-ejecuta por nombre) toman el cambio sin tocar nada más.

### D7 — Combos SELECT AJAX en cascada
Dos controles `COD_TIPO_CONTROL` 17 (CTRL-01) con `RESPONSIVE` `col-md-4`, antes del botón: `selAgrupacion`
(`DATASET` `PROC_GET_AGRUPACIONES`) y `selSubgrupo` (`DATASET` `PROC_GET_SUBGRUPO_X_AGRUPACION`, deshabilitado
hasta elegir agrupación). La cascada sigue `skills/api/api-selectores.md`: en `onSelectItem` de la agrupación,
`clean()` del subgrupo, `filtros = { COD_AGRUPACION_ENTRA: value }` y `enabled()`/`disabled()`. El handler va en
una función de `FORM_SCRIPTS`; se engancha con `crear_evento_control` (`onSelectItem`, si figura para el tipo 17
en `relaciones_controles` de `esquema-eventos.json`) o, si no, asignando `SelectJKMT().onSelectItem` desde una
función de inicialización. Valor del subgrupo: la columna `COD_AGRUPACION` del dataset (es el `COD_SUBGRUPO`).

### D8 — Exportación
`BTNEXPORTAREXCEL_CLICK` solo llama `exportarCatalogo()` (en `FORM_SCRIPTS`):
- Controla `typeof WebapiJKMT.exportar === 'function'`; si no, `BSAlert` y sale.
- Arma un objeto nuevo con `P_COD_AGRUPACION`/`P_COD_SUBGRUPO` solo si tienen valor (nulos omitidos).
- `WebapiJKMT.exportar('PROC_DATOS_ARTICULOS', params, { _nombreArchivo_: 'Catalogo Articulos' }, ok, error)`;
  `error` muestra `BSAlert` con el detalle.
- `generateAsExcel` queda comentado con fecha (no se borra código).

## Risks / Trade-offs

- [El reporte `reporteCatalogoArticulos` recibe dos parámetros nuevos sin valor] → el SP con `DEFAULT NULL`
  devuelve todo; verificar abriéndolo con la vista previa de reporte tras aplicar.
- [Las cuentas cambian de contenido (jerarquía) también en el reporte] → es lo pedido; queda en Impact.
- [`abm/ordenescompra` figura como consumidor] → probable falso positivo de `CONTAINING` por
  `PROC_DATOS_ARTICULOS_RET`; se verifica en tasks y, si de verdad usa este webservice sin parámetros, sigue
  funcionando por D1.
- [`WebapiJKMT.exportar` no publicado en el runtime de DESARROLLO (V4 del change de afectación)] → control de
  `typeof` con `BSAlert`; la prueba end-to-end del Excel depende de esa publicación.
- [Rendimiento: ~39.000 artículos, una llamada al privado por fila] → consulta indexada por PK de
  `ARTICULOS_TIPOS_ALICUOTAS`; medir el tiempo sin filtros al probar.

## Migration Plan

1. Extraer rollback de `PROC_DATOS_ARTICULOS`. 2. Aplicar `01-` y `02-` (con confirmación, `jkmate-apply`).
3. Webservice y formulario. Rollback: aplicar `rollback/PROC_DATOS_ARTICULOS-rollback.sql`, restaurar el SSQL
del webservice sin parámetros y `DROP PROCEDURE PRV_GET_TIPOS_IMP_ARTICULO`.
