## Context

Ver `proposal.md` — Why para la motivación. Lo que importa acá es el estado actual del código y tres
restricciones que condicionan el enfoque:

1. **El formateo de importes no lo hace el JS del cliente.** La propiedad `CLASE` de una columna de
   grilla no la lee ningún archivo de `api/` (`grep CLASS api/*.js` no devuelve nada): la aplica el
   compilador del lado del servidor, que la emite en el `<th>` de la columna y en el JSON
   `GRID_COLUMNAS_<id>` embebido en `form.html`. Por eso el cambio del punto de formateo es
   estructural (tool MCP sobre la columna), no de JavaScript.
2. **`FuncionesGrillas.seleccionado()` no devuelve un índice.** En `api/cFuncionesGrillas.js:1264`,
   para una grilla de selección simple (`GRID_LIBRO_BANCO` tiene `MULTISELECCION: 0`) devuelve
   `data[0]._data_._valores` — la clave de la fila, un string — y `''` cuando no hay selección. El
   código actual lo usa como índice (`data[sel]`), de ahí el `undefined`. El helper correcto,
   `obtenerDatosSeleccionados()` (`api/cFuncionesGrillas.js:1295`), devuelve directamente el objeto
   `_data_` de la fila seleccionada, o `[]` si no hay ninguna.
3. **Ningún objeto de base de datos se crea ni se modifica.** Los tres procedures que el formulario
   consume —`PROC_GET_LIBROBANCOS`, `PROC_GET_FORMATO_COMPROBANTE` (cod `111741472`) y
   `PROC_GET_CUENTA_FONDO_X_COD_EMP`— ya existen y ya están publicados como webservice. El change es
   íntegramente de formulario: propiedades de controles y columnas por tools MCP, más el `.js` del
   evento de formulario.

## Goals / Non-Goals

**Goals:**

- Delegar el formateo de importes en la plataforma (clases `jk_Moneda` / `jk_Numero`) en vez de
  mantener formateo manual en el JS del formulario.
- Unificar en un solo patrón la obtención de la fila seleccionada, hoy repetido —y roto— en cuatro
  funciones.
- Dejar la elección del reporte del movimiento de fondo en manos de la configuración de formatos de
  comprobante, no del código del formulario.
- Dejar en la grilla solo las columnas que el operador lee, sacando de la vista los códigos internos
  que el formulario usa para resolver sus acciones.

**Non-Goals:**

- No se rediseña la pantalla ni se reordenan los controles: los cambios visuales son los importes con
  decimales, la desaparición de un checkbox huérfano y la baja de nueve columnas de códigos de la
  grilla.
- No se cambia el origen de datos del combo `ddlcodcuentabanco`: queda con el procedure que ya tenía.
- No se unifica el manejo de errores del formulario ni se migra `CallWebService` a
  `WebserviceJKMT.Ejecutar` donde ya funciona (ver `proposal.md` — Fuera de alcance).

## Decisions

### El combo vuelve a `PROC_GET_CUENTA_FONDO_X_COD_EMP`

Decisión explícita del desarrollador. Una versión anterior de este change recortaba el combo a
cuentas de tipo banco con un procedure dedicado (`PROC_GET_CUENTAS_BANCOS_EMPRESA`). **El recorte no
se quiere**: el operador debe poder consultar el libro banco de cualquier cuenta de fondo de la
empresa, no solo de las bancarias. El `DATASET` de `10080812` vuelve a
`SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`, junto con `CAMPO_CLAVE_DATASET` =
`COD_CUENTA` y `CAMPO_DESC_DATASET` = `CODIGO_DESCRIPCION`. **`CAMPO_FILTRO` no existe** como
propiedad de control —no está en `skills/esquema-propiedades.json`—: el recorte por empresa lo aplica
el JS de `CargarCuentasBanco()` sobre `JKSelectInstances["ddlcodcuentabanco"].filtros`. Las tres
propiedades se mandan en **una sola** llamada a `modificar_control`, por lo que se explica en la
decisión siguiente.

### `modificar_control` reemplaza las propiedades de extensión, no las fusiona

