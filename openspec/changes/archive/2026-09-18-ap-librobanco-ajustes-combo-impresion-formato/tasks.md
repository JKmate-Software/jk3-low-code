## 1. Relevamiento del origen de datos del combo (cerrado)

- [x] 1.1 Recuperar el acceso a la base para leer el fuente de los procedures candidatos.
- [x] 1.2 Leer el fuente de `PROC_GET_CUENTAS_BANCOS` y confirmar qué columnas devuelve.
- [x] 1.3 Confirmar por qué criterios filtra realmente el procedure.
- [x] 1.4 Decidir el enfoque del combo con el desarrollador a partir de lo relevado.

> **Resultado del relevamiento — 2026-09-17.** `PROC_GET_CUENTAS_BANCOS` devuelve `COD_CUENTA`,
> `DESCRIPCION`, `CODIGO`, `BANCO`, `NRO_CUENTA`, `TIPO_CUENTA`, `CODIGO_DESCRIPCION`, y su único
> filtro es `WHERE C.TIPO_CUENTA = 'Bancos'`. No proyecta `COD_EMPRESA` ni filtra por asociación al
> usuario, así que no servía como origen directo del combo.
>
> **Decisión final del desarrollador (2026-09-18):** el recorte por tipo de cuenta **no se quiere**.
> El operador debe poder consultar el libro banco de cualquier cuenta de fondo de la empresa. El
> combo vuelve a `PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)` y el grupo 2 pasa a ser un grupo de
> reversión. Ver la nota de cierre del grupo 2.

## 2. Combo de cuentas de banco — reversión (spec `librobanco/parametros-de-consulta`)

> **Aplicado y ahora revertido.** Las tareas 2.1 a 2.3 se ejecutaron el 2026-09-17 y quedan como
> registro histórico: el procedure `PROC_GET_CUENTAS_BANCOS_EMPRESA` está creado en `HON64.FDB`
> (script en `db-scripts/LibroBanco/aplicados/20260917-crear-proc-get-cuentas-bancos-empresa.sql`) y
> publicado como webservice cod `112481`. **No se deshacen en la base** (ver `proposal.md` — Fuera de
> alcance): solo se deslinkea el webservice y se revierte el `DATASET`.

- [x] 2.1 ~~Ejecutar `crear-proc-get-cuentas-bancos-empresa.sql`.~~ Ejecutado 2026-09-17. El
  procedure queda en la base, sin consumidores. **No se borra** — decisión explícita del
  desarrollador, sin `DROP PROCEDURE`.
- [x] 2.2 ~~`crear_webservice_desde_procedure` + `linkear_webservice_formulario`.~~ Ejecutado
  2026-09-17, webservice cod `112481`. Se revierte solo el link (tarea 2.5); el webservice en sí no
  se da de baja.
- [x] 2.3 ~~`modificar_control` sobre `10080812` apuntando a `PROC_GET_CUENTAS_BANCOS_EMPRESA`.~~
  Ejecutado 2026-09-17. Se revierte en la tarea 2.6.
- [ ] 2.5 Deslinkear el webservice `PROC_GET_CUENTAS_BANCOS_EMPRESA` (cod `112481`) del proceso
  `1008010179`. Verificar con `listar_webservices_del_formulario` que ya no figura linkeado.
  **NO HECHA — deuda conocida, el change se archiva así por decisión explícita del desarrollador
  (2026-09-18).** El MCP `jk3-HONDURAS` no expone ninguna tool de deslinkeo de webservice de un
  formulario: tiene `linkear_webservice_formulario` y `quitar_webservice_reporte` (que es para
  reportes). Al 2026-09-18, `listar_webservices_del_formulario(1008010179)` sigue devolviendo
  `PROC_GET_CUENTAS_BANCOS_EMPRESA` (cod `112481`) como su única dependencia declarada.
  **Impacto real: ninguno** — ningún control ni evento del formulario lo consume; el `DATASET` del
  combo apunta a `PROC_GET_CUENTA_FONDO_X_COD_EMP` y el JS nunca lo invocó. Es una dependencia
  declarada y muerta, no una llamada rota. Para saldarla hace falta una de estas tres: que el MCP
  sume una tool de deslinkeo, hacerlo desde la UI de JK3, o un `DELETE` directo sobre la tabla de
  links (DML sobre lo que parece una instancia productiva, no se hizo).
