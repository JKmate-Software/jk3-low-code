## Context

`abm/ingreso_reclamo` arma las cards de tipo/categoría/subcategoría de reclamo dinámicamente por
jQuery (`eventos/1002011566-FORM_SCRIPTS.js`), inyectándolas dentro de un único contenedor
`<div id="asistente" class="row">` que vive en el control HTMLBOX `100201423`
(`#listado_reclamos`). Cada card es un `<div class="col-md-4" style="margin-bottom: 30px;">` — 3
por fila (`col-md-4` × 3 = 12). Ver proposal.md para el detalle de ambos problemas.

## Goals / Non-Goals

**Goals:**
- Espaciado lateral y superior consistente entre cards sin romper el layout de 3 por fila.
- Que las cards de subcategoría muestren su ícono, igual que tipos y categorías.

**Non-Goals:**
- No se toca `PROC_GET_CAT_MENS_X_ORI_TIP` ni `PROC_GET_TIPO_CAT_MENSAJE_X_COD` (mismo gap de
  ícono, fuera de alcance a pedido explícito del desarrollador — ver proposal.md).
- No se rediseña el layout de las cards más allá del espaciado (tamaño, columnas por fila,
  tipografía quedan igual).
- No se toca el JS de armado de cada card (`crearListadoTiposReclamos`/
  `crearListadoCategoriasReclamos`/`crearListadoSubCategoriasReclamos`) — ya leen
  `resultados[i].ICONO`, alcanza con que el dato llegue.

## Decisions

### 1. Espaciado vía gutter de Bootstrap en el `<div class="row">`, no margen por card

Se cambia la clase del contenedor `#asistente` (control `100201423`) de `class="row"` a
`class="row g-3"` (o `gx-3 gy-4` si se necesita distinto espaciado horizontal/vertical) usando
`modificar_control` — nunca a mano en `form.html`, que es de solo lectura. Esto respeta la regla
del repo de resolver anchos/espaciado con clases Bootstrap (`RESPONSIVE`), no con estilos en línea
ni anchos fijos.

**Alternativa descartada**: agregar `margin-left`/`margin-right` inline a cada
`div.col-md-4` generado en el JS. Se descarta porque suma ancho extra a una columna que ya ocupa
33.33% del row — con 3 cards por fila, ese margen extra rompe la cuenta de 12 columnas y la
tercera card salta a la fila siguiente. El gutter de Bootstrap evita esto porque usa padding en las
columnas + margen negativo compensado en el `.row`, no margen directo en cada columna.

**Refinamiento post-verificación visual** (detectado al probar en un entorno con datos reales): el
gutter de Bootstrap (`g-3`) solo agrega espacio *entre* cards — por diseño, el margen negativo del
`.row` cancela el padding de la primera/última columna contra el borde del contenedor padre, así
que las cards de los costados quedaban pegadas al borde de la sección (visible porque tanto la
sección como cada card tienen borde azul). Como `#asistente` es un `.row` sin `.container`/
`.container-fluid` que le aporte ese padding exterior compensado, se le agregó padding lateral y
superior directo al propio `.row` (`px-3 pt-3`, además de `g-3`) — clase final:
`class="row g-3 px-3 pt-3"`. El padding del propio `.row` no lo cancela el margen negativo (son
cajas distintas del mismo elemento), así que sí deja separación real contra el borde exterior,
consistente con el gap entre cards.

### 2. Agregar `ICONO` al `RETURNS` de `PROC_GET_CAT_MEN_XORIXTIPXPADRE`, sin tocar su firma de entrada

Se agrega `C.ICONO` al `SELECT`/`INTO` y `ICONO VARCHAR(300)` al `RETURNS`, como `CREATE OR ALTER
PROCEDURE`. Mismo nombre, mismos parámetros de entrada — cambio puramente aditivo de columna de
salida. `VARCHAR(300)` porque así está tipada la columna en `CAT_MENSAJE` (no se introduce un tipo
nuevo). El proc conserva su prefijo `PROC_GET_` (consulta simple, `firebird-conventions`) y su
patrón de retorno actual vía `SUSPEND` — no se le agrega contrato `RESULTADO`/`MENSAJE_ERROR`
porque ese contrato aplica a operaciones invocadas directo por la app externa que hacen alta/baja/
validación, no a procs de consulta que devuelven un dataset (consistente con que el proc ya no lo
tiene hoy).

**Alternativa descartada**: crear un procedure nuevo (`PROC_GET_CAT_MEN_XORIXTIPXPADRE_V2` o
similar) en vez de modificar el existente. Se descarta porque el cambio es aditivo y de bajo riesgo
para los 5 consumidores detectados (ver `Impact` en proposal.md, todos riesgo BAJO) — crear un
proc paralelo obligaría a migrar cada consumidor sin necesidad.

### 3. Script de BD vía `db-scripts/`, no ejecución directa

El `CREATE OR ALTER PROCEDURE` se redacta como texto en
`db-scripts/ingreso_reclamo/pendientes/agregar-icono-subcategorias.sql` (regla dura del repo,
`CLAUDE.md` > "Seguridad de datos") y espera confirmación explícita del desarrollador antes de
aplicarse.

## Risks / Trade-offs

- [El gutter de Bootstrap (`g-3`/`gx-3 gy-4`) podría verse distinto al espaciado que el usuario
  visualizaba mentalmente] → Mitigación: son clases estándar de Bootstrap, ajustables después
  cambiando solo el sufijo numérico (`g-2`, `g-4`, etc.) sin tocar más código.
- [Modificar `PROC_GET_CAT_MEN_XORIXTIPXPADRE` afecta a 3 formularios además de
  `ingreso_reclamo` — `abm/sac` (`ddlSubCateIni`/`ddlSubCateAct`) y `abm/turnos_asignar`
  (`ddlSubCat`/`ddlSubCatO`), según `JKMT_DONDE_SE_USA`] → Mitigación: el cambio es solo agregar una
  columna al final del `RETURNS` (riesgo BAJO en la tabla de proposal.md); ningún consumidor
  detectado depende de que el dataset tenga una cantidad fija de columnas. No requiere cambios en
  esos formularios.
- [`JKMT_DONDE_SE_USA` es búsqueda de texto, no dependencia estructural garantizada] → Mitigación:
  ningún riesgo adicional para un cambio aditivo puro, pero si en el futuro se quita/renombra una
  columna de este proc, hay que re-correr la medición antes de asumir que sigue siendo el mismo
  set de consumidores.

## Migration Plan

1. Registrar y aplicar el script de `db-scripts/ingreso_reclamo/pendientes/` (con confirmación del
   desarrollador), luego moverlo a `aplicados/` con prefijo de fecha.
2. `modificar_control` sobre `100201423` para el gutter de Bootstrap.
3. `compilar_y_previsualizar` y verificar `form.json`/`form.html` con lectura fresca.
4. Rollback: el `CREATE OR ALTER PROCEDURE` es reversible re-aplicando la versión anterior del SP
   (sin el campo `ICONO`) desde `db-scripts/ingreso_reclamo/aplicados/` si hiciera falta; el cambio
   de clase del control se revierte con otro `modificar_control` a `class="row"`.
