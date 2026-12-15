## Context

Estado relevado en DESARROLLO (2026-10-28, revisado 2026-10-30) y en
`JK3-ADA/Forms/1111111731-articulos/`:

- `abm/articulos` es un ABM sobre `ARTICULOS`. La fila de `BIENES_USO` no la graba el ABM: la crea o
  actualiza `grabarBienesUsoWeb` → `PROC_GRABAR_BIENES_DE_USO_WEB` desde `FORM_ONAFTERINSERTRECORD`/
  `FORM_ONAFTERUPDATERECORD`. El SP hace UPDATE de las 33 columnas (lo no enviado queda en NULL) e
  INSERT si no actualizó nada. Único consumidor: este formulario.
- `COD_BIEN_USO` = `COD_ARTICULO` con prefijo. `FORM_ONBEFOREINSERTRECORD`/`UPDATERECORD` agregan el
  prefijo a `#COD_ARTICULO` antes de grabar; `cargarDatosArticuloBienDeUso` se lo quita al mostrar,
  después de llamar a `getArticuloBienDeUso` (`PROC_GET_BIEN_USO`) con el código completo.
- `BIENES_USO` ya tiene `COD_COMPROBANTE_PROVEEDOR` (FK a `COMPROBANTES_PROVEEDORES`) y `FACTURA`
  (VARCHAR(100)); en DESARROLLO están vacías en los 882 bienes. No tiene columna de garantía.
  `ARTICULOS` no tiene columnas de factura ni de garantía.
- `PROC_GET_BIEN_USO` ya devuelve `COD_COMPROBANTE_PROVEEDOR`, `NRO_COMPROBANTE` y `PROVEEDOR`, y
  `cargarDatosArticuloBienDeUso` ya muestra `NRO_COMPROBANTE` en `nro_comp_compra`.
- `nro_comp_compra` (100012918) es un INPUT SEARCH (`COD_TIPO_CONTROL` 34, `ORDEN` 4, `col-md-3`).
  Eventos admitidos (`skills/esquema-eventos.json`): `ClickBuscar` (3000), `ClickLimpiar` (3005) y
  teclado. Hoy no tiene ninguno.
- `CONCEPTOS_COMPRAS_BIENES_USO` sirve para asociar cosas compradas para un bien (p. ej. memorias para
  una PC). Decisión de Andrés Pelaez: este change no la toca.
- `DET_COMPROBANTES_PROV_ASOC` ya existe y es otra cosa: el circuito origen → destino entre
  comprobantes de proveedor. Por eso la tabla nueva se llama `BIENES_USO_COMP_ASOCIADOS`.
- `DET_COMPROBANTES_PROVEEDORES`: PK (`COD_COMPROBANTE_PROVEEDOR`, `ORDEN`), `COD_ARTICULO` o
  `COD_CONCEPTO_COMPRA`, `DETALLE`, `TOTAL`. `COMPROBANTES_PROVEEDORES.TOTAL` es el total del
  comprobante. El tipo sale de `COD_TIPO_COMPROBANTE` → `TIPOS_COMPROBANTES.TIPO_COMPROBANTE`
  (`Factura`, `Orden de compra`, `Nota de pedido`, `Ingreso de stock`, `Nota de crédito`...).
- `container_info_amortizacion` (100012910) solo se muestra en `Bienes de uso`
  (`ocultarContenedorAgrupacion`); su último hijo tiene `ORDEN` 13.
- En la base ya existen `SPLIT_STRING` y `SPLIT_STRING_DELIMITADOR` (BLOB, splitter CHAR(1)), y el
  patrón de claves con generador + trigger `CRE_*` + `CONTROLAR_GENERADOR`.

## Goals / Non-Goals

**Goals:**
- Que la factura de compra y la garantía del bien se graben y se vean al reabrir, en alta y
  modificación.