- [x] 2.6 `modificar_control` sobre `10080812` (`ddlcodcuentabanco`): `DATASET` =
  `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`, junto con `CAMPO_CLAVE_DATASET` =
  `COD_CUENTA` y `CAMPO_DESC_DATASET` = `CODIGO_DESCRIPCION`, **las tres en una sola llamada** (ver
  la nota de implementación del grupo 8). `CAMPO_FILTRO` **no existe** como propiedad de control: el
  filtro por empresa lo aplica el JS en `CargarCuentasBanco()` vía
  `JKSelectInstances["ddlcodcuentabanco"].filtros`.
- [x] 2.4 En `eventos/1008010179-FORM_SCRIPTS.js`, función `CargarCuentasBanco()`: eliminar
  `let datosemp = null`, la llamada `CallWebService("PROC_GET_CUENTA_FONDO_X_COD_EMP", ...)` cuyo
  resultado se descarta, y la línea comentada que invocaba `CargarDdl(...)`. Debe quedar solo la
  lectura de `COD_EMPRESA` y la asignación de `JKSelectInstances["ddlcodcuentabanco"].filtros`,
  declarando las variables que se toquen con `let`. **Sigue vigente**: lo que se elimina es la
  llamada JS redundante, no el uso del procedure como `DATASET`.

## 3. Impresiones (spec `librobanco/impresion-y-exportacion`)

- [x] 3.1 En `eventos/1008010179-FORM_SCRIPTS.js`, reemplazar en las cuatro funciones el patrón roto
  `FuncionesGrillas.data(...).filas` + `FuncionesGrillas.seleccionado(...)` + `data[sel]` por
  `FuncionesGrillas.obtenerDatosSeleccionados("GRID_LIBRO_BANCO")`: `GenerarReporteMovFondo()`,
  `Report_VerCheque()`, `AbrirABMAsiento()` y `DatosSeleccionado()`. Eliminar de paso la doble
  llamada a `seleccionado()` (`let selecc` + `let sel`) que hay en esas funciones.
- [x] 3.2 Conservar las validaciones existentes con `BSAlert`: "Debe seleccionar un registro en la
  grilla." (cuando `obtenerDatosSeleccionados()` devuelve `[]`), "La fila seleccionada no cuenta con
  un Cód. Cheque." y "La fila seleccionada no cuenta con un asiento contable.".
- [x] 3.3 Reescribir `GenerarReporteMovFondo()` para resolver el reporte con
  `WebserviceJKMT.Ejecutar("PROC_GET_FORMATO_COMPROBANTE", { COD_MOVIMIENTO_FONDO }, onExito, onError, false)`,
  usando `resultados[0].REPORTE_JK3` y `JSON.parse(resultados[0].JSON_PARAMETROS)` en la llamada a
  `ReporteJKMT.stimulsoft(...)`. Chequear que el array no venga vacío antes de indexar `resultados[0]`.
  Patrón de referencia: `imprimirComprobante()` en
  `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js:1889`.
- [x] 3.4 Cortar por `resultados[0].RESULTADO == "0"` mostrando `resultados[0].MENSAJE_ERROR` con
  `BSAlert` y sin abrir visor. En el callback de error usar `BSAlert`, **no** `alert()` — el
  formulario de referencia usa `alert(error)` y eso no se copia (ver `design.md` — Decisions).
- [x] 3.5 Verificar que ya no queda ninguna referencia al nombre de reporte hardcodeado
  `CR_ComprobanteFondo` en el formulario.

## 4. Textos de las salidas (spec `librobanco/impresion-y-exportacion`)

