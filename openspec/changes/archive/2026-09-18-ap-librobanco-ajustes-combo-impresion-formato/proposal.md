## Why

El formulario `LibroBanco` (proceso `abm/LibroBanco`, codProceso `1008010179`) arrastra varios
problemas que se acumularon por copiado desde otros formularios y por cambios a medio terminar:

- Las tres impresiones del formulario (movimiento de fondo, cheque y asiento contable) resuelven mal
  la fila seleccionada: usan el valor devuelto por `FuncionesGrillas.seleccionado()` —que es la clave
  de la fila, un string— como si fuera un índice de array. **El resultado es `undefined` y la acción
  falla**, así que hoy ninguna de las tres funciona de forma confiable.
- La impresión del movimiento de fondo tiene el reporte hardcodeado (`CR_ComprobanteFondo`), en vez
  de resolver el formato que corresponde a cada movimiento como ya hace el resto del sistema.
- Los importes de la grilla se formatean a mano con `.toFixed()` sin argumento, o sea que la pantalla
  **trunca los decimales** de Debe, Haber, Saldo y Saldo Inicial.
- La grilla `GRID_LIBRO_BANCO` expone **nueve columnas de códigos internos** (`COD_CUENTA`,
  `COD_USUARIO`, `COD_MOVIMIENTO_FONDO`, `COD_CHEQUE`, `COD_TALONARIO`, `CODIGO_CUENTA_FONDO`,
  `FECHA_MOV`, `COD_MOVIMIENTO_REVIRTIO`, `COD_ASIENTO_CONTABLE`) que el operador no necesita: son
  claves que el formulario usa internamente para resolver las acciones, no información de negocio.
- Dos textos quedaron copiados de otro formulario: el CSV exportado se llama `Comisión Venta` y el
  visor del reporte de Libro Banco se titula `Envío Factura`.

**Ninguno de estos puntos requiere crear objetos de base de datos.**
`PROC_GET_FORMATO_COMPROBANTE`, que necesita la impresión del movimiento de fondo, ya existe y ya
está publicado como webservice.

## What Changes

**Combo de cuentas de banco — se revierte al origen de datos original**

Una versión anterior de este change recortaba el combo `ddlcodcuentabanco`
(`COD_PROCESO_SISTEMA_CONTROL` `10080812`) a cuentas de tipo banco, mediante un procedure nuevo
`PROC_GET_CUENTAS_BANCOS_EMPRESA`. **Ese recorte no se quiere**: el operador debe poder consultar el
libro banco de cualquier cuenta de fondo de la empresa —cajas, valores, tarjetas incluidas—, no solo
de las bancarias. Decisión explícita del desarrollador.

- El `DATASET` del control `ddlcodcuentabanco` vuelve a
  `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`, junto con `CAMPO_CLAVE_DATASET`
  (`COD_CUENTA`) y `CAMPO_DESC_DATASET` (`CODIGO_DESCRIPCION`). El filtro por empresa **no** es una
  propiedad del control: `CAMPO_FILTRO` no existe en el catálogo de propiedades
  (`skills/esquema-propiedades.json`). Lo aplica el JS, en `CargarCuentasBanco()`, asignando
  `JKSelectInstances["ddlcodcuentabanco"].filtros`.
- El webservice `PROC_GET_CUENTAS_BANCOS_EMPRESA` (cod `112481`) **queda linkeado** al proceso
  `1008010179` pese a que nada lo consume. La intención era deslinkearlo, pero el MCP `jk3-HONDURAS`
  no expone ninguna tool para eso. Se archiva como deuda conocida — ver `tasks.md`, tarea 2.5. El
  webservice y el procedure siguen existiendo en la base, sin consumidores (ver *Fuera de alcance*).
- No queda ningún cambio de comportamiento en el combo respecto de lo que el operador veía antes de
  este change: vuelve exactamente a su estado previo.

**Columnas de la grilla**