- Que la grilla de comprobantes asociados funcione igual en el alta y en la modificación, sin errores
  de FK, y que un error de validación no la deje a medio grabar.
- Toda la lógica (búsqueda, validación, grabado) en SPs (BD-01); el JS junta y muestra.

**Non-Goals:**
- Tocar `CONCEPTOS_COMPRAS_BIENES_USO`, `CONCEPTOS_BIENES_FACTURADOS` o `DET_COMPROBANTES_PROV_ASOC`.
- Garantía por comprobante asociado: la garantía es del bien.
- Vaciar un tipo de comprobante o una regla de distribución ya grabados: el COALESCE de la decisión 7
  los conserva. (Mostrarlos al reabrir pasó a estar en alcance: decisión 9.)
- Revertir el artículo si falla el grabado de la grilla (el ABM ya lo grabó; ver Riesgos).

## Decisions

### 1. Factura de compra en `BIENES_USO.COD_COMPROBANTE_PROVEEDOR`, con `nro_comp_compra`
Se reutilizan la columna existente y el control existente. `ClickBuscar` de `nro_comp_compra` abre
`BROW_PROC_LIST_FACT_COMPRA` (una fila por factura) con el texto tipeado en el control como
`P_FILTRO` y, al elegir, guarda el código en la variable
`codComprobanteCompra` de `FORM_SCRIPTS` y muestra el número en el control. `ClickLimpiar` vacía las
dos. `cargarDatosArticuloBienDeUso` carga la variable con `COD_COMPROBANTE_PROVEEDOR` y
`FORM_ONAFTERNEWRECORD` la limpia. `grabarBienesUsoWeb` envía `COD_COMPROBANTE_PROVEEDOR` en el alta y
en la modificación.
Alternativa descartada: columnas nuevas en `ARTICULOS` (lo que dijo Andrés en un primer momento).
`BIENES_USO` ya tiene la columna, es donde la lee `PROC_GET_BIEN_USO` y solo aplica a bienes de uso;
agregar columnas a `ARTICULOS` sería DDL sobre una tabla muy usada sin beneficio. Confirmado por el
desarrollador el 2026-10-30.

### 2. Garantía en `BIENES_USO.GARANTIA_HASTA`
`ALTER TABLE BIENES_USO ADD GARANTIA_HASTA DATE`. Control nuevo `garantia_hasta` (fecha, 27) junto a
`nro_comp_compra`. `PROC_GRABAR_BIENES_DE_USO_WEB` suma el parámetro `GARANTIA_HASTA` al final (hay que
agregarlo al webservice `grabarBienesUsoWeb` con `agregar_parametro_webservice`) y
`PROC_GET_BIEN_USO` suma la salida `GARANTIA_HASTA` al final. Agregar al final mantiene el orden de los
parámetros existentes.

### 3. Tabla nueva `BIENES_USO_COMP_ASOCIADOS`
`COD_BIEN_USO_COMP_ASOC` (PK, `GEN_BIENES_USO_COMP_ASOC` + trigger `CRE_BIENES_USO_COMP_ASOC`),
`COD_BIEN_USO` VARCHAR(50) NOT NULL (FK a `BIENES_USO`, ON DELETE/UPDATE CASCADE),
`COD_COMPROBANTE_PROVEEDOR` NOT NULL (FK a `COMPROBANTES_PROVEEDORES`, ON DELETE CASCADE, como
`CONCEPTOS_COMPRAS_BIENES_USO`), `ORDEN` INTEGER nullable (renglón; NULL = comprobante completo),
`MONTO` NUMERIC(18,2) NOT NULL y `OBSERVACIONES` VARCHAR(1000).
No hay restricción única: con `ORDEN` NULL una UNIQUE no protege, y la misma línea puede estar en
varios bienes. Las reglas de unicidad por bien las valida el SP de grabado (decisión 6).