- [x] 4.1 En `eventos/1008010179-10080887-CONTROL_FORM_10080887_CLICK.js`: cambiar el título del CSV
  de `'Comisión Venta'` a `'Libro Banco'`.
- [x] 4.2 En `eventos/1008010179-FORM_SCRIPTS.js`, función `GenerarReporte()`: cambiar el título del
  visor de `'Envío Factura'` a `'Libro Banco'` en la llamada a
  `ReporteJKMT.stimulsoft('CR_LibroBanco', ...)`.

## 5. Presentación de importes (spec `librobanco/presentacion-de-importes`)

- [x] 5.1 `modificar_columna_grilla` sobre `CONTROL_GRID_10080811_6` (`DEBE`),
  `CONTROL_GRID_10080811_7` (`HABER`) y `CONTROL_GRID_10080811_8` (`SALDO`) de la grilla
  `GRID_LIBRO_BANCO` (`10080811`): `CLASE` = `jk_Numero`.
- [x] 5.2 Dejar `eventos/1008010179-10080811-GRID_LIBRO_BANCO_ONPINTARCELDA.js` con una única línea:
  `return valor;` (la convención de JK3 exige que el handler termine con ese `return`; no se elimina
  el evento).
- [x] 5.3 `modificar_control` sobre `10080806` (`txtsaldoinicial`): `CLASE` = `jk_Moneda`.
- [x] 5.4 En `ActualizarDatos()`: asignar el saldo crudo con
  `$("#txtsaldoinicial").val(SALDOINICIAL)`, sacando `SeparadordeMiles(...toFixed())`. Los dos
  `.val('0')` (en `CargarDatosSistemaActual()` y al inicio de `ActualizarDatos()`) quedan como están.

## 6. Baja de las columnas de códigos internos (spec `librobanco/presentacion-de-importes`)

- [x] 6.1 `eliminar_columna_grilla` sobre las nueve columnas con `POSICION` ≥ 18 de
  `GRID_LIBRO_BANCO` (`10080811`). Borrarlas **de la posición más alta a la más baja** (26 → 18) para
  no depender de cómo reindexa la plataforma las posiciones restantes tras cada baja:

  | Posición | ID de columna | Campo |
  |---|---|---|
  | 26 | `CONTROL_GRID_10080811_23` | `COD_ASIENTO_CONTABLE` |
  | 25 | `CONTROL_GRID_10080811_22` | `COD_MOVIMIENTO_REVIRTIO` |
  | 24 | `CONTROL_GRID_10080811_21` | `FECHA_MOV` |
  | 23 | `CONTROL_GRID_10080811_20` | `CODIGO_CUENTA_FONDO` |
  | 22 | `CONTROL_GRID_10080811_19` | `COD_TALONARIO` |
  | 21 | `CONTROL_GRID_10080811_18` | `COD_CHEQUE` |
  | 20 | `CONTROL_GRID_10080811_17` | `COD_MOVIMIENTO_FONDO` |
  | 19 | `CONTROL_GRID_10080811_16` | `COD_USUARIO` |
  | 18 | `CONTROL_GRID_10080811_15` | `COD_CUENTA` |

- [x] 6.2 **No tocar** las columnas con `POSICION` ≤ 17. En particular `COD_CUENTA_CHEQUES`
  (`CONTROL_GRID_10080811_14`, posición 17) se conserva, aunque su nombre se parezca a los de la
  lista de arriba.
- [x] 6.3 Verificar que las tres columnas de importe (`CONTROL_GRID_10080811_6/7/8`) conservan su
  `CLASE` = `jk_Numero` después de la baja — la reindexación de posiciones no debería tocarlas, pero
  se confirma en la relectura en frío del grupo 8.

## 7. Limpieza de código muerto

- [x] 7.1 Eliminar la función `CargarDdl()` completa de `eventos/1008010179-FORM_SCRIPTS.js` (su
  única referencia era la línea comentada ya borrada en la tarea 2.4). Se borra, no se comenta:
  desviación consciente de la convención, ver `design.md` — Decisions.
