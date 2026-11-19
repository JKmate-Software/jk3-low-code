# Preferencias de formularios Low-Code JK3

Reglas de diseño propias de este proyecto (el único que trabaja con formularios JakeMate): qué
control usar, qué validar, y patrones de eventos/JS, grillas, SPs y mensajes al usuario. Se leen
al decidir qué control crear o qué validar (`jkmate-propose`, `jkmate-apply`).

**Qué no está acá** (no se duplica; consultarlo en su fuente):

- Flujo del VFS, compilación, layout con `RESPONSIVE`, red con `WebserviceJKMT`/`WebapiJKMT`,
  `onSelectItem` en SELECTDATASET, seguridad de datos → `CLAUDE.md` del repo y `AGENTS.md` del
  formulario.
- Estilo y API del JS de eventos, naming de webservices/browsers, grillas (`FuncionesGrillas`,
  `ONPINTARCELDA`) → `convenciones-jkmate:jk3-javascript-conventions`.
- Naming de SPs/tablas, contrato `RESULTADO`/`MENSAJE_ERROR`, tipos de dato →
  `convenciones-jkmate:firebird-conventions`.

**Precedencia:** en este repo, una regla de este archivo prevalece sobre el plugin
`convenciones-jkmate`; si lo contradice, la regla lo dice explícitamente en "Excepción" o "Por qué".

**Alcance:** `proyecto` (queda acá) o `candidata a plugin` (solo reglas de JavaScript que valdrían
para `jk3-javascript-conventions`; una vez llevadas al plugin, la regla se reemplaza por una
referencia).

**Formato de cada regla:**

```markdown
### <ÁREA>-<NN> — <título corto>
- Regla: siempre / nunca … (verificable, sin ambigüedad)
- Por qué: motivo real (bug, rendimiento, UX, pedido de cliente)
- Ejemplo real: <codProceso-nombre>, control/evento <ID>
- Excepción: cuándo no aplica (o "ninguna")
- Cómo verificar: qué mirar (COD_TIPO_CONTROL en form.json, evento en eventos/, etc.)
- Alcance: proyecto | candidata a plugin
```

Prefijos de área: `CTRL`, `VAL`, `EVT`, `GRID`, `BD`, `UX`. Los números no se reutilizan: una
regla dada de baja queda tachada con su motivo.

## Controles

### CTRL-01 — Desplegables siempre SELECT AJAX
- Regla: todo desplegable cuyos datos salen de la BD se crea como SELECT AJAX
  (`COD_TIPO_CONTROL` 17), con su `DATASET` apuntando a un SP. Nunca SELECT 2 (16). SELECT (15)
  solo en la excepción. Si al trabajar sobre un formulario se encuentra un 16, o un 15 que no
  entra en la excepción, se sugiere al desarrollador cambiarlo (no se cambia sin su ok).
- Por qué: la lista se llena desde la BD (ver BD-01); el SELECT AJAX está preparado para que lo
  inspeccione el personal de atención al cliente, es el más óptimo y es el que usa todo el
  sistema.
- Ejemplo real: `100385020-generar_traslado_anticipo_cl`, controles `ddlTipCom` (100381466,
  dataset `PROC_GET_TIPO_COMP_X_TCUSUMOD`) y `ddlTal` (100381467, dataset
  `PROC_GET_TALONARIOS_ACT_X_TC`, filtrado por `COD_TIPO_COMPROBANTE`).
- Excepción: SELECT (15) cuando los elementos se agregan "a mano": lista fija, de pocos
  elementos, que nunca cambia, con opciones escritas en el JS del formulario. Ejemplo:
  `1000110381-baja_comprobantes_proveedores`, `selectTipoComprobante` (100842753), con Factura /
  Nota de crédito / Nota de débito cargadas en `eventos/1000110381-FORM_ONLOAD.js`. SELECT 2 (16)
  no tiene excepción.
- Cómo verificar: buscar `"COD_TIPO_CONTROL": 15` y `16` en `form.json`. Un 16 siempre se
  señala. Un 15 se señala si tiene `DATASET` o si sus opciones las carga un webservice; no se
  señala si están escritas fijas en `eventos/` (p. ej. `.append("<option ...>")` en
  `FORM_ONLOAD`). En un 17, `DATASET` viene en base64 (decodificarlo para ver el SP) y sus eventos
  usan `onSelectItem`, no `change`.