- Se eliminan de `GRID_LIBRO_BANCO` (`10080811`) las **nueve columnas con `POSICION` ≥ 18**, todas
  códigos internos hoy visibles en pantalla (`OCULTA: 0`):

  | Posición | ID de columna | Campo |
  |---|---|---|
  | 18 | `CONTROL_GRID_10080811_15` | `COD_CUENTA` |
  | 19 | `CONTROL_GRID_10080811_16` | `COD_USUARIO` |
  | 20 | `CONTROL_GRID_10080811_17` | `COD_MOVIMIENTO_FONDO` |
  | 21 | `CONTROL_GRID_10080811_18` | `COD_CHEQUE` |
  | 22 | `CONTROL_GRID_10080811_19` | `COD_TALONARIO` |
  | 23 | `CONTROL_GRID_10080811_20` | `CODIGO_CUENTA_FONDO` |
  | 24 | `CONTROL_GRID_10080811_21` | `FECHA_MOV` |
  | 25 | `CONTROL_GRID_10080811_22` | `COD_MOVIMIENTO_REVIRTIO` |
  | 26 | `CONTROL_GRID_10080811_23` | `COD_ASIENTO_CONTABLE` |

- **Las acciones del formulario siguen funcionando.** `obtenerDatosSeleccionados()` devuelve el
  objeto crudo de la fila tal como vino del webservice, no las columnas declaradas de la grilla (ver
  `design.md` — Decisions), así que `COD_MOVIMIENTO_FONDO`, `COD_CHEQUE` y `COD_ASIENTO_CONTABLE`
  siguen disponibles para "Ver Mov. Fondo", "Ver Cheque" y "Asiento Contable".
- **BREAKING (menor, de cara al operador)**: el CSV exportado desde "Exportar" se arma con
  `DataTableToJSON('GRID_LIBRO_BANCO')`, o sea desde las columnas de la grilla. Al borrarlas, esos
  nueve códigos dejan de aparecer en el archivo exportado.

**Impresiones**

- `GenerarReporteMovFondo()` deja de imprimir `CR_ComprobanteFondo` fijo y resuelve el reporte con el
  webservice `PROC_GET_FORMATO_COMPROBANTE` (cod `111741472`), pasándole el `COD_MOVIMIENTO_FONDO`
  de la fila y usando `REPORTE_JK3` + `JSON_PARAMETROS` de la respuesta.
- Las cuatro funciones que hoy resuelven la fila seleccionada con el patrón roto
  (`GenerarReporteMovFondo()`, `Report_VerCheque()`, `AbrirABMAsiento()` y `DatosSeleccionado()`)
  pasan a usar `FuncionesGrillas.obtenerDatosSeleccionados()`, que devuelve directamente el objeto de
  la fila. Se conservan las validaciones actuales ("debe seleccionar un registro", y los avisos de
  fila sin cheque / sin asiento contable).

**Presentación de importes**

- Las columnas `DEBE`, `HABER` y `SALDO` de la grilla `GRID_LIBRO_BANCO` reciben la propiedad
  `CLASE` con valor `jk_Numero`, y el evento `GRID_LIBRO_BANCO_ONPINTARCELDA` queda reducido a
  `return valor;`.
- El control `txtsaldoinicial` (`10080806`) recibe `CLASE` con valor `jk_Moneda`, y
  `ActualizarDatos()` deja de aplicarle `SeparadordeMiles(...toFixed())`.
- **BREAKING (de cara al operador)**: los importes pasan a mostrar decimales donde hoy aparecen
  truncados. Es una corrección deseada, pero cambia lo que el operador ve en pantalla.

**Textos**

- El CSV exportado pasa de `Comisión Venta` a `Libro Banco`.
- El título del visor del reporte `CR_LibroBanco` pasa de `Envío Factura` a `Libro Banco`.

**Limpieza**

- Se elimina la función `CargarDdl()` (sin uso: su única referencia está comentada).
- Se elimina de `CargarCuentasBanco()` la llamada a `CallWebService("PROC_GET_CUENTA_FONDO_X_COD_EMP", ...)`
  cuyo resultado se asigna y se descarta — un round trip al servidor por cada cambio de empresa que
  no alimenta nada. El procedure sigue siendo el origen del combo vía `DATASET`; lo que se elimina es
  la llamada JS redundante, no el uso del procedure.
