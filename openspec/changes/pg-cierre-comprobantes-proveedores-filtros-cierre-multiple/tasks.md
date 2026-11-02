# Tasks

## 1. Base de datos

- [ ] 1.1 Aplicar `db-scripts/cierre_comprobantes_proveedores/pendientes/PROC_CERRAR_COMP_PROV_FILTRO.sql` en DESARROLLO (flujo de confirmación de `jkmate-apply`). Verificar con `extract_ddl` (procedure `PROC_CERRAR_COMP_PROV_FILTRO`) que existe con parámetros `P_FILTRO`, `P_COD_USUARIO` y salidas `RESULTADO`, `MENSAJE_ERROR`, `CANT_CERRADOS`, `CANT_OMITIDOS`, y mover el script a `aplicados/AAAAMMDD-PROC_CERRAR_COMP_PROV_FILTRO.sql` con su encabezado de trazabilidad
- [ ] 1.2 Probar el SP sin cerrar datos reales: `SELECT * FROM PROC_CERRAR_COMP_PROV_FILTRO(NULL, 1)` y `SELECT * FROM PROC_CERRAR_COMP_PROV_FILTRO(-1, 1)` devuelven `RESULTADO = 0` con `MENSAJE_ERROR`. Verificar con `firebird-desarrollo`

## 2. Webservices y dependencias

- [ ] 2.1 Crear el webservice con `crear_webservice_desde_procedure` (`nombreProcedure`: `PROC_CERRAR_COMP_PROV_FILTRO`, linkeado a 100841196) y confirmar con `consultar_parametros_webservice` los nombres registrados de sus parámetros (`P_FILTRO`, `P_COD_USUARIO`). Verificar que la respuesta trae `exitoso: true`
- [ ] 2.2 Mostrar al desarrollador la tabla de webservices a linkear (`PROC_LLENAR_TABLA_TEMP_FILTRO`, `getCompProvPendientes`, `getDetalleCompProveedor`) y, con su ok explícito, linkearlos con `linkear_webservice_formulario`. Confirmar con `consultar_parametros_webservice` que `PROC_LLENAR_TABLA_TEMP_FILTRO` registra el parámetro `CLAVES`. Verificar que figuren en `dependencias/dependencias.json` después de compilar

## 3. Estructura de la grilla

- [ ] 3.1 Agregar a `GRILLA_LISTADO_COMPROBANTES_PROV` (100842785) la columna `COD_COMPROBANTE_PROVEEDOR` con `agregar_columna_grilla`: `CLAVE_PRIMARIA = 1`, `OCULTA = 1`, `EDITABLE = 0`, título "Cod. comprobante"
- [ ] 3.2 Cambiar `MULTISELECCION` a 1 en `GRILLA_LISTADO_COMPROBANTES_PROV` con `modificar_control`
- [ ] 3.3 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.json`. Buscar `100842785`: tiene que mostrar `"MULTISELECCION": 1` y la columna nueva con `CLAVE_PRIMARIA: 1` y `OCULTA: 1`

## 4. Eventos

Cada evento se edita escribiendo el código completo en el `.js` y releyéndolo contra el original. No se usa append.

- [ ] 4.1 En `eventos/100841196-FORM_SCRIPTS.js`, conservar `objDatosProveedor` y los dos `blur` existentes, y agregar:
  - `consultarComprobantes()`, con la lógica de `BTNCONSULTAR_CLICK` corregida: IDs `#checkTipoComprobante`, `#tipoComprobante` (`.val()`), `#checkDesde`, `#checkHasta`; corta con `BSAlert` si una fecha tildada está vacía; si no hay resultados, `limpiarGrilla` de las dos grillas, oculta `GRILLA_INFERIOR` y avisa; los errores van por `BSAlert`.
  - `obtenerSeleccionados()`, que normaliza `FuncionesGrillas.seleccionado("GRILLA_LISTADO_COMPROBANTES_PROV")` a un array de `COD_COMPROBANTE_PROVEEDOR`.
  - Verificar releyendo el archivo completo que siguen las tres piezas originales.
- [ ] 4.2 Reemplazar el cuerpo de `eventos/100841196-100842784-BTNCONSULTAR_CLICK.js` por la llamada a `consultarComprobantes()`. Verificar en la vista previa que con "Orden de compra" y 01/02/2024 la grilla solo trae ese tipo y esa fecha, y que con Desde tildado y vacío aparece el aviso
- [ ] 4.3 Reescribir `eventos/100841196-100842787-BTNVERDETALLE_CLICK.js`:
  - Sin selección: `BSAlert` y `return`.
  - Más de una fila: `BSAlert("Seleccionó N comprobantes; para ver el detalle seleccione solo uno")` y `return`.
  - Una fila: `getDetalleCompProveedor` con el código; la fila se ubica con `buscarFila`.
  - Los errores van por `BSAlert`.
  - Verificar los tres casos en la vista previa.
- [ ] 4.4 Reescribir `eventos/100841196-100842789-CONTROL_FORM_100842789_CLICK.js`:
  - Sin selección: `BSAlert`.
  - Más de 4000 filas: `BSAlert` con el tope.
  - Si no, `BSConfirm` con la cantidad. Al aceptar, `PROC_LLENAR_TABLA_TEMP_FILTRO` (`CLAVES` = códigos unidos por `|`) y, en su callback, `PROC_CERRAR_COMP_PROV_FILTRO` (`FILTRO` devuelto, `_cod_usuario`).
  - Con `RESULTADO = 1`: `BSAlert` con `CANT_CERRADOS` (y `CANT_OMITIDOS` si es mayor a 0), ocultar `GRILLA_INFERIOR` y llamar a `consultarComprobantes()`.
  - Con `RESULTADO = 0` o con error: `BSAlert` y no recargar.
  - Verificar en la vista previa con 2 comprobantes de prueba que desaparecen de la grilla, y con `firebird-desarrollo` que `TABLA_TEMPORAL_FILTRO` no tiene filas del `FILTRO` usado.
- [ ] 4.5 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.html`: buscar `consultarComprobantes`, `PROC_CERRAR_COMP_PROV_FILTRO` y `#checkDesde` en el script generado

## 5. Verificación integrada

- [ ] 5.1 Testing automatizado (Playwright): `cierre_comprobantes_proveedores` (100841196) ya está en `playwright/formularios.json`, así que lo cubre el ritual smoke genérico y no hay spec nuevo. Correr `npm test -- -g "cierre_comprobantes_proveedores"` y verificar que pasa
- [ ] 5.2 Testing con Claude in Chrome contra DESARROLLO, recorriendo el flujo completo:
  - Filtros por tipo y por fechas.
  - Tildar 3 filas: Ver detalle avisa; cerrar con confirmación y comprobar que se recarga la grilla.
  - Cerrar un comprobante que ya está cerrado (con dos pestañas) y comprobar que se informa como omitido.
  - Detallar en la task lo que se ejercitó.
- [ ] 5.3 Verificación manual, con captura del desarrollador: la grilla muestra las casillas de multiselección y el contador "N filas seleccionadas" del pie, y la columna `COD_COMPROBANTE_PROVEEDOR` no es visible

## Workflow follow-up

- Archivar el change con `jkmate-archive` después de la revisión, y comentar o cerrar la tarea #6570.
