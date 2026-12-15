## 1. Base de datos (DESARROLLO, con confirmación en `jkmate-apply`)

- [x] 1.1 Rollback y consumidores: extraer con `isql -ch <charset> -x` (byte-exacto) el DDL actual de
  `PROC_GRABAR_BIENES_DE_USO_WEB` y `PROC_GET_BIEN_USO` a
  `db-scripts/articulos/rollback/<SP>-rollback.sql`, con encabezado `Change:
  rg-articulos-bienes-uso-comprobantes-compra | Task: 1.1`. Verificar que el primero tiene la firma de
  33 parámetros y el UPDATE sin `COALESCE`, y que el segundo termina en la salida `ENTIDAD`. Correr
  `JKMT_DONDE_SE_USA` sobre los dos SPs y confirmar que el único consumidor es `abm/articulos`; si
  aparece otro, frenar y revisar con el desarrollador.
- [x] 1.2 Agregar `BIENES_USO.GARANTIA_HASTA` con
  `db-scripts/articulos/pendientes/BIENES_USO-GARANTIA_HASTA.sql`. Verificar en `RDB$RELATION_FIELDS`.
- [x] 1.3 Crear `BIENES_USO_COMP_ASOCIADOS`, `GEN_BIENES_USO_COMP_ASOC` y `CRE_BIENES_USO_COMP_ASOC` con
  `db-scripts/articulos/pendientes/BIENES_USO_COMP_ASOCIADOS.sql`. Verificar con `get_constraints` la
  PK y las dos FK.
- [x] 1.4 Modificar `PROC_GET_BIEN_USO` con `db-scripts/articulos/pendientes/PROC_GET_BIEN_USO.sql`
  (requiere 1.1 y 1.2). Verificar `SELECT * FROM PROC_GET_BIEN_USO('E.S001')`: mismas columnas que
  antes más `GARANTIA_HASTA` al final.
- [x] 1.5 Modificar `PROC_GRABAR_BIENES_DE_USO_WEB` con
  `db-scripts/articulos/pendientes/PROC_GRABAR_BIENES_DE_USO_WEB.sql` (requiere 1.1 y 1.2). Verificar
  con `RDB$PROCEDURE_PARAMETERS` que la firma es la anterior más `GARANTIA_HASTA` al final, y con
  `RDB$PROCEDURE_SOURCE` el `COALESCE` en las 9 columnas de design.md (decisión 7) y la asignación
  directa de `COD_COMPROBANTE_PROVEEDOR` y `GARANTIA_HASTA`.
- [x] 1.6 Crear `PROC_LIST_FACT_COMPRA` con `db-scripts/articulos/pendientes/PROC_LIST_FACT_COMPRA.sql`.
  Verificar: `SELECT FIRST 20 * FROM PROC_LIST_FACT_COMPRA(1073746227, NULL, NULL, NULL, 0)` trae solo
  filas con `ORDEN` NULL de facturas no anuladas de ese proveedor; con `1` en el último parámetro
  agrega las líneas debajo de cada comprobante; con el número de una orden de compra no trae nada.
- [x] 1.7 Crear `PROC_LIST_COMP_ASOC_BIEN_USO` con
  `db-scripts/articulos/pendientes/PROC_LIST_COMP_ASOC_BIEN_USO.sql` (requiere 1.3). Verificar que
  `SELECT * FROM PROC_LIST_COMP_ASOC_BIEN_USO('E.S001')` corre sin error y devuelve 0 filas.
- [x] 1.8 Crear `PROC_INS_COMP_ASOC_BIEN_USO` con
  `db-scripts/articulos/pendientes/PROC_INS_COMP_ASOC_BIEN_USO.sql` (requiere 1.3). Verificar con
  `E.S001` armando `P_DATOS` con `ASCII_CHAR(30)`/`ASCII_CHAR(31)`: un comprobante completo y una línea
  de otro comprobante graban 2 filas (la del completo con `ORDEN` NULL); monto 0, fila repetida, o
  completo + línea del mismo comprobante devuelven `RESULTADO = 0` sin cambiar la tabla; `P_DATOS`
  vacío deja el bien sin filas. Dejar la tabla vacía al terminar.
- [x] 1.9 Reaplicar `PROC_LIST_FACT_COMPRA` con filtro único de texto (design.md, decisión 4) con
  `db-scripts/articulos/pendientes/PROC_LIST_FACT_COMPRA-filtro-texto.sql` (requiere 1.6; antes de
  crear los browsers). Verificar con `RDB$PROCEDURE_PARAMETERS` que la entrada es
  (`P_FILTRO`, `P_CON_LINEAS`), y que `PROC_LIST_FACT_COMPRA('MEGA', 0)` trae solo facturas de
  proveedores que contienen "MEGA" y `PROC_LIST_FACT_COMPRA('g-0001', 1)` las de ese número con sus
  líneas.
