# Tasks

## 1. Base de datos

- [x] 1.1 Aplicar `db-scripts/cierre_comprobantes_proveedores/pendientes/PROC_CERRAR_COMP_PROV_FILTRO.sql` en DESARROLLO (flujo de confirmación de `jkmate-apply`). Verificar con `extract_ddl` (procedure `PROC_CERRAR_COMP_PROV_FILTRO`) que existe con parámetros `P_FILTRO`, `P_COD_USUARIO` y salidas `RESULTADO`, `MENSAJE_ERROR`, `CANT_CERRADOS`, `CANT_OMITIDOS`, y mover el script a `aplicados/AAAAMMDD-PROC_CERRAR_COMP_PROV_FILTRO.sql` con su encabezado de trazabilidad
- [x] 1.2 Probar el SP sin cerrar datos reales: `SELECT * FROM PROC_CERRAR_COMP_PROV_FILTRO(NULL, 1)` y `SELECT * FROM PROC_CERRAR_COMP_PROV_FILTRO(-1, 1)` devuelven `RESULTADO = 0` con `MENSAJE_ERROR`. Verificar con `firebird-desarrollo`
- [x] 1.3 Aplicar `db-scripts/cierre_comprobantes_proveedores/pendientes/PROC_GET_TIPOS_COMP_CIERRE_PROV.sql` en DESARROLLO, en el mismo grupo de confirmación de `jkmate-apply`. Verificar que `SELECT * FROM PROC_GET_TIPOS_COMP_CIERRE_PROV` devuelve los mismos tipos que hoy lista `#tipoComprobante` (unos 20, sin repetidos, sin Factura, Nota de crédito ni Nota de débito) y mover el script a `aplicados/`

## 2. Webservices y dependencias

- [x] 2.1 Crear el webservice con `crear_webservice_desde_procedure` (`nombreProcedure`: `PROC_CERRAR_COMP_PROV_FILTRO`, linkeado a 100841196) y confirmar con `consultar_parametros_webservice` los nombres registrados de sus parámetros (`P_FILTRO`, `P_COD_USUARIO`). Verificar que la respuesta trae `exitoso: true`
- [x] 2.2 Mostrar al desarrollador la tabla de webservices a linkear (`PROC_LLENAR_TABLA_TEMP_FILTRO`, `getCompProvPendientes`, `getDetalleCompProveedor`) y, con su ok explícito, linkearlos con `linkear_webservice_formulario`. Confirmar con `consultar_parametros_webservice` que `PROC_LLENAR_TABLA_TEMP_FILTRO` registra el parámetro `CLAVES`. Verificar que figuren en `dependencias/dependencias.json` después de compilar

## 3. Estructura: tipo de comprobante y grilla

- [x] 3.0 Pasar `#tipoComprobante` (100842778) a SELECT AJAX con `modificar_control`: `COD_TIPO_CONTROL: 17`, `DATASET: select * from PROC_GET_TIPOS_COMP_CIERRE_PROV`, `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` en `TIPO_COMPROBANTE`. Si la tool rechaza el cambio de tipo, usar `eliminar_control` y `crear_control` con `ID: tipoComprobante` dentro de `CONTROL_FORM_100842776`, y anotar el ID nuevo
- [x] 3.1 Agregar a `GRILLA_LISTADO_COMPROBANTES_PROV` (100842785) la columna `COD_COMPROBANTE_PROVEEDOR` con `agregar_columna_grilla`: `CLAVE_PRIMARIA = 1`, `OCULTA = 1`, `EDITABLE = 0`, título "Cod. comprobante"
- [x] 3.2 Cambiar `MULTISELECCION` a 1 en `GRILLA_LISTADO_COMPROBANTES_PROV` con `modificar_control`
- [x] 3.3 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.json`. Verificar:
  - `100842785` muestra `"MULTISELECCION": 1` y la columna nueva con `CLAVE_PRIMARIA: 1` y `OCULTA: 1`.
  - `tipoComprobante` muestra `"COD_TIPO_CONTROL": 17` y el `DATASET` con `PROC_GET_TIPOS_COMP_CIERRE_PROV` (decodificarlo si viene en base64).

## 4. Eventos

Cada evento se edita escribiendo el código completo en el `.js` y releyéndolo contra el original. No se usa append.

- [x] 4.1 En `eventos/100841196-FORM_SCRIPTS.js`, conservar `objDatosProveedor` y los dos `blur` existentes, y agregar:
  - `consultarComprobantes()`, con la lógica de `BTNCONSULTAR_CLICK` corregida: IDs `#checkTipoComprobante`, `#tipoComprobante` (`.val()`), `#checkDesde`, `#checkHasta`; corta con `BSAlert` si una fecha tildada está vacía; si no hay resultados, `limpiarGrilla` de las dos grillas, oculta `GRILLA_INFERIOR` y avisa; los errores van por `BSAlert`.
  - `obtenerSeleccionados()`, que normaliza `FuncionesGrillas.seleccionado("GRILLA_LISTADO_COMPROBANTES_PROV")` a un array de `COD_COMPROBANTE_PROVEEDOR`.
  - Verificar releyendo el archivo completo que siguen las tres piezas originales.