Hallazgo de implementación (2026-09-18), contrario a lo que dice la descripción de la tool ("el resto
se conserva"). Verificado en vivo sobre `10080812`: una llamada con solo `DATASET` dejó el control sin
`CAMPO_CLAVE_DATASET` ni `CAMPO_DESC_DATASET`, y la llamada siguiente con solo esos dos borró el
`DATASET`. Las propiedades base (`TITULO`, `RESPONSIVE`, `ACTIVO`, `REQUERIDO`, `ORDEN`) sí sobreviven;
las de extensión no.

Consecuencia práctica: **toda modificación de un control con propiedades de extensión manda el juego
completo en una sola llamada**, nunca de a una. Consecuencia retroactiva: la tarea 2.3 del 17/09 pasó
solo `DATASET`, así que el combo quedó desde entonces sin `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET`
—la verificación de aquel día los dio por intactos sin serlo— y recién se corrigió al revertir.

Lo que motivó la decisión fue un dato concreto, no una preferencia abstracta: contrastado contra la
instancia real (`COD_EMPRESA = 5`, la única con cuentas de fondo cargadas), el procedure original
devuelve **1180** cuentas y el recortado **29**. Las 1151 que desaparecían —`Otras` (1090), `Cajas`
(56), `Valores` (3), `Tarjetas` (2)— son justamente cuentas que el operador necesita poder consultar.

**Qué pasa con los objetos ya creados.** El procedure `PROC_GET_CUENTAS_BANCOS_EMPRESA` ya está
aplicado en `HON64.FDB` y publicado como webservice cod `112481`, linkeado al proceso `1008010179`.
La decisión fue **deslinkear el webservice del formulario y no borrar nada más**: ni `DROP PROCEDURE`
ni baja del webservice. Un objeto sin consumidores no rompe nada, y evitar DDL destructivo sobre lo
que parece una instancia productiva pesa más que la prolijidad. Queda anotado en `proposal.md` —
Fuera de alcance como deuda conocida, por si el recorte por tipo de cuenta se retoma más adelante.

**El deslinkeo no se pudo ejecutar (2026-09-18).** El MCP `jk3-HONDURAS` no expone ninguna tool para
deslinkear un webservice de un formulario: tiene `linkear_webservice_formulario` y
`quitar_webservice_reporte`, que es para reportes. El change se archiva con el webservice todavía
linkeado, como deuda explícita (tarea 2.5). El impacto es nulo en runtime —ningún control ni evento lo
invoca— pero la dependencia declarada queda, que es justamente lo que esta decisión quería evitar.

**Alternativa descartada**: dejar el webservice linkeado "por las dudas". Un webservice linkeado al
formulario pero que ningún control ni evento consume es exactamente el tipo de dependencia fantasma
que después cuesta interpretar; deslinkearlo habría sido barato y reversible con
`linkear_webservice_formulario`. Es, irónicamente, donde se terminó por falta de herramienta, no por
decisión.

### Las columnas de códigos se borran, no se ocultan

La grilla `GRID_LIBRO_BANCO` (`10080811`) tiene hoy 23 columnas, todas con `OCULTA: 0`. Las nueve con
`POSICION` ≥ 18 son códigos internos (`COD_CUENTA`, `COD_USUARIO`, `COD_MOVIMIENTO_FONDO`,
`COD_CHEQUE`, `COD_TALONARIO`, `CODIGO_CUENTA_FONDO`, `FECHA_MOV`, `COD_MOVIMIENTO_REVIRTIO`,
`COD_ASIENTO_CONTABLE`). Se eliminan con `eliminar_columna_grilla`, no se marcan `OCULTA: 1`.

**Por qué borrarlas no rompe las acciones.** Es la pregunta que había que contestar antes de decidir,
porque tres de esas columnas —`COD_MOVIMIENTO_FONDO`, `COD_CHEQUE`, `COD_ASIENTO_CONTABLE`— son
exactamente las que leen "Ver Mov. Fondo", "Ver Cheque" y "Asiento Contable" de la fila seleccionada.
En `api/cFuncionesGrillas.js:120-195`, `#construirfila(id, datafixed, columnasdata, idx)` recibe como
`datafixed` el objeto crudo de la fila tal como vino del webservice y lo conserva entero: el `for`
sobre `columnasdata` solo **sobrescribe** los campos declarados como columna, nunca recorta el
objeto. Y `datarow._data_ = datafixed` es lo que `obtenerDatosSeleccionados()` devuelve
(`api/cFuncionesGrillas.js:1295`). Conclusión: mientras `PROC_GET_LIBROBANCOS` siga devolviendo esos
campos, siguen llegando al JS aunque no exista la columna.

**Alternativa descartada**: `OCULTA: 1`. Dejaría la columna declarada, la seguiría emitiendo en el
markup y en el JSON de columnas, y mantendría vivo un elemento que nadie quiere ver. Borrar es lo que
el desarrollador pidió y lo que deja la definición de la grilla en su tamaño real.

**Efecto lateral aceptado**: el CSV exportado sale de `DataTableToJSON('GRID_LIBRO_BANCO')`, o sea de
las columnas de la grilla, así que el archivo deja de traer esos nueve códigos. Está documentado como
BREAKING menor en `proposal.md` y en la spec `librobanco/impresion-y-exportacion`.

### `jk_Numero` en la grilla, `jk_Moneda` en el saldo inicial

Decisión explícita del desarrollador, y en ambos casos coincide con el uso que ya tiene cada clase en
el resto del workspace:

- **Grilla → `jk_Numero`.** Es lo que hacen todos los formularios montados: 37 columnas de grilla
  declaran `CLASE` = `jk_Numero` contra una sola con `jk_Moneda`. El precedente exacto es el
  formulario hermano del mismo módulo, `1008010180-LibroIVACompras`: su columna `NO_GRAVADO` declara
  `"CLASE": "jk_Numero"` en `form.json`, se renderiza como
  `<th class="jk_Numero" data-CAMPO="NO_GRAVADO">` en `form.html`, y su `ONPINTARCELDA` es
  literalmente `return valor;`. Es decir: con la clase puesta, el handler de pintado no necesita
  hacer nada.
- **Saldo inicial → `jk_Moneda`.** `jk_Moneda` se usa en el workspace sobre controles sueltos, no
  sobre columnas de grilla: en `1002011537-ordenescompra` los campos de totales (`neto`, `exento`,
  `noGravado`) salen como `class="form-control jk_Moneda"`. `txtsaldoinicial` es exactamente ese
  caso — un control de importe único y destacado, no una celda dentro de una tabla.

La distinción, entonces, no es arbitraria: `jk_Numero` para valores dentro de una grilla,
`jk_Moneda` para un importe suelto en el formulario.

### `ONPINTARCELDA` queda en `return valor;`, no se elimina

La convención de JS de JK3 exige que el evento `ONPINTARCELDA` termine con `return valor;`. Al sacar
el formateo manual, el handler queda en esa única línea en vez de desaparecer — igual que en
`LibroIVACompras`.

### Borrar el código muerto en vez de comentarlo — desviación consciente de la convención

La skill `convenciones-jkmate:jk3-javascript-conventions` dice "no borrar código — comentarlo con
fecha + desarrollador". Este change **borra**: `CargarDdl()`, el `CallWebService` descartado de
`CargarCuentasBanco()` y el `for` vacío de `ActualizarDatos()` se eliminan, no se comentan.

Es una decisión explícita del desarrollador, y el pedido original fue justamente "limpiar el código
que no se usa": comentar código que ya está muerto —y que en dos de los tres casos ya está
parcialmente comentado— agrandaría el archivo en vez de limpiarlo. El historial queda en git, que es
donde corresponde recuperarlo. Se deja anotado acá para que la desviación sea visible y no parezca un
descuido.

### El patrón de impresión se copia de `ordenescompra`, menos el manejo de error

`imprimirComprobante()` en
`JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js:1889` es el patrón
canónico de consumo de `PROC_GET_FORMATO_COMPROBANTE` y se replica tal cual en su estructura
(`RESULTADO` = `0` → `MENSAJE_ERROR`; si no, `ReporteJKMT.stimulsoft(REPORTE_JK3, JSON.parse(JSON_PARAMETROS), ...)`).

**Con una excepción**: ese formulario usa `alert(error)` en el callback de error. La convención
prohíbe `alert()` y manda usar `BSAlert`, que es lo que el resto de `LibroBanco` ya usa. Se copia el
patrón, no esa línea.

### La grafía de la API de reportes se mantiene como está

La convención señala una contradicción real en la documentación entre `ReporteJKMT.stimulsoft(...)` y
`ReportesJKMT.Stimulsoft(...)`. `LibroBanco` ya usa `ReporteJKMT.stimulsoft` en sus tres impresiones
y funciona, así que se conserva esa grafía: no es momento de experimentar con la otra.

## Risks / Trade-offs

- **El CSV exportado pierde nueve columnas** → `DataTableToJSON` se alimenta de las columnas de la
  grilla, así que los códigos internos dejan de salir en el archivo. Mitigación: confirmar con el
  desarrollador que nadie consume el CSV esperando esos códigos; si alguien lo hace, la salida
  correcta es un reporte o un webservice, no columnas de pantalla. Reversible con
  `agregar_columna_grilla`.
- **Borrar columnas es irreversible desde la UI** → si alguna de las nueve resultara necesaria, hay
  que reponerla con `agregar_columna_grilla`, lo que además le cambia el ID (`CONTROL_GRID_10080811_N`
  se asigna por alta, no se reusa). Mitigación: la verificación de `#construirfila` deja claro que
  ninguna acción del formulario depende de la columna, solo del campo del dataset.
- **Los importes cambian de aspecto en pantalla** → Al dejar de truncar, las cifras muestran
  decimales. Es deseado y está documentado en la spec, pero es visible para el operador desde el
  primer día.
- **Las dos clases se ven distintas entre sí** (`jk_Moneda` agrega el símbolo de moneda) → Es
  deliberado: el saldo inicial queda con símbolo y las celdas de la grilla no. Confirmar en la vista
  previa que el resultado es el buscado antes de dar el punto por cerrado; ambas clases tienen
  precedente directo en el workspace para el tipo de control al que se aplican, así que no se espera
  sorpresa en el mecanismo, solo en el gusto visual.
- **Eliminar `chkmovimiento` es irreversible desde la UI** → Se verificó que no se referencia en
  ningún evento (0 ocurrencias en `eventos/`, y las 3 de `form.html` son su propio markup generado).
  Si más adelante aparece la intención de negocio que nunca se implementó, el control se vuelve a
  crear con `crear_control`.
- **`PROC_GET_CUENTAS_BANCOS_EMPRESA` queda huérfano en la base** → Un procedure y un webservice sin
  consumidores. Mitigación: está documentado en `proposal.md` — Fuera de alcance, con el nombre del
  script en `db-scripts/LibroBanco/aplicados/`, así que no es un hallazgo sorpresa para quien lo
  encuentre después.

## Migration Plan

No hay migración de datos ni cambios de esquema: este change no ejecuta DDL. El orden de los pasos
estructurales:

1. ~~Deslinkear el webservice `PROC_GET_CUENTAS_BANCOS_EMPRESA` (cod `112481`) del proceso
   `1008010179`.~~ **No ejecutado** — sin tool en el MCP (tarea 2.5). No bloquea los pasos siguientes:
   el `DATASET` del combo no depende del link.
2. Revertir el `DATASET` del combo `10080812` a
   `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`.
3. Eliminar las nueve columnas con `POSICION` ≥ 18 de la grilla `10080811`. Conviene borrarlas de la
   posición más alta hacia la más baja (26 → 18) para no depender de cómo reindexa la plataforma las
   posiciones restantes tras cada baja.
4. El resto de los cambios estructurales por tools MCP y los `.js` de eventos existentes, con
   `compilar_y_previsualizar` una sola vez al final del lote y verificación en frío de
   `form.json` / `form.html`.

Rollback: revertir el commit de los `.js` y volver a aplicar las propiedades anteriores por tools MCP
(`CLASE` vacía en las tres columnas de importe y en `txtsaldoinicial`, `agregar_columna_grilla` para
reponer las nueve columnas de códigos, y `crear_control` para reponer `chkmovimiento` si hiciera
falta), seguido de una nueva compilación. El `DATASET` del combo ya queda en su valor histórico, así
que ese punto no tiene rollback que hacer.