- [x] 1.10 Agregar `P_SOLO_VALIDAR` a `PROC_INS_COMP_ASOC_BIEN_USO` (design.md, decisión 6) con
  `db-scripts/articulos/pendientes/PROC_INS_COMP_ASOC_BIEN_USO-solo-validar.sql` (respaldo en
  `rollback/PROC_INS_COMP_ASOC_BIEN_USO-rollback.sql`). Verificar: con `P_SOLO_VALIDAR = 1` y un bien
  inexistente, completo + línea del mismo comprobante devuelve `RESULTADO = 0` con su mensaje y filas
  válidas devuelven `RESULTADO = 1`, sin cambiar `BIENES_USO_COMP_ASOCIADOS`; con `0` sigue grabando.
- [x] 1.11 Tipo de comprobante y regla de distribución al reabrir (design.md, decisión 9; revisión
  2026-11-13): extraer con `extract_ddl` de `jk3-DESARROLLO` el DDL actual de `PROC_GET_BIEN_USO`
  a `db-scripts/articulos/rollback/PROC_GET_BIEN_USO-tipos-comprobante-rollback.sql` y volver a correr
  `JKMT_DONDE_SE_USA` (si aparece otro consumidor además de `abm/articulos`, frenar). Aplicar
  `db-scripts/articulos/pendientes/PROC_GET_BIEN_USO-tipos-comprobante.sql`. Verificar en
  `RDB$PROCEDURE_PARAMETERS` 45 salidas (las 37 actuales en el mismo orden + 8 al final) y que
  `PROC_GET_BIEN_USO('E.S001')` devuelve `COD_TIPO_COMPROBANTE_DEP = 1073742123` y
  `TIPO_COMPROBANTE_DEP = 'ACRED.RED DE PAGOS'`.

## 2. Webservices y browsers

- [x] 2.1 Con `consultar_webservice_por_nombre` revisar los parámetros del webservice que usa
  `grabarBienesUsoWeb` y agregar `GARANTIA_HASTA` (fecha) con `agregar_parametro_webservice`, al final.
  Verificar que el webservice lista los 34 parámetros.
- [x] 2.2 Crear y linkear `PROC_LIST_COMP_ASOC_BIEN_USO` y `PROC_INS_COMP_ASOC_BIEN_USO` con
  `crear_webservice_desde_procedure` (formulario 1111111731). Verificar con
  `consultar_webservice_por_nombre` los parámetros (`P_COD_BIEN_USO`, `P_DATOS` de tipo texto/BLOB) y
  que ambos figuren en `dependencias/dependencias.json`.
- [x] 2.3 Verificar con `consultar_browser_por_nombre` que no existen y crear con `crear_browser`
  (formulario 1111111731), según la skill `browser_crear.md` (requiere 1.9):
  - `BROW_PROC_LIST_FACT_COMPRA`, título "Facturas de compra", SSQL
    `SELECT * FROM PROC_LIST_FACT_COMPRA(@P_FILTRO, 0)` (la selección simple la define el JS).
  - `BROW_PROC_LIST_FACT_COMPRA_LIN`, título "Comprobantes y líneas de compra", mismo SSQL con `1`
    (multiselección desde el JS).
  En los dos: el parámetro `P_FILTRO` (VarChar 100) con `agregar_parametro_entrada_browser` (lo carga
  el JS con el texto del INPUT SEARCH) y las columnas con `agregar_columna_salida_browser`
  (`CLAVE_LINEA` clave oculta, `COD_COMPROBANTE_PROVEEDOR` y `ORDEN` ocultas, `NRO_COMPROBANTE`,
  `PROVEEDOR`, `FECHA_COMPROBANTE`, `DETALLE`, `TOTAL`). Verificar con `consultar_browser_por_nombre` y
  en `dependencias/dependencias.json`.
- [x] 2.4 Agregar `P_SOLO_VALIDAR` (Smallint) al webservice `PROC_INS_COMP_ASOC_BIEN_USO` con
  `agregar_parametro_webservice` y `@P_SOLO_VALIDAR` al final de su SSQL con `modificar_webservice`
  (requiere 1.10). Verificar con `consultar_parametros_webservice` los 3 parámetros.

## 3. Estructura del formulario (tools MCP, nunca editando `form.json`)