### 4. Un SP de búsqueda para los dos buscadores, con filtro de texto
`PROC_LIST_FACT_COMPRA (P_FILTRO, P_CON_LINEAS)`: comprobantes con `ANULADO = 0` y
`TIPO_COMPROBANTE = 'Factura'` cuyo número o razón social del proveedor contiene `P_FILTRO` (vacío =
sin filtro), fecha descendente. Por cada comprobante, una fila con `ORDEN` NULL ("Comprobante
completo", `TOTAL` del comprobante); con `P_CON_LINEAS = 1`, además una fila por línea (artículo o
concepto, `TOTAL` de la línea). Dos browsers sobre el mismo SP, con el último parámetro fijo en el
SSQL (`SELECT * FROM PROC_LIST_FACT_COMPRA(@P_FILTRO, 0|1)`):
- `BROW_PROC_LIST_FACT_COMPRA` (`P_CON_LINEAS` = 0, selección simple): factura de compra.
- `BROW_PROC_LIST_FACT_COMPRA_LIN` (`P_CON_LINEAS` = 1, multiselección): comprobantes asociados.
Revisión 2026-10-30 (implementación): un browser JK3 no muestra campos de filtro; sus parámetros de
entrada son valores simples que el JS carga con `filtros` de `BrowsersJKMT.Iniciar`, como
`SEARCH_CLIENTES_CLICKBUSCAR` en este formulario. Por eso los filtros proveedor / número / fechas
de la versión anterior (aplicada en la task 1.6, sin consumidores) se reemplazan por un único texto
tomado del INPUT SEARCH (task 1.9). La tool aplica `FIRST 100`: sin texto se ven las 100 filas más
recientes. El filtro de tipo `Factura` va en el buscador, no en el grabado.

### 5. Grilla `grillaComprobantesAsociados`: SELGRID llenada por webservice y grabada en bloque
SELGRID (20) en `container_info_amortizacion` (`col-md-12`), precedida por el INPUT SEARCH
`buscar_comp_asociado` ("Buscar comprobante a asociar": se tipea número o proveedor y `ClickBuscar`
abre `BROW_PROC_LIST_FACT_COMPRA_LIN` con ese texto) y el botón "Quitar comprobante". Se lee con `PROC_LIST_COMP_ASOC_BIEN_USO(P_COD_BIEN_USO)` y se
graba con `PROC_INS_COMP_ASOC_BIEN_USO(P_COD_BIEN_USO, P_DATOS BLOB)` (público, `RESULTADO` /
`MENSAJE_ERROR`), cada uno con su webservice homónimo (`crear_webservice_desde_procedure`).
Alternativa descartada: DATAGRID (19) con `TABLA_ASOCIADA`. El ABM graba las grillas asociadas antes
de `FORM_ONAFTERINSERTRECORD`, cuando todavía no existe la fila de `BIENES_USO`: la FK fallaría en el
alta, y la clave de enlace sería `COD_BIEN_USO` con prefijo, no `COD_ARTICULO`.
Al agregar desde el browser, el monto por defecto es el `TOTAL` de la fila elegida (de la línea o del
comprobante completo) y es editable. `OBSERVACIONES` también es editable.