- [x] 4.1b Revisar en la vista previa que `.prop("disabled")` de `eventos/100841196-FORM_ONLOAD.js` y de `eventos/100841196-100842777-CHECKTIPOCOMPROBANTE_CHANGE.js` deshabilita el SELECT AJAX. Si no lo hace, reescribir esos eventos con la API de `JKSelectInstances["tipoComprobante"]`. Al destildar el check, además, limpiar la selección. Verificar que, con el check destildado, el control no se puede usar y no queda un tipo elegido
- [x] 4.2 Reemplazar el cuerpo de `eventos/100841196-100842784-BTNCONSULTAR_CLICK.js` por la llamada a `consultarComprobantes()`. Verificar en la vista previa que con "Orden de compra" y 01/02/2024 la grilla solo trae ese tipo y esa fecha, y que con Desde tildado y vacío aparece el aviso
- [x] 4.3 Reescribir `eventos/100841196-100842787-BTNVERDETALLE_CLICK.js`:
  - Sin selección: `BSAlert` y `return`.
  - Más de una fila: `BSAlert("Seleccionó N comprobantes; para ver el detalle seleccione solo uno")` y `return`.
  - Una fila: `getDetalleCompProveedor` con el código; la fila se ubica con `buscarFila`.
  - Los errores van por `BSAlert`.
  - Verificar los tres casos en la vista previa.
- [x] 4.4 Reescribir `eventos/100841196-100842789-CONTROL_FORM_100842789_CLICK.js`:
  - Sin selección: `BSAlert`.
  - Más de 4000 filas: `BSAlert` con el tope.
  - Si no, `BSConfirm` con la cantidad. Al aceptar, `PROC_LLENAR_TABLA_TEMP_FILTRO` (`CLAVES` = códigos unidos por `|`) y, en su callback, `PROC_CERRAR_COMP_PROV_FILTRO` (`FILTRO` devuelto, `_cod_usuario`).
  - Con `RESULTADO = 1`: `BSAlert` con `CANT_CERRADOS` (y `CANT_OMITIDOS` si es mayor a 0), ocultar `GRILLA_INFERIOR` y llamar a `consultarComprobantes()`.
  - Con `RESULTADO = 0` o con error: `BSAlert` y no recargar.
  - Verificar en la vista previa con 2 comprobantes de prueba que desaparecen de la grilla, y con `firebird-desarrollo` que `TABLA_TEMPORAL_FILTRO` no tiene filas del `FILTRO` usado.