- Se elimina el `for` de `ActualizarDatos()`, cuyo cuerpo está íntegramente comentado.
- Se elimina el control `chkmovimiento` (`10080807`, checkbox "Movimiento"), huérfano: no se
  referencia en ningún evento del formulario. Su par `chkcomprobante` sí se usa y no se toca.

### Fuera de alcance

- **Borrar `PROC_GET_CUENTAS_BANCOS_EMPRESA` de la base.** El procedure ya fue creado y aplicado en
  `HON64.FDB` (`db-scripts/LibroBanco/aplicados/20260917-crear-proc-get-cuentas-bancos-empresa.sql`)
  y publicado como webservice cod `112481`. Al revertirse el combo, ambos quedan **sin consumidores**.
  Decisión explícita del desarrollador: no se ejecuta ningún `DROP PROCEDURE` ni se da de baja el
  webservice — un objeto sin consumidores no molesta a nadie y evita DDL destructivo sobre lo que
  parece una instancia productiva. El deslinkeo del webservice respecto del formulario tampoco se
  hizo, por falta de tool en el MCP (tarea 2.5). Todo queda anotado como deuda conocida por si más
  adelante se retoma el recorte por tipo de cuenta.
- **Ocultar las columnas en vez de borrarlas**: no se usa `OCULTA: 1`, se eliminan (ver `design.md` —
  Decisions).
- **Declarar las variables implícitas** de `eventos/1008010179-FORM_SCRIPTS.js` (`SALDOINICIAL`,
  `datos`, `parametros`, `COD_CUENTA_ENTRA`, `Parametros`, `paginaasiento`, entre otras), que hoy
  quedan colgando del scope global en contra de la convención de estilo JS de JK3. Es un cambio
  transversal a todo el archivo, con un perfil de riesgo distinto al del resto de este change;
  decisión explícita del desarrollador de dejarlo para otra oportunidad. Las líneas que este change
  sí toca se escriben con `let`.
- **Linkear los reportes faltantes**: al 2026-09-18, `dependencias/dependencias.json` declara 14
  webservices —incluido `PROC_GET_FORMATO_COMPROBANTE`, la dependencia que suma este change— pero en
  `reportes` solo tiene `pagoProveedores` y `CR_DatosCheques`. Siguen sin declararse `CR_LibroBanco` y
  `CR_ComprobanteFondo`, que el formulario usa. Queda pendiente de decidir, fuera de este change.
- **`CargarDatosSistemaActual()` y `DATOSLOGIN()`**: no se tocan. No están definidas en `api/`, son
  convenciones de la plataforma invocadas desde fuera del VFS.
- **`ActualizarDatos()` sigue usando `CallWebService("PROC_GET_LIBROBANCOS", ...)`**: la convención
  de JK3 marca `CallWebService` como forma no confirmada frente a `WebserviceJKMT.Ejecutar`, pero
  migrar esa llamada excede lo pedido y no tiene síntoma asociado.
- **No se modifica ningún procedure ni webservice existente**: `PROC_GET_FORMATO_COMPROBANTE` y
  `PROC_GET_CUENTA_FONDO_X_COD_EMP` se usan tal cual están publicados.

## Capabilities

### New Capabilities

- `librobanco/parametros-de-consulta`: qué cuentas puede elegir el operador para consultar el libro
  banco (todas las cuentas de fondo de la empresa, sin recorte por tipo ni por usuario) y qué
  controles definen el recorte de la consulta.
- `librobanco/impresion-y-exportacion`: cómo el formulario identifica el registro a imprimir, cómo
  resuelve qué reporte corresponde a un movimiento de fondo, y con qué nombre y con qué contenido se
  identifican las salidas (reporte y CSV).
- `librobanco/presentacion-de-importes`: cómo se presenta la grilla del formulario — qué columnas
  expone y cómo se muestran los valores monetarios, en la grilla y en el saldo inicial.

### Modified Capabilities

<!-- Ninguna: el formulario LibroBanco no tiene specs previas en openspec/specs/. -->

## Impact

**Código / formulario afectado**

Todo dentro de `JK3-ADA/Forms/1008010179-LibroBanco/`:

- `eventos/1008010179-FORM_SCRIPTS.js` — evento de ámbito formulario ya existente, se edita el `.js`
  directamente. Concentra casi todo el cambio de JS: `GenerarReporteMovFondo()`,
  `Report_VerCheque()`, `AbrirABMAsiento()`, `DatosSeleccionado()`, `GenerarReporte()`,
  `ActualizarDatos()`, `CargarCuentasBanco()` y la baja de `CargarDdl()`.
- `eventos/1008010179-10080811-GRID_LIBRO_BANCO_ONPINTARCELDA.js` — queda en `return valor;`.
- `eventos/1008010179-10080887-CONTROL_FORM_10080887_CLICK.js` — título del CSV exportado.
- `form.json` / `form.html` — **solo lectura**, se regeneran al compilar. Se leen para verificar.

**Tools MCP para el cambio estructural**

- `modificar_control` sobre `10080812` (`DATASET` del combo, revertido a
  `PROC_GET_CUENTA_FONDO_X_COD_EMP`).
- `modificar_control` sobre `10080806` (`CLASE` = `jk_Moneda` en `txtsaldoinicial`).
- `modificar_columna_grilla` sobre `CONTROL_GRID_10080811_6`, `CONTROL_GRID_10080811_7` y
  `CONTROL_GRID_10080811_8` (`CLASE` = `jk_Numero` en Debe / Haber / Saldo).
- `eliminar_columna_grilla` sobre las nueve columnas con `POSICION` ≥ 18 de `10080811` (tabla en
  *What Changes*).
- `eliminar_control` sobre `10080807` (`chkmovimiento`).
- ~~Deslinkeo del webservice `PROC_GET_CUENTAS_BANCOS_EMPRESA` (cod `112481`) del proceso
  `1008010179`.~~ **No se hizo**: el MCP no expone tool de deslinkeo (tarea 2.5).
- Cierre obligatorio: `compilar_y_previsualizar` + verificación en frío de `form.json` / `form.html`.

**Cambios de BD**

- **Ninguno.** Este change no crea, modifica ni borra ningún objeto de base de datos. Todos los
  procedures que consume (`PROC_GET_LIBROBANCOS`, `PROC_GET_FORMATO_COMPROBANTE`,
  `PROC_GET_CUENTA_FONDO_X_COD_EMP`) ya existen y ya están publicados.
- `PROC_GET_CUENTAS_BANCOS_EMPRESA`, creado por una versión anterior de este change y ya aplicado en
  la base, queda sin consumidores y no se borra (ver *Fuera de alcance*).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**

- **Nada que declarar.** `PROC_GET_FORMATO_COMPROBANTE`, el único webservice que este change suma al
  consumo del formulario, **ya figura** en `dependencias/dependencias.json` (verificado 2026-09-18).
  `PROC_GET_CUENTAS_BANCOS_EMPRESA` también figura, de cuando se lo linkeó el 17/09; queda como
  entrada muerta, parte de la deuda de la tarea 2.5.
- Lo que sigue faltando son dos **reportes** que el formulario usa y no están declarados —
  `CR_LibroBanco` y `CR_ComprobanteFondo`—, pendiente previo a este change (ver "Fuera de alcance").

**Nota histórica — por qué el recorte del combo no quedó**

El enfoque original recortaba el combo a cuentas de tipo banco. Al relevar `PROC_GET_CUENTAS_BANCOS`
(cod `111121170`) se descubrió que no proyecta `COD_EMPRESA` y que no filtra por asociación al
usuario, así que se creó `PROC_GET_CUENTAS_BANCOS_EMPRESA` como origen dedicado y se llegó a aplicar
en la base y a apuntar el `DATASET`. El contraste contra datos reales (`COD_EMPRESA = 5`) mostró que
el combo pasaba de **1180** cuentas a **29**: las 1151 que desaparecían eran `Otras` (1090), `Cajas`
(56), `Valores` (3) y `Tarjetas` (2). Sobre ese resultado concreto, el desarrollador decidió que
**el recorte no se quiere** —el operador debe poder consultar el libro banco de cualquier cuenta de
fondo— y el combo se revierte.