### 6. Grabado en dos pasadas y formato de `P_DATOS`
`P_DATOS`: una fila por registro separada por `ASCII_CHAR(30)` y campos por `ASCII_CHAR(31)`:
`COD_COMPROBANTE_PROVEEDOR`, `ORDEN` (vacío = completo), `MONTO` (sin formato, punto decimal),
`OBSERVACIONES`. Los separadores 30/31 no se tipean (las observaciones pueden tener `;` o saltos de
línea) y Firebird 3 no parsea JSON.
Revisión 2026-10-30 (prueba en DESARROLLO): validar recién después de grabar el artículo dejaba el
artículo guardado y, al volver a modo navegación, la grilla se recargaba desde la base y se perdía lo
cargado. Por eso el SP recibe `P_SOLO_VALIDAR`: con 1 hace solo la primera pasada (sin exigir que el
bien exista, porque en el alta todavía no existe, y sin tocar la tabla) y `verificarCampos` lo llama
antes de guardar; si falla, el guardado se frena y la grilla queda como estaba. Las reglas siguen en
el SP (BD-01).
Primera pasada: valida cada fila (comprobante existente y no anulado; línea existente si viene
`ORDEN`; `MONTO > 0`; sin repetir comprobante + orden; sin mezclar en el bien el comprobante completo y
una de sus líneas). Al primer error devuelve `RESULTADO = 0` sin tocar la tabla. Segunda pasada:
`DELETE` de las filas del bien e `INSERT` de las recibidas. Reemplazar es seguro porque ninguna FK
apunta a la tabla nueva.

### 7. `PROC_GRABAR_BIENES_DE_USO_WEB`: COALESCE solo en las columnas que el formulario no maneja
En el UPDATE, `col = COALESCE(:PARAM, BU.col)` para `COD_TABLA_AMORTIZACION`, `FACTURA`, `POLIZA`,
`TIPO_POLIZA`, `COD_ENTIDAD_ASEGURADORA`, `COD_TIPO_COMPROBANTE_DEP(_NIF)` y
`COD_REGLA_DISTRIBUCION(_NIF)`. El resto, incluidas `COD_COMPROBANTE_PROVEEDOR` y `GARANTIA_HASTA`
(ahora las maneja el formulario), se asigna tal cual, para que vaciar un campo lo borre.
`FORM_ONAFTERUPDATERECORD` suma las cuatro líneas de `sel_tipo_comprobante*`/`sel_regla_distribucion*`
que ya tiene el alta.

### 8. Enganches en el JS
- `FORM_SCRIPTS`: variable `codComprobanteCompra`; `buscarFacturaCompra()`, `limpiarFacturaCompra()`,
  `buscarComprobanteAsociado()` (abre `BROW_PROC_LIST_FACT_COMPRA_LIN` con el texto de
  `buscar_comp_asociado`, multiselección, y limpia el control al aceptar),
  `cargarComprobantesAsociados(codBienUso)`, `agregarComprobantesAsociados(filas)` (descarta repetidas
  por `CLAVE_LINEA` con `FuncionesGrillas.buscarFila` y avisa con `BSAlert`),
  `quitarComprobanteAsociado()`, `armarDatosComprobantesAsociados()` y
  `grabarComprobantesAsociados(codBienUso)` (síncrona; `BSAlert(MENSAJE_ERROR)` si `RESULTADO = 0`).
- `cargarDatosArticuloBienDeUso`: carga `codComprobanteCompra` y `garantia_hasta`, y llama a
  `cargarComprobantesAsociados($("#COD_ARTICULO").val())` **antes** de quitar el prefijo.
- `FORM_ONAFTERNEWRECORD`: limpia `codComprobanteCompra`, `garantia_hasta` y la grilla.
- `FORM_ONAFTERINSERTRECORD`/`FORM_ONAFTERUPDATERECORD`, rama `Bienes de uso`: envían
  `COD_COMPROBANTE_PROVEEDOR` y `GARANTIA_HASTA` a `grabarBienesUsoWeb` y, si no falló, llaman a
  `grabarComprobantesAsociados(parametros.COD_BIEN_USO)`.
- Columnas: `TOTAL` y `MONTO` INPUT TEXT (1) con `jk_Numero` (GRID-02, CTRL-03), `MONTO` y
  `OBSERVACIONES` editables. El monto se envía sin formato (EVT-01).