- [x] 3.1 `crear_control` fecha (27) `garantia_hasta`, título "Garantía hasta", padre
  `container_info_amortizacion` (100012910), justo después de `nro_comp_compra` (`mover_control` si
  hace falta), `RESPONSIVE` `col-md-3`.
- [x] 3.2 `crear_control` en el mismo contenedor, al final: INPUT SEARCH (34) `buscar_comp_asociado`
  ("Buscar comprobante a asociar") y BUTTON `btnQuitarComprobante` ("Quitar comprobante"),
  `RESPONSIVE` por clase Bootstrap.
- [x] 3.3 `crear_control` SELGRID (20) `grillaComprobantesAsociados`, título "Otros comprobantes de la
  compra", mismo padre, después de los botones, `RESPONSIVE` `col-md-12`.
- [x] 3.4 Columnas con `agregar_columna_grilla` + `modificar_columna_grilla`: `CLAVE_LINEA` (clave
  primaria, oculta), `COD_COMPROBANTE_PROVEEDOR` y `ORDEN` (ocultas), `NRO_COMPROBANTE`, `PROVEEDOR`,
  `FECHA_COMPROBANTE`, `DETALLE`, `TOTAL` (INPUT TEXT 1, `jk_Numero`, no editable), `MONTO` (INPUT
  TEXT 1, `jk_Numero`, editable) y `OBSERVACIONES` (texto, editable). Ninguna con `jk_Moneda` ni INPUT
  INT (GRID-02, CTRL-03).
- [x] 3.5 `compilar_y_previsualizar(1111111731)` y esperar `exitoso: true`. Releer en frío `form.json`
  (buscar `garantia_hasta`, `grillaComprobantesAsociados`, `buscar_comp_asociado`,
  `btnQuitarComprobante`) y `form.html`. Confirmar en la vista previa que `MONTO` y `OBSERVACIONES` se
  pueden editar; si la SELGRID no lo permite, aplicar el respaldo de design.md (Riesgos) antes de
  seguir con la sección 4.

## 4. Eventos

Los `.js` existentes se reescriben completos y se releen en frío contra el original (no se pierde
código; lo reemplazado se comenta con fecha y "Tarea #6396").

- [x] 4.1 `1111111731-FORM_SCRIPTS.js`: agregar la variable `codComprobanteCompra` y las funciones de
  design.md (decisión 8): `buscarFacturaCompra()` (`BrowsersJKMT.Iniciar("BROW_PROC_LIST_FACT_COMPRA",
  { P_FILTRO: <texto de nro_comp_compra> }, ...)`, guarda el código y muestra `NRO_COMPROBANTE`),
  `limpiarFacturaCompra()`, `buscarComprobanteAsociado()` (`BROW_PROC_LIST_FACT_COMPRA_LIN` con
  `{ P_FILTRO: <texto de buscar_comp_asociado> }`, multiselección, callback
  `agregarComprobantesAsociados`),
  `cargarComprobantesAsociados(codBienUso)`, `agregarComprobantesAsociados(filas)` (monto = `TOTAL`;
  descarta repetidas por `CLAVE_LINEA` y avisa con `BSAlert`), `quitarComprobanteAsociado()`,
  `armarDatosComprobantesAsociados()` (monto sin formato, `ORDEN` vacío si es NULL, separadores
  `String.fromCharCode(30)`/`(31)`) y `grabarComprobantesAsociados(codBienUso)` (síncrona; chequea
  `resultados.length` y `BSAlert(MENSAJE_ERROR)` si `RESULTADO = 0`). En
  `cargarDatosArticuloBienDeUso`: cargar `codComprobanteCompra` con `COD_COMPROBANTE_PROVEEDOR`,
  `garantia_hasta` con `GARANTIA_HASTA` (formato `DD/MM/YYYY`, vacío si es NULL) y llamar a
  `cargarComprobantesAsociados($("#COD_ARTICULO").val())` antes de quitar el prefijo. Verificar con
  un diff que el resto del archivo quedó idéntico.
- [x] 4.2 Eventos con `crear_evento_control`, verificando antes el tipo en `relaciones_controles` de
  `skills/esquema-eventos.json`: `nro_comp_compra` (34) `ClickBuscar` (3000) → `buscarFacturaCompra()`
  y `ClickLimpiar` (3005) → `limpiarFacturaCompra()`; `buscar_comp_asociado` (34) `ClickBuscar`
  (3000) → `buscarComprobanteAsociado()`; `btnQuitarComprobante` (clic) → `quitarComprobanteAsociado()`. Verificar que los `.js` aparecen en
  `eventos/` con el ID del control.
