# Tasks

## 1. Grilla multiselección

- [x] 1.1 Con `modificar_control` sobre `GRIDFORMS` (`COD_PROCESO_SISTEMA_CONTROL` 100381501) fijar
  `MULTISELECCION = 1`. Verificar: llamar a `compilar_y_previsualizar` (`exitoso: true`) y, en una
  relectura en frío de `form.json`, encontrar `"MULTISELECCION": 1` en `GRIDFORMS`.
- [x] 1.2 La propiedad no llega al `form.html` compilado y `FuncionesGrillas` la lee de
  `$("#GRIDFORMS").data("multiseleccion")`: en `cargarGrid()` (`FORM_SCRIPTS.js`) llamar a
  `FuncionesGrillas.modoMultiseleccion(true, "GRIDFORMS")` antes de `llenarGrilla`, como hacen
  `ordenescompra` y `administradorAsientosVentas`. Verificar en preview junto con 5.2.

## 2. Asignar Proveedor multiselección

- [x] 2.1 En `eventos/100385023-FORM_SCRIPTS.js`, agregar las funciones del recorrido secuencial
  (Decisiones 1 y 3 de `design.md`): resolver índices desde `FuncionesGrillas.seleccionado('GRIDFORMS')`
  (array), saltear filas con `COD_COMPROBANTE_PROVEEDOR` no nulo, abrir `Get_Convenio_Articulo` por
  fila, aplicar `CONVENIO`/`PROVEEDOR`/`COD_CONVENIO_PRESTADOR`/`COD_PROVEEDOR`/`PRECIO_COSTO` a la
  grilla después de cada selección, registrar las canceladas y mostrar el resumen con `BSAlert`.
  Si el browser no trae convenios para un artículo, registrarlo como "sin convenio" y seguir con
  la fila siguiente (callback de no encontrado de `BrowsersJKMT.Ejecutar`).
  Verificar: en preview, tres filas seleccionadas (una con orden) abren el browser dos veces y el
  resumen lista la salteada.
- [x] 2.2 Mover la propagación de una sola fila ("Desea añadir el mismo proveedor a los demás
  artículos?") a una función en `FORM_SCRIPTS.js` que se llame solo si se seleccionó exactamente una
  fila. Agregar control de `resultados.length > 0` en `Get_Datos_ArticuloxConvenio` e informar los
  artículos no asignados. Verificar: en preview, con una fila se ve el confirm y con dos no; un
  artículo fuera del convenio queda sin cambios y no da error en consola.
- [x] 2.3 Reemplazar el cuerpo de `eventos/100385023-100381503-CONTROL_FORM_100381503_CLICK.js` para
  que valide la selección ("Seleccione al menos una fila") y delegue a las funciones de 2.1/2.2, con
  el código anterior comentado con fecha. Verificar: en preview, sin selección se muestra el aviso y
  no se abre el browser.

## 3. Guardar Cambios

- [x] 3.1 En `eventos/100385023-100381505-CONTROL_FORM_100381505_CLICK.js`, mover la validación de
  `ddlTipCom`/`ddlTal` antes del loop de `Actualizar_Convenio_Art_sep`. Mostrar todos los
  `NRO_COMPROBANTE` que devuelve `Insertar_Orden_Serv_Sep` (aviso propio si viene vacío) y cambiar
  `alert` por `BSAlert`. Verificar: en preview, sin talonario no se graba nada (con `SELECT` por
  `firebird-desarrollo` sobre `SERVICIO_SEPELIO_ARTICULOS` del servicio de prueba: sin cambios). Con dos
  proveedores, el aviso lista dos números y en `COMPROBANTES_PROVEEDORES` hay dos órdenes nuevas con
  `OBSERVACIONES` 'ORDEN GENERADA DESDE SERVICIO SEPELIO<cod>'.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `reasignar_articulos` ya está en `playwright/formularios.json`: lo cubre el smoke genérico y
  no hay spec que escribir. Correr `npm test -- -g "reasignar_articulos"` y verificar que pase.

## 5. Verificación manual

- [x] 5.1 El desarrollador, contra DESARROLLO y con un servicio de sepelio que tenga al menos tres
  artículos asignables sin orden, ejercita: selección múltiple con convenio único (autoselección) y
  con varios convenios, cancelación intermedia, fila con orden en la selección, propagación con una
  sola fila y Guardar con dos proveedores. Confirma qué vio en cada caso, con capturas o
  describiéndolo.
  (2026-10-01: verificado por el desarrollador en el entorno de testing del cliente, no en
  DESARROLLO. Guardar generó C-0001-00000012 y C-0001-00000013, una orden por proveedor.)
- [x] 5.2 El desarrollador confirma, con captura o describiendo lo que vio, que los checkboxes de
  multiselección de `GRIDFORMS` se ven bien y que el resumen se lee claro.