- [x] 4.5 Ejecutar `compilar_y_previsualizar` y esperar `exitoso: true`. Releer en frío los `.js` de `eventos/` (esta instancia no proyecta el JS de los eventos en `form.html`) y buscar `consultarComprobantes`, `PROC_CERRAR_COMP_PROV_FILTRO` y `#checkDesde`
- [x] 4.6 Agregar al final de `eventos/100841196-FORM_ONLOAD.js` `FuncionesGrillas.modoMultiseleccion(true, "GRILLA_LISTADO_COMPROBANTES_PROV")`: la compilación no emite `data-multiseleccion` y la grilla quedaba con selección simple. El desarrollador verificó en la vista previa que se pueden tildar varias filas y que el cierre envía todas las claves

## 5. Verificación integrada

- [x] 5.1 Testing automatizado (Playwright): `cierre_comprobantes_proveedores` (100841196) ya está en `playwright/formularios.json`, así que lo cubre el ritual smoke genérico y no hay spec nuevo. Correr `npm test -- -g "cierre_comprobantes_proveedores"` y verificar que pasa
  - Resultado (2026-11-03): el formulario abre en DESARROLLO (sesión como PGAONA). El único error del ritual es `pageerror: google is not defined`, que viene de la plataforma: `api/cMapJKMT.js:241` instancia `cMapsJKMT` al cargar y usa `google.maps` sin que esté cargado Google Maps. No tiene que ver con este change. El desarrollador la dio por cumplida con esta nota; el arreglo de `cMapJKMT.js` o de la carga de Google Maps en DESARROLLO queda pendiente, fuera del change.
- [x] 5.2 Testing con Claude in Chrome contra DESARROLLO, recorriendo el flujo completo:
  - Filtros por tipo y por fechas.
  - Tildar 3 filas: Ver detalle avisa; cerrar con confirmación y comprobar que se recarga la grilla.
  - Cerrar un comprobante que ya está cerrado (con dos pestañas) y comprobar que se informa como omitido.
  - Detallar en la task lo que se ejercitó.
  - Ejercitado (2026-11-03): lo hizo el desarrollador a mano en la vista previa de DESARROLLO, con capturas, en lugar de Claude in Chrome.
    - Filtro "Orden de compra" y filtro Desde 01/04/2025.
    - Selector de tipo gris y vacío al destildar el check.
    - 4 filas tildadas: Ver detalle avisa "Seleccionó 4 comprobantes…".
    - Cierre de varios comprobantes: `PROC_LLENAR_TABLA_TEMP_FILTRO` recibe `CLAVES: "74896|74898|75035|75041|75045"` y la grilla se recarga.
    - Mismo comprobante cerrado desde dos pestañas: la segunda informa "Se cerraron 0 comprobantes. Se omitieron 1 que ya no se podían cerrar".
    - Montos con `jk_Numero` en las dos grillas.
- [x] 5.3 Verificación manual, con captura del desarrollador: la grilla muestra las casillas de multiselección y el contador "N filas seleccionadas" del pie, y la columna `COD_COMPROBANTE_PROVEEDOR` no es visible

## 6. Formato de montos en las grillas

- [x] 6.1 Con `modificar_columna_grilla`:
  - `GRILLA_LISTADO_COMPROBANTES_PROV` (100842785), órdenes 6, 7 y 8 (Neto, IVA, Total): `COD_TIPO_CONTROL: 1` y `CLASE: jk_Numero`.
  - `GRILLA_INFERIOR` (100842788), órdenes 4 y 5 (Precio Unitario, Importe): `CLASE: jk_Numero`.
  - No tocar Cantidad ni Cant. Pendiente.
- [x] 6.2 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.json`: `CONTROL_GRID_100842785_6/7/8` y `CONTROL_GRID_100842788_4/5` con `"CLASE": "jk_Numero"`, ninguna con `jk_Moneda`, y las de 100842785 con `"COD_TIPO_CONTROL": 1`
- [x] 6.3 Verificación manual en la vista previa, con captura del desarrollador: los montos de las dos grillas se ven con el separador del cliente

## Workflow follow-up

- Archivar el change con `jkmate-archive` después de la revisión, y comentar o cerrar la tarea #6570.