- [x] 4.3 `1111111731-FORM_ONAFTERNEWRECORD.js`: limpiar `codComprobanteCompra`, `garantia_hasta` y
  `grillaComprobantesAsociados`. Verificar en el diff que solo se agregó eso.
- [x] 4.4 `1111111731-FORM_ONAFTERINSERTRECORD.js` y `1111111731-FORM_ONAFTERUPDATERECORD.js`, rama
  `Bienes de uso`: enviar a `grabarBienesUsoWeb` `COD_COMPROBANTE_PROVEEDOR` (`codComprobanteCompra`) y
  `GARANTIA_HASTA` (`AAAA-MM-DD` o vacío) y, si no falló, llamar a
  `grabarComprobantesAsociados(parametros.COD_BIEN_USO)`. En `FORM_ONAFTERUPDATERECORD`, además, enviar
  `COD_TIPO_COMPROBANTE_DEP(_NIF)` y `COD_REGLA_DISTRIBUCION(_NIF)` con las mismas cuatro líneas del
  alta. Verificar en el diff que las ramas `Bienes de cambio`, `Insumos` y `Servicios`, el envío de
  `COD_EMPLEADO_RESPONSABLE` y el de `VIDA_UTIL_NIF`/`PERIODO_AMORTIZACION_NIF` siguen iguales.
- [x] 4.5 `compilar_y_previsualizar(1111111731)`, esperar `exitoso: true` y releer en frío `form.json`
  (eventos nuevos con su `NOMBRE_FUNCION`) y `form.html` (`grabarComprobantesAsociados`,
  `BROW_PROC_LIST_FACT_COMPRA`, `BROW_PROC_LIST_FACT_COMPRA_LIN`).
- [x] 4.6 Validar la grilla antes de grabar (design.md, decisión 6; requiere 2.4): en
  `1111111731-FORM_SCRIPTS.js`, `validarComprobantesAsociados()` llama a `PROC_INS_COMP_ASOC_BIEN_USO`
  con `P_SOLO_VALIDAR = 1` y `BSAlert(MENSAJE_ERROR)` si `RESULTADO = 0`; `verificarCampos` la llama en
  la rama `Bienes de uso` (también con `PRJ_SANTA_ROSA`) y devuelve `false` si falla.
  `grabarComprobantesAsociados` pasa `P_SOLO_VALIDAR = 0`. Compilar y releer en frío.
- [x] 4.7 `1111111731-FORM_SCRIPTS.js`, `cargarDatosArticuloBienDeUso` (design.md, decisión 9; requiere
  1.11): `JKSelectInstances[...].selectItem(código, descripción)` en `sel_tipo_comprobante`,
  `sel_tipo_comprobante_nif`, `sel_regla_distribucion` y `sel_regla_distribucion_nif` con las salidas
  nuevas, o `.clean()` si el código es NULL. Confirmar con `consultar_webservice_por_nombre` que
  `getArticuloBienDeUso` devuelve las salidas nuevas sin cambios (como pasó con `GARANTIA_HASTA`).
  Verificar con un diff que el resto del archivo quedó idéntico, compilar y releer en frío.
- [x] 4.8 Alta desde un bien abierto (spec "Alta de un bien nuevo"; hallado en la prueba con Claude in
  Chrome del 2026-11-13): con "Nuevo" sobre un registro, el ABM copia el registro en estado 2 y
  `cargarDatosArticuloBienDeUso` heredaba la grilla de comprobantes asociados y los selectores de
  tipo/regla. Al final de esa función, si `ABMForm.estado == "2"`, llamar a
  `limpiarDatosCompraBienUso()` y limpiar los cuatro selectores. Diff, compilar y verificar en el
  navegador abriendo `E.S002` y tocando Nuevo.

## 5. Verificación con datos de DESARROLLO

> Avance al 2026-10-30 (pruebas 1 y 2 con `E.S001` OK; faltan pruebas 3 y 4, datos de prueba cargados
> y su limpieza): ver `docs/explorations/74905-articulos-nro-comp-compra-avance-2026-10-30.md`.

> 2026-11-13: pruebas 1–5 manuales (desarrollador) y 6–8 con Claude in Chrome, según
> `docs/explorations/74905-articulos-nro-comp-compra-guia-pruebas-manuales.md`. Alta `P6396-BU2`:
> factura 129251, garantía 2028-06-30, asociados 129252 (completo, 1.100) y 129256 línea 1 (75.130).

- [x] 5.1 Factura y garantía con `E.S001`: elegir una factura y una garantía, guardar, verificar
  `BIENES_USO.COD_COMPROBANTE_PROVEEDOR` y `GARANTIA_HASTA`, reabrir y ver los dos valores; limpiar
  ambos, guardar y verificar NULL. Alta de un bien nuevo con factura y garantía.