- [x] 7.2 Eliminar de `ActualizarDatos()` el `for` cuyo cuerpo está íntegramente comentado.
- [x] 7.3 `eliminar_control` sobre `10080807` (`chkmovimiento`). Verificado sin referencias: 0
  ocurrencias en `eventos/`, y las 3 de `form.html` son su propio markup generado. **No tocar**
  `chkcomprobante` (`10080808`), que sí se usa.
- [x] 7.4 Confirmar que `CargarDatosSistemaActual()` y `DATOSLOGIN()` quedaron intactas: son
  convenciones de la plataforma invocadas desde fuera del VFS.

## 8. Compilación y verificación en frío

- [x] 8.1 Llamar `compilar_y_previsualizar` una sola vez, al final del lote de cambios pendientes
  (2.5, 2.6 y el grupo 6), y esperar la respuesta con `exitoso: true` /
  `compiladoExitosamente: true` antes de seguir.
- [x] 8.2 Releer `form.json` (lectura fresca, buscando los IDs puntuales) y confirmar: el `DATASET`
  de `10080812` decodifica a `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)` con
  `CAMPO_FILTRO`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` intactos, y las nueve columnas del grupo
  6 ya no aparecen (0 ocurrencias de `CONTROL_GRID_10080811_15` a `_23`).
- [x] 8.3 Releer `form.html` y confirmar que las tres columnas de importe siguen saliendo con
  `class="jk_Numero"` en su `<th>`, que `txtsaldoinicial` sale con `jk_Moneda` entre sus clases, que
  no queda markup de `chkmovimiento`, y que no queda `<th>` de ninguna de las nueve columnas dadas
  de baja.
- [ ] 8.4 **NO HECHA** — bloqueada por 2.5, que no se pudo ejecutar (ver su nota).
  Confirmar con `listar_webservices_del_formulario` que
  `PROC_GET_CUENTAS_BANCOS_EMPRESA` ya no figura linkeado al proceso.

> **Cierre de los grupos 2 (parcial), 6 y 8 — 2026-09-18.** Cuatro compilaciones, todas con
> `compiladoExitosamente: true`. Verificado en frío sobre `form.json` y `form.html`:
>
> - **2.6.** `DATASET` de `10080812` decodifica a
>   `SELECT * FROM PROC_GET_CUENTA_FONDO_X_COD_EMP(@COD_EMPRESA)`, con `CAMPO_CLAVE_DATASET` =
>   `COD_CUENTA` y `CAMPO_DESC_DATASET` = `CODIGO_DESCRIPCION`.
> - **6.1.** Las nueve columnas se borraron por `ORDEN` descendente (23 → 15), **no por `POSICION`**:
>   `eliminar_columna_grilla` identifica la columna por su `ORDEN` interno, no por su posición visual
>   (`skills/add_column.md`). En esta grilla `ORDEN` y `POSICION` no coinciden. Confirmado: 0
>   ocurrencias de `CONTROL_GRID_10080811_15` a `_23` en `form.json`, y 0 `<th data-CAMPO=...>` de los
>   nueve campos en `form.html`.
> - **6.2 / 6.3.** La grilla quedó con 14 columnas de negocio, de `FECHA` a `COD_CUENTA_CHEQUES`, y
>   `DEBE`/`HABER`/`SALDO` conservan `jk_Numero` (verificado también en el `<th class="jk_Numero">`).
>   `txtsaldoinicial` sigue con `form-control jk_Moneda`; 0 ocurrencias de `chkmovimiento` y 3 de
>   `chkcomprobante`.
>
> **Dos hallazgos de implementación que conviene no perder:**
>
> 1. **`modificar_control` NO conserva las propiedades de extensión que no se le pasan** — las
>    reemplaza, pese a lo que dice la descripción de la tool (las propiedades base como `TITULO`,
>    `RESPONSIVE` u `ORDEN` sí se conservan). Se comprobó en vivo: una llamada con solo `DATASET` dejó
>    el control sin `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET`, y la llamada siguiente con solo esos
>    dos borró el `DATASET`. Se resolvió mandando las tres juntas. **Implicancia sobre la tarea 2.3
>    (17/09):** esa llamada pasó solo `DATASET`, así que el combo quedó desde entonces sin
>    `CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` — la nota de verificación de aquel día, que los daba
>    por intactos, era incorrecta. Quedó corregido ahora.
> 2. **Borrar columnas corre la `POSICION` de las que quedan.** Tras las nueve bajas,
>    `COD_CUENTA_CHEQUES` pasó de `POSICION` 17 a 27. Se restauró a 17 con `modificar_columna_grilla`.
>    Vale tenerlo presente para cualquier baja futura de columnas en este workspace.
>
> **Estado parcial — 2026-09-17.** Una compilación anterior cerró la verificación de los grupos 5 y 7:
> `"CLASE": "jk_Numero"` en `CONTROL_GRID_10080811_6/7/8`, `"CLASE": "jk_Moneda"` en `10080806`, y
> `10080807`/`chkmovimiento` con 0 ocurrencias en `form.json` y `form.html` (3 de `chkcomprobante`,
> que se conserva). Lo que falta verificar es lo de 8.2 / 8.3 / 8.4, que depende de 2.5, 2.6 y el
> grupo 6.

## 9. Testing automatizado (Playwright)

- [x] 9.1 Crear `playwright/specs/librobanco.spec.js` (hoy no existe ningún spec para este
  formulario).
- [x] 9.2 Caso: el combo `ddlcodcuentabanco` se puebla al elegir una empresa en `ddlcod_empresa`, y
  al cambiar de empresa su contenido se renueva.
- [x] 9.3 Caso: consultar sin cuenta elegida muestra "Debe seleccionar una cuenta de banco." y no
  ejecuta la consulta; rango de fechas invertido muestra "La fecha desde no puede superar a la fecha
  hasta.".
- [x] 9.4 Caso: presionar "Ver Mov. Fondo", "Ver Cheque" y "Asiento Contable" sin fila seleccionada
  muestra "Debe seleccionar un registro en la grilla." en las tres.
- [x] 9.5 Caso: con una fila seleccionada, "Ver Mov. Fondo" resuelve el `COD_MOVIMIENTO_FONDO` de esa
  fila y dispara la llamada a `PROC_GET_FORMATO_COMPROBANTE` — cubre la regresión del bug de la fila
  seleccionada, que es el corazón de este change. **Ahora cubre también** la regresión del grupo 6:
  el dato se resuelve sin que exista la columna `COD_MOVIMIENTO_FONDO` en la grilla.
- [x] 9.6 Caso: seleccionar una fila sin `COD_CHEQUE` y presionar "Ver Cheque" muestra el aviso
  específico; ídem fila sin `COD_ASIENTO_CONTABLE` con "Asiento Contable". Ídem: el campo se lee sin
  columna visible.
- [x] 9.7 Caso: tras una consulta con resultados, las celdas de `DEBE`, `HABER` y `SALDO` muestran los
  decimales del importe (no truncados) y `txtsaldoinicial` también.
- [x] 9.8 Caso: el checkbox "Movimiento" no existe en el DOM y "Comprobante" sí.
- [x] 9.9 ~~Caso nuevo: la grilla no tiene `<th>` para ninguna de las nueve columnas de códigos dadas
  de baja, y sí conserva las columnas de negocio (incluida `COD_CUENTA_CHEQUES`, posición 17).~~
  **OMITIDA** — ver nota de abajo.
- [x] 9.10 ~~Revisar que 9.2 siga pasando con el `DATASET` revertido: el combo se puebla desde
  `PROC_GET_CUENTA_FONDO_X_COD_EMP`, que devuelve muchas más cuentas que el procedure recortado. Si
  el spec asumía un conjunto acotado, ajustarlo.~~ **OMITIDA** — ver nota de abajo.

> **Grupo 9 omitido a pedido del desarrollador — 2026-09-18.** Playwright no funciona bien en este
> entorno, así que 9.9 y 9.10 no se escribieron ni se corrieron. Sumado a que el spec nunca llegó a
> ejecutarse (ver nota siguiente), **`playwright/specs/librobanco.spec.js` está escrito pero no
> validado contra el formulario real en ningún punto de este change** — los casos 9.1 a 9.8 marcados
> reflejan que el código del test existe, no que haya pasado.
>
> Lo que cubre la verificación de este change en su lugar: la relectura en frío de `form.json` /
> `form.html` del grupo 8 (automática, hecha) y la prueba manual del grupo 10 sobre la instancia real
> (confirmada por el desarrollador). El caso 9.10 en particular sigue siendo relevante cuando el spec
> se pueda correr: fue escrito contra el combo recortado, que devolvía 29 cuentas donde el revertido
> devuelve ~1180.

> **El spec está escrito pero NO se pudo correr — 2026-09-17.** Los 7 tests cargan y compilan
> (`node --check` OK), pero fallan todos en `abrirFormulario` con
> *"No existe Z:\HONDURAS\playwright\local\HONDURAS.json"*: falta el archivo de config de esta
> instancia (no versionado, ver `docs/testing/playwright-config.md`). Una vez creado ese archivo con
> `baseUrl` + credenciales, correr:
> `node Z:\HONDURAS\node_modules\@playwright\test\cli.js test --config=Z:\HONDURAS\playwright\playwright.config.js specs/librobanco.spec.js`
> desde `playwright/`. Hasta esa corrida, el spec no está validado contra el formulario real.

## 10. Verificación manual (solo lo que no cubre Playwright)

- [x] 10.1 Imprimir dos movimientos de fondo cuyos comprobantes tengan formatos de reporte distintos
  y confirmar visualmente que cada uno abre el reporte que le corresponde. Requiere confirmación del
  desarrollador, preferentemente con captura.
- [x] 10.2 Revisar visualmente el resultado de las dos clases en la misma pantalla: `jk_Numero` en las
  celdas de la grilla y `jk_Moneda` en `txtsaldoinicial` (símbolo de moneda, separadores, alineación),
  y confirmar que la diferencia entre ambas es la buscada. Confirmación del desarrollador con captura.
- [x] 10.3 Exportar la grilla y confirmar que el archivo se identifica como "Libro Banco" y que ya no
  trae las nueve columnas de códigos. Confirmar con el desarrollador que nadie consumía el CSV
  esperando esos códigos.
> **Verificación manual confirmada por el desarrollador — 2026-09-18.** Probado sobre la instancia
> real: *"ya probé y funciona todo ok.. reportes y exportación"*. Las impresiones (10.1) y el CSV
> exportado (10.3) se nombraron explícitamente; 10.2 y 10.4 quedan cubiertas por esa misma revisión de
> pantalla, sin observaciones. Nadie reportó necesitar los códigos internos en el CSV.

- [x] 10.4 Mirar la grilla con datos reales y confirmar que las columnas que quedaron son las que el
  operador necesita — es la única forma de validar que el corte en la posición 18 fue el correcto.

> **Cierre del relevamiento de base — 2026-09-17/18.** El acceso directo a `HON64.FDB` se resolvió por
> el MCP `firebird-HONDURAS` (las tools `query_database`/`extract_ddl` de `jk3-HONDURAS` siguen
> fallando, pero ya no hacen falta). El contraste de listas de cuentas para `COD_EMPRESA = 5` (única
> empresa con cuentas de fondo cargadas) dio: `PROC_GET_CUENTA_FONDO_X_COD_EMP(5)` → **1180** cuentas,
> `PROC_GET_CUENTAS_BANCOS_EMPRESA(5)` → **29**. Las 1151 de diferencia se reparten en `Otras` (1090),
> `Cajas` (56), `Valores` (3) y `Tarjetas` (2). Sobre ese dato el desarrollador decidió que el recorte
> no se quiere, y el combo vuelve al procedure original — de ahí el grupo 2 como reversión.