### 9. Mostrar tipo de comprobante y regla de distribución al reabrir (revisión 2026-11-13)
La prueba manual 4 mostró que `COD_TIPO_COMPROBANTE_DEP` se graba, pero al reabrir el bien
`sel_tipo_comprobante` aparece vacío: el usuario cree que no se guardó y puede elegir otro por error.
`PROC_GET_BIEN_USO` suma al final ocho salidas: `COD_TIPO_COMPROBANTE_DEP`, `TIPO_COMPROBANTE_DEP`,
`COD_TIPO_COMPROBANTE_DEP_NIF`, `TIPO_COMPROBANTE_DEP_NIF`, `COD_REGLA_DISTRIBUCION`,
`REGLA_DISTRIBUCION`, `COD_REGLA_DISTRIBUCION_NIF` y `REGLA_DISTRIBUCION_NIF`. Las descripciones salen
con LEFT JOIN de `TIPOS_COMPROBANTES.DESCRIPCION` y `REGLAS_DISTRIBUCION.NOMBRE`, los mismos campos
que muestran los selectores (`PROC_GET_TIPOS_COMPROBANTES` / `PROC_GET_REGLAS_DISTRIBUCION`).
`cargarDatosArticuloBienDeUso` hace `selectItem(código, descripción)` en los cuatro selectores, o
`clean()` si el código es NULL, para no arrastrar el valor del registro anterior.

## Risks / Trade-offs

- [El artículo queda grabado aunque falle la grilla] → las reglas de la grilla se validan antes de
  guardar (`P_SOLO_VALIDAR`, decisión 6), así que solo puede fallar por algo que cambie entre la
  validación y el grabado (p. ej. un comprobante anulado en ese instante); en ese caso el error se
  muestra con `BSAlert` y la tabla nunca queda a medio grabar.
- [Cambia la firma de `PROC_GRABAR_BIENES_DE_USO_WEB` y las salidas de `PROC_GET_BIEN_USO`] → los
  agregados van al final; se confirma con `JKMT_DONDE_SE_USA` que no hay otros consumidores antes de
  aplicar (task 1.1) y se agrega el parámetro al webservice (task 2.1) antes de tocar los eventos.
- [La SELGRID podría no permitir editar columnas] → se verifica en la primera tanda de estructura. Si
  no lo permite, monto y observaciones de la fila seleccionada se editan con dos controles debajo de la
  grilla. Cambia solo la estructura, no los specs.
- [Los separadores ASCII 30/31 podrían no sobrevivir al webservice] → se prueba con el primer grabado.
  El respaldo es `|` y `~`, quitando esos caracteres de las observaciones.
- [El browser trae como máximo 100 filas, y con líneas cada comprobante ocupa varias] → filtro de
  texto por número o proveedor, de la más reciente a la más antigua. Sin filtro por fechas: si hace
  falta, se agrega después.
- [En la base del cliente, el Delphi pudo haber cargado `BIENES_USO.COD_COMPROBANTE_PROVEEDOR`] → se
  muestra y se conserva igual; solo cambia si el usuario elige otra factura o la limpia. Se verifica en
  la task de despliegue.
- [Un valor mal formado en `P_DATOS`] → el JS arma los valores desde la grilla; la conversión ocurre
  en la pasada 1, antes del DELETE.

## Migration Plan

1. Extraer el rollback de `PROC_GRABAR_BIENES_DE_USO_WEB` y `PROC_GET_BIEN_USO`.
2. Aplicar en DESARROLLO (con confirmación, `jkmate-apply`) los scripts de
   `db-scripts/articulos/pendientes/`, en el orden de las tasks 1.2 a 1.9.
3. Webservices (incluido el parámetro nuevo de `grabarBienesUsoWeb`) y browsers, estructura, eventos
   y compilar.
4. Cliente: verificar los datos (task 6.1) y aplicar los mismos scripts.
Rollback: `DROP PROCEDURE` de los tres SPs nuevos, el inverso de la tabla nueva y de la columna (en
sus encabezados), y los `rollback/*-rollback.sql`; los eventos se revierten desde el historial de
`PROCESOS_SISTEMAS_EVENTOS`.