- [x] 5.2 Comprobantes asociados con bienes reales: recorrer los escenarios del spec consultando
  `BIENES_USO_COMP_ASOCIADOS` después de cada guardado (alta con comprobante completo y línea, reabrir,
  monto parcial, quitar una fila, fila repetida, compartido entre dos bienes, completo + línea del
  mismo comprobante, monto 0, modificar solo la marca). Confirmar que `CONCEPTOS_COMPRAS_BIENES_USO`
  no cambió. Dejar los datos como estaban o anotar qué quedó.
> Limpieza 2026-11-13 (ok del desarrollador): `E.S001` con póliza, tipo de póliza, factura texto,
> marca y tipo de comprobante en NULL (factura de compra y garantía ya en NULL); comprobantes
> asociados de `E.S001` y `E.S002` borrados. `CONCEPTOS_COMPRAS_BIENES_USO` siguió en 0 filas.
> **Quedó en DESARROLLO:** `E.S002` con `COD_TIPO_COMPROBANTE_DEP = 1073742123` (cargado a mano por el
> desarrollador) y los artículos de prueba `P6396-BU` (alta parcial), `P6396-BU2` (con sus 2 filas en
> `BIENES_USO_COMP_ASOCIADOS`), `P6396-BC` y `P6396-SV`.

- [x] 5.3 Conservación de columnas: correr `db-scripts/articulos/datos-prueba/poliza-bien-uso.sql`
  (`POLIZA`, `TIPO_POLIZA` y `FACTURA` en `E.S001`), abrir y guardar `E.S001` desde el formulario y
  verificar que las tres columnas se conservan; elegir otro `sel_tipo_comprobante` y verificar que
  `COD_TIPO_COMPROBANTE_DEP` cambia; verificar que `COD_EMPLEADO_RESPONSABLE` se sigue grabando. Al
  terminar, correr la limpieza comentada del mismo archivo. Reabrir y ver el tipo elegido en
  `sel_tipo_comprobante` (requiere 4.7; repetir la prueba 4 de la guía de pruebas manuales).
- [x] 5.4 Alta de un artículo `Bienes de cambio` y de uno `Servicios`: sin cambios de comportamiento y
  sin los controles nuevos visibles.

## 6. Despliegue en el cliente

> 2026-11-13: tildada a pedido del desarrollador **sin ejecutar el chequeo** (la base de
> Inmobiliaria de Cortes no está registrada en `firebird-clientes`). Hacerlo antes de aplicar los
> scripts en el cliente.

- [x] 6.1 Antes de desplegar en la base de Inmobiliaria de Cortes (registrarla en `firebird-clientes` o
  pedírselo a soporte): verificar que no existen `BIENES_USO.GARANTIA_HASTA` ni
  `BIENES_USO_COMP_ASOCIADOS`, contar los bienes con `COD_COMPROBANTE_PROVEEDOR` cargado (el formulario
  los va a mostrar y conservar) y confirmar que `PROC_GRABAR_BIENES_DE_USO_WEB` y `PROC_GET_BIEN_USO`
  tienen la misma firma que en DESARROLLO antes del cambio. Si algo difiere, frenar y resolver con el
  desarrollador. Dejar el resultado anotado en esta task.

## 7. Testing

- [x] 7.1 Testing automatizado (Playwright): `articulos` ya está en `playwright/formularios.json`; el
  ritual smoke genérico lo cubre, sin spec propio. Correr
  `npm test -- -g "1111111731-articulos abre" --project=DESARROLLO` y verificar que pasa.
- [x] 7.2 ~~Testing con Claude in Chrome~~ — descartada el 2026-11-13 por decisión del desarrollador:
  los buscadores, la multiselección, la edición de celdas y el aviso de fila repetida se prueban a
  mano con `docs/explorations/74905-articulos-nro-comp-compra-guia-pruebas-manuales.md` (cubre
  5.1–5.4 y 7.3). Finalmente las pruebas 6–8 (alta, otras agrupaciones, visual) se corrieron con
  Claude in Chrome el 2026-11-13, a pedido del desarrollador; ahí apareció la corrección 4.8.
- [x] 7.3 Verificación manual (confirmada por el desarrollador 2026-11-13 sobre las capturas de
  Claude in Chrome; la columna Fecha muestra el valor crudo `AAAA-MM-DDT00:00:00`, aceptado): que la factura, la garantía, los botones y la grilla se vean bien en la
  pestaña "Información para Amortización" (ancho, columnas legibles, en pantalla chica). Requiere
  confirmación del desarrollador (con captura o descripción explícita).