- Alcance: proyecto

### CTRL-02 — Números con `jk_Numero`, importes con `jk_Moneda` (excluyentes)
- Regla: todo control fuera de grilla que muestra un número lleva en `CLASE` `jk_Numero`; si es
  un importe de moneda lleva `jk_Moneda` en su lugar. Las dos clases son excluyentes: nunca ambas
  en el mismo control. Las clases son nuevas y muchos formularios todavía no las usan: al
  trabajar sobre cualquier formulario, se señalan los controles numéricos sin clase y se propone
  actualizarlos (prioridad alta), sin cambiarlos sin ok del desarrollador. Columnas de grilla:
  ver GRID-02.
- Por qué: el separador decimal varía según el cliente y estas clases lo resuelven; `jk_Moneda`
  agrega además el símbolo de la moneda.
- Ejemplo real: `1002011641-generar_orden_compra`, `lblTotal` (100202469, STATIC) con
  `"CLASE": "jk_Moneda"`.
- Excepción: ninguna.
- Cómo verificar: en `form.json`, ningún control tiene `jk_Numero` y `jk_Moneda` juntas; los
  controles que muestran números o importes tienen una de las dos. En `form.html` la clase
  aparece en el tag del control (`class="... jk_Moneda"`).
- Alcance: proyecto

### CTRL-03 — INPUT INT solo para códigos y cantidades enteras
- Regla: los números con formato (importes, decimales) nunca van en INPUT INT
  (`COD_TIPO_CONTROL` 24), ni en controles ni en columnas de grilla; se usa INPUT TEXT (1) con
  `jk_Numero` o `jk_Moneda` según corresponda (CTRL-02; en grilla, solo `jk_Numero`, GRID-02).
  Si se encuentra un 24 fuera de la excepción, se sugiere cambiarlo (no se cambia sin ok).
- Por qué: el formato numérico (separador decimal según el cliente) lo resuelven las clases
  `jk_Numero`/`jk_Moneda` sobre un INPUT TEXT.
- Ejemplo real: a corregir: `111161049-imputacion_comprobantes_compras`, columnas de importes de
  tipo 24 (`CONTROL_GRID_111161068_5` Saldo, `CONTROL_GRID_111161072_27` Monto cuota,
  `CONTROL_GRID_111161279_26` Total original, entre otras).
- Excepción: códigos/IDs y cantidades enteras siguen en INPUT INT, sin clase numérica (no
  llevan separador de miles). Ejemplos: `1002011641-generar_orden_compra`, columnas
  `CONTROL_GRID_100202412_34` (Código) y `_43` (COD_PROVEEDOR); `1111111704-imputyfacturacion`,
  control `CantidadAddCuotas` (Cant de periodos de emision).
- Cómo verificar: buscar `"COD_TIPO_CONTROL": 24` en `form.json` y revisar por título/campo que
  sea un código o una cantidad entera; si es un importe o un decimal, se señala.
- Alcance: proyecto

## Validaciones

_Sin reglas todavía._

## Eventos/JS

### EVT-01 — No formatear números por código
- Regla: nunca formatear números o importes en JS para mostrarlos (`formatearNumero`,
  `formatearNumeroinicio`, `toLocaleString`, `accounting.formatMoney`, armar HTML con el número
  formateado en `ONPINTARCELDA`, etc.), ni parsearlos al leerlos (`parseFloat(formatearNumero(...))`
  en `ONOBTENERVALOR`). El formato lo dan las clases `jk_Numero`/`jk_Moneda` (CTRL-02, GRID-02):
  el JS escribe el valor numérico sin formato y `.val()` de un control con la clase devuelve el
  número sin formato. Si se encuentra formateo o parseo por código, se sugiere reemplazarlo por la
  clase (no se cambia sin ok).
- Por qué: el separador decimal varía según el cliente y lo resuelven las clases; el formateo por
  código queda fijo a una configuración (p. ej. `toLocaleString('es-Ec')` en
  `100841200-consulta_saldos`).
- Ejemplo real: `1002011641-generar_orden_compra`, `eventos/1002011641-100202412-ORDENES_COMPRAS_ONPINTARCELDA.js`:
  los `return formatearNumeroinicio(...)` quedaron comentados y las columnas usan `jk_Numero`.
  A corregir: `100841200-consulta_saldos` (`formatearSaldo` en `FORM_SCRIPTS.js:6`, usado en
  `BTNLISTAR_CLICK.js`), `111161049-imputacion_comprobantes_compras`
  (`GRILLA_COMP_SIM_IMPUTAR_ONPINTARCELDA.js`), `1111111704-imputyfacturacion`
  (`GRILLACUOTAS_ONPINTARCELDA.js`, `GRDDEVENGAMIENTO_ONPINTARCELDA.js`, y el parseo en
  `CONTROL_GRID_11096_11/12/16_ONOBTENERVALOR.js`).
- Excepción: redondear antes de escribir el valor (p. ej. `toFixed(2)`) sí se hace, porque la
  clase solo formatea, no redondea. Ejemplo: `1002011641-generar_orden_compra`,
  `eventos/1002011641-FORM_SCRIPTS.js:552-553` (`total.toFixed(2)` antes de `$("#lblTotal").val(total)`).
- Cómo verificar: en `eventos/*.js`, buscar `formatearNumero`, `toLocaleString`,
  `Intl.NumberFormat`, `formatMoney`, y `parseFloat` sobre valores leídos de un control con
  `jk_Numero`/`jk_Moneda`. Un `toFixed` que solo redondea no se señala.
- Alcance: proyecto

### EVT-02 — Un objeto de parámetros por cada llamada (webservice / browser)
- Regla: nunca reutilizar el mismo objeto de parámetros en dos llamadas distintas
  (`WebserviceJKMT.Ejecutar`, `CallWebService`, `BrowsersJKMT.Iniciar`). Cada llamada recibe su
  propio objeto, armado solo con los parámetros que declara ese webservice o browser. Si la
  segunda llamada necesita los mismos valores que la primera (p. ej. un browser que se abre en el
  callback de un webservice), se copian del objeto de la primera llamada, no se vuelven a leer de
  la pantalla.
- Por qué: el objeto que se pasa a una llamada puede volver con propiedades agregadas, y la
  siguiente llamada termina enviando valores que no declara; además, releer la pantalla en el
  callback puede tomar un valor que el usuario cambió mientras corría la primera llamada.
- Ejemplo real: `1000010134-ConsultaMostradorServiciosSociales`, `eventos/1000010134-FORM_SCRIPTS.js`,
  `buscarPorCodigoExterno()`: `parametrosBusqueda` para el webservice
  `PROC_LIST_CONFIG_X_COD_EXTERNO` y `parametrosBrowser` (copiado de `parametrosBusqueda`) para el
  browser `BROW_PROC_LIST_CONFIG_X_COD_EXTERNO` (ticket 75388).
- Excepción: ninguna.
- Cómo verificar: en `eventos/*.js`, que la variable pasada como segundo argumento a
  `WebserviceJKMT.Ejecutar`/`CallWebService`/`BrowsersJKMT.Iniciar` no se pase también a otra
  llamada.
- Alcance: candidata a plugin

### EVT-03 — Fechas: se muestran DD/MM/YYYY y se envían YYYY-MM-DD
- Regla: una fecha que llega de un webservice se muestra con
  `moment(valor).format("DD/MM/YYYY")`, siempre controlando antes que haya valor: sin fecha, la
  celda o el control quedan vacíos (nunca "Invalid date"). En grillas se formatea por defecto en
  `ONPINTARCELDA` (`if (valor) return moment(valor).format("DD/MM/YYYY");`), que cambia solo lo
  que se ve y deja intacto el dato de la fila. Una fecha que se envía a un SP va siempre como
  `moment($("#CONTROL").val(), "DD/MM/YYYY").format("YYYY-MM-DD")`.
- Por qué: el webservice devuelve fechas ISO (`2026-01-01T00:00:00`), ilegibles para el usuario.
  Si se formatea el dato de la fila en vez de lo que se ve, la fila queda con un texto: ordenar
  por la columna ordena como texto (`01/12` antes que `02/01`) y quien lea el valor para
  mandarlo a un SP o exportarlo recibe la fecha formateada.
- Ejemplo real: `1002011621-movimientosfondos`: para mostrar,
  `eventos/1002011621-111122718-GRIDCHEQUECUENTA_ONPINTARCELDA.js`; para enviar,
  `eventos/1002011621-FORM_SCRIPTS.js:2816` (`FECHA: moment($("#FECHA").val(), 'DD/MM/YYYY').format('YYYY-MM-DD')`).
- Excepción: en una grilla de solo lectura que no se ordena por fecha ni devuelve sus valores,
  se pueden formatear los `resultados` antes de llenarla, en una función que también controle
  el vacío. Ejemplo: `111161051-consultaDeParcelas`, `prepararResultadosParcelas` en
  `eventos/111161051-FORM_SCRIPTS.js` (tarea #6855), que sirve para las dos ramas de
  `BTN_BUSCAR_CLICK`.
- Cómo verificar: en `eventos/*.js`, todo `moment(valor).format(` para mostrar está precedido
  por un control de valor (`if (valor)` o ternario); en una grilla que se ordena o devuelve
  valores, las fechas se formatean en `ONPINTARCELDA` y no sobre `resultados`; los parámetros de
  fecha de `WebserviceJKMT.Ejecutar` se arman con `.format("YYYY-MM-DD")`.
- Alcance: candidata a plugin

## Grillas

### GRID-01 — DATAGRID solo en ABM; SELGRID en cualquier formulario
- Regla: DATAGRID (`COD_TIPO_CONTROL` 19) solo en formularios ABM (`NOMBRE_TABLA` con valor en
  `form.json`), para la grilla de detalle que se graba con el registro (`TABLA_ASOCIADA`). Toda
  otra grilla, en cualquier formulario (ABM o no), es SELGRID (20) y se llena desde un webservice
  (`FuncionesGrillas.llenarGrilla`). Nunca DATAGRID en un formulario sin `NOMBRE_TABLA`.
- Por qué: cada control funciona solo en su contexto: un DATAGRID fuera de un ABM no anda.
- Ejemplo real: `1000110360-clientes_resumido` (ABM, tabla `CLIENTES`): DATAGRID
  `CONTROL_FORM_100013262` con `TABLA_ASOCIADA: CLIENTES_OBRAS_SOCIALES`, y en el mismo ABM la
  SELGRID `GRILLA_DOC_ESCANEOS` (111748233), llenada en `eventos/1000110360-FORM_SCRIPTS.js:30`.
  Fuera de un ABM: `100385020-generar_traslado_anticipo_cl`, una SELGRID.
- Excepción: ninguna.
- Cómo verificar: en `form.json`, si `NOMBRE_TABLA` está vacío no debe haber ningún
  `"COD_TIPO_CONTROL": 19`. El prefijo `abm/` de `PROCESO` no indica que sea ABM (lo tienen
  también formularios que no lo son).
- Alcance: proyecto

### GRID-02 — Columnas numéricas con `jk_Numero`, nunca `jk_Moneda`
- Regla: toda columna de grilla que muestra un número lleva la clase `jk_Numero` en `CLASE`,
  aunque sea un importe de moneda. Nunca `jk_Moneda` en una columna de grilla. Igual que en
  CTRL-02, las columnas numéricas sin clase se señalan y se propone actualizarlas (prioridad
  alta).
- Por qué: el separador decimal varía según el cliente y `jk_Numero` lo resuelve; en la grilla
  los importes se ven mejor sin el símbolo de la moneda (que agrega `jk_Moneda`).
- Ejemplo real: `1002011641-generar_orden_compra`, columnas `CONTROL_GRID_100202412_19` (Neto),
  `_20` (IVA), `_7` (Total) y `_6` (Precio Unidad); `100385020-generar_traslado_anticipo_cl`,
  `CONTROL_GRID_100381474_3` (Monto).
- Excepción: ninguna.
- Cómo verificar: en `form.json`, las columnas (`CONTROL_GRID_*`) numéricas tienen
  `"CLASE": "jk_Numero"` y ninguna columna tiene `jk_Moneda`. Para controles fuera de grilla, ver
  CTRL-02.
- Alcance: proyecto

## BD/SPs

### BD-01 — La lógica va en la base de datos
- Regla: toda lógica de negocio (cálculos, validaciones de negocio, armado de comprobantes, y
  también qué opciones tiene una lista) vive en SPs; el JS del formulario solo junta los valores
  de los controles, llama al webservice y muestra el resultado.
- Por qué: regla general del proyecto; los desplegables son un caso (CTRL-01).
- Ejemplo real: `100385020-generar_traslado_anticipo_cl`: el movimiento se genera en
  `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` (webservice declarado en `dependencias/dependencias.json`), y
  las listas `ddlTipCom`/`ddlTal` se llenan desde SPs vía `DATASET`.
- Excepción: listas fijas cargadas "a mano" (excepción de CTRL-01).
- Cómo verificar: en `eventos/*.js`, buscar cálculos o decisiones de negocio en JS (ramas por
  tipo de comprobante, montos calculados, reglas de habilitación que dependen de datos) que
  debieran salir de un SP; en `form.json`, desplegables con datos de la BD sin `DATASET`.
- Alcance: proyecto. (`firebird-conventions` ya pide acceder a datos siempre vía SP; esta regla
  agrega que la lógica no se resuelve en el JS.)

### BD-02 — Imagenes/firmas: BLOB SUB_TYPE 1 (texto) y SQL directo en el webservice, nunca via procedure
- Regla: una columna que guarda una imagen o firma (base64 capturado por `canvas.toDataURL()` u
  similar) se crea como `BLOB SUB_TYPE 1` (texto), nunca `SUB_TYPE 0` (binario) - se guarda el
  string base64 tal cual, sin decodificar a bytes. El webservice que la lee o la escribe se arma
  con SQL directo (`SELECT`/`UPDATE`/`INSERT` sobre la tabla, tipo `DATASET_SQL`), nunca
  `SELECT * FROM PROC(...)` ni `EXECUTE PROCEDURE PROC(...)` - es la única excepción a BD-01 en todo
  el proyecto, y es deliberada, no un atajo.
- Por qué: el motor de webservices dinámicos de JK3 no castea un string base64 a `byte[]` al pasar
  por un *stored procedure* (tira `Unable to cast object of type 'System.String' to type
  'System.Byte[]'` al escribir), y un `BLOB` de tamaño real devuelto por un procedure puede volver
  `null` al leer (un `BLOB` chico, de pocos caracteres, sí vuelve bien - el tamaño parece ser lo que
  rompe la lectura vía procedure). Confirmado probando las dos variantes de invocación de procedure
  (`SELECT * FROM`/`EXECUTE PROCEDURE`) contra un formulario real compilado: ninguna de las dos
  funciona para un BLOB de varios KB.
- Ejemplo real: `1125813958-observacionesRetiroExtinto`, columnas `SERVICIO_SEPELIO.
  IMAGEN_MARCAS_CUERPO`/`IMAGEN_FIRMA_RETIRA` (`BLOB SUB_TYPE 1`), webservices
  `PROC_UPD_RETIRO_SEPELIO`/`PROC_GET_ENCAB_RETIRO_SEPELIO` con SQL directo pese a existir
  *stored procedures* del mismo nombre con la lógica completa (quedaron sin usar por los
  webservices, ver `openspec/changes/fl-control-retiro-obito/design.md` Decisión 6, o su spec
  archivada una vez cerrado el change). Patrón ya usado antes en `CONFIG_CUOTAS_PER_TEMP.FIRMA`
  (webservice
  `ws_crm_agregar_firma_a_configuracion`, formulario `abm/crm_paso5`).
- Excepción: ninguna conocida - si aparece un caso que SÍ necesita invocar un procedure con un BLOB
  grande, documentarlo acá con cómo se resolvió.
- Cómo verificar: en la base, `RDB$RELATION_FIELDS`/`RDB$FIELDS` de la columna (`RDB$FIELD_TYPE`
  261, `RDB$FIELD_SUB_TYPE` debe ser 1, nunca 0, para una columna de imagen/firma). En
  `METODOS_WEBSERVICES`, el `SSQL` de un webservice que lea/escriba esa columna no debe tener la
  forma `SELECT * FROM <proc>(...)` ni `EXECUTE PROCEDURE <proc>(...)`.
- Alcance: proyecto

## Mensajes/UX

_Sin reglas todavía._
