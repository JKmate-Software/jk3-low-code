## 1. Validaciones previas al DDL (`design.md`, "Validaciones pendientes")

Cada task se cierra con la respuesta anotada acá. Si una respuesta cambia el SP o el spec, primero
`jkmate-update` (script, spec, design) y después se marca. Hasta cerrar 1.1, 1.3 y 1.4 no se pide confirmación
del script (grupo 2).

Las consultas para enviar están en `docs/changes/amo-consulta-afectacion-cuentas-contables-consultas.md`. Las
envía el desarrollador por su canal; el agente no las envía.

- [x] 1.1 V1 — `*_TRAS` (consulta 1a, APELAEZ): elegir entre excluirlas (recomendado), dejarlas o traducirlas a
  la contable del fondo. Anotar la decisión y quién la tomó.

  **Resuelto 2026-10-26: se excluyen** (decisión comunicada por el desarrollador). Se sacaron las 10 ramas del
  script y se actualizaron el encabezado, el spec y el design. Prueba con `query_database` de la CTE de 53
  ramas: 4.859 filas, 4.859 claves distintas, 0 fuera del plan y 0 `_TRAS`.
- [x] 1.2 V2 — Entidades dadas de baja: **se listan todas, como pide la tarea** (decisión del desarrollador,
  2026-10-26). Son 343 de 4.859 asignaciones en DESARROLLO. El SP no las filtra y no devuelve `FECHA_BAJA`.
- [x] 1.3 V3 — Filtro por cuenta (consulta 1b, APELAEZ): se mantiene exacto hasta confirmar si hacen falta
  subcuentas (hoy un rubro da la grilla vacía). Anotar la respuesta.

  **Resuelto 2026-10-26: el filtro es por cuentas imputables** (decisión del desarrollador), con coincidencia
  exacta y sin subcuentas.
  - El SP no cambia: ya filtraba por igualdad.
  - `CUENTA` pasó a `DATASET` = `SELECT * FROM PROC_GET_CUENTAS_IMPUTABLES(NULL)` (334 cuentas).
  - Las 16 asignaciones de DESARROLLO que apuntan a cuentas no imputables se ven sin filtro de cuenta (`design.md`,
    Risks).
- [x] 1.4 V5 — Contrato del SP (consulta 2, RGOMEZ): confirmar que las siete columnas y los tres filtros sirven
  para el reporte, sin `RESULTADO`/`MENSAJE_ERROR` (D2). Anotar la respuesta, incluido si pide columnas extra.

  **Conformidad provisoria, 2026-10-26** (respuesta de RGOMEZ transmitida por el desarrollador). Todavía no
  empezó el reporte Stimulsoft, así que no sabe con certeza qué columnas va a necesitar. Considera que las siete
  probablemente alcanzan y avisará si necesita otra.
  - Se avanza con las siete columnas actuales, sin agregar ninguna por anticipado.
  - No es una validación definitiva del reporte: la compatibilidad queda pendiente en la 5.6.
- [ ] 1.5 V4 — Excel (consulta 3, responsable del runtime web). Anotar:
  - cuándo se publica `cWebapiJKMT.js` con `exportar` en DESARROLLO y en el servidor del cliente;
  - si la API tiene `Export/GenerarExcel` y la carpeta `temp`;
  - si `exportar` es la convención prevista.

  No bloquea el DDL; bloquea la 5.3. No se implementa la alternativa con `XLSX` sin esta respuesta.

  **Reverificado 2026-11-17, sin cambios:** `:7950/js/cWebapiJKMT.js` sigue con Last-Modified del 04/09/2025
  (7.078 bytes), sin `exportar(` ni `GenerarExcel`; `GET :7951/api/Export/GenerarExcel` da 404, igual que una
  ruta inexistente. Sigue abierta hasta la respuesta de la consulta 3.

## 2. Base de datos (script en `db-scripts/consulta_afectacion_cuentas/pendientes/`)

- [x] 2.1 Crear `PROC_LIST_AFECTACION_CUENTAS` según `01-proc-list-afectacion-cuentas.sql`, ya ajustado con lo
  que dejaron 1.1 a 1.4. Es un objeto nuevo, así que no lleva rollback: el inverso está en el encabezado.
  Verificar con `extract_ddl` la firma:
  - entrada: `P_COD_CUENTA`, `P_TABLA`, `P_ENTIDAD`;
  - salida: `TABLA`, `COD_ENTIDAD`, `ENTIDAD`, `ROL_CUENTA`, `COD_CUENTA`, `CODIGO_JERARQUICO`,
    `DESCRIPCION_CUENTA`.

  Verificar con `query_database`:
  - (a) `SELECT TABLA, COUNT(*) FROM PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL) GROUP BY 1`: los conteos
    coinciden con la tabla de Context de `design.md` (4.859 en total), salvo que los datos hayan cambiado.
  - (b) Ninguna fila tiene espacios a la derecha en `TABLA` ni en `ROL_CUENTA`.
  - (c) `SELECT DISTINCT ROL_CUENTA` no trae nada con `NIF`, `TRAS` ni `FONDO_1`.
  - (d) `(NULL, 'MOVIMIENTOS_FONDOS', NULL)` y `(-1, NULL, NULL)` devuelven cero filas, sin error.
  - (e) Una `COD_CUENTA` asignada en más de una tabla: con `(<esa cuenta>, NULL, NULL)` vuelven todas sus
    asignaciones y ninguna de otra cuenta.
  - (f) `(NULL, 'ARTICULOS', '<parte de una descripción en minúsculas>')` trae solo artículos cuya `ENTIDAD`
    contiene ese texto.
  - (g) Las entidades con `FECHA_BAJA` aparecen (1.2).
  - (h) Sin duplicados ni claves nulas:
    - `SELECT TABLA, COD_ENTIDAD, ROL_CUENTA, COUNT(*) FROM PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL)
      GROUP BY 1, 2, 3 HAVING COUNT(*) > 1` devuelve cero filas;
    - el conteo de filas con `TABLA`, `COD_ENTIDAD` o `ROL_CUENTA` nulos da 0.

    No se usa `COUNT(DISTINCT concatenación)`: pierde las claves NULL, el separador puede generar colisiones y no
    nombra el duplicado (ver la revisión del DDL).

  **Hecho 2026-10-26.** El desarrollador revisó y confirmó el script y lo corrió a mano en SQLHammer sobre
  DESARROLLO (`firebird-escritura` no conectado). Avisó que las dos consultas de (h) no devolvieron filas y que el
  conteo de claves nulas dio 0. Quedó en `aplicados/20261026-01-proc-list-afectacion-cuentas.sql` con el
  encabezado de trazabilidad (`Server: manual`); el contenido es idéntico al revisado.

  Verificado por el agente con `query_database` y `extract_ddl`:
  - **El SP aplicado es el revisado:** existe, es válido (`RDB$VALID_BLR` = 1), con 3 parámetros de entrada y 7 de
    salida. Su fuente mide 11.514 caracteres, igual que el cuerpo del archivo, con el mismo texto.
  - (a) Por tabla: `ARTICULOS` 3.551, `CUENTAS_FONDOS` 872, `CONCEPTOS_COMPRAS` 389, `CAT_RECARGOS` 15,
    `CAT_GASTOS` 13, `CAT_DESCUENTOS` 11, `ALICUOTAS` 4 y `GASTOS` 4: total 4.859, como el design.
  - (b) 0 filas con espacios a la derecha en `TABLA` o `ROL_CUENTA`.
  - (c) 0 roles `TRAS`, `NIF` o `FONDO_1`; hay 12 roles distintos.
  - (d) `MOVIMIENTOS_FONDOS` → 0 filas; cuenta -1 → 0 filas, sin error.
  - (e) Cuenta 1719 → 25 filas, todas de esa cuenta.
  - (f) `'cuota'` en `ARTICULOS` → 8 filas, todas de artículos con "cuota" en la descripción.
  - (g) Las bajas se listan. `' articulos '` con entidad en blanco devuelve los 3.551: normaliza y no filtra.
  - (h) `GROUP BY … HAVING COUNT(*) > 1` → 0 filas; 0 claves nulas.
  - (i) 0 filas con `CODIGO_JERARQUICO` nulo o marcadas `(No existe en el plan de cuentas)`.
  - Las 16 asignaciones a cuentas no imputables salen sin filtro (16), con filtro de tabla (10 en `CAT_GASTOS`)
    y de entidad (2 en `GASTOS` con "prueba").
  - (i) Las filas con `CODIGO_JERARQUICO` nulo son exactamente las de `DESCRIPCION_CUENTA` =
    `(No existe en el plan de cuentas)`, y su `COD_CUENTA` no está en `CUENTAS`.

## 3. Formulario nuevo `abm/consulta_afectacion_cuentas`

- [x] 3.1 V6, aprobado por el desarrollador el 2026-10-26: categoría 415 "Listados", subcategoría "Cuentas",
  módulo Contabilidad. Crear el formulario con `crear_formulario`: proceso
  `abm/consulta_afectacion_cuentas`, nombre "Consulta de Afectación de Cuentas Contables", plantilla 1, sin
  `NOMBRE_TABLA`, con esos valores. Si la tool falla, lo crea el desarrollador
  desde el IDE JK3. Verificar:
  - con `query_database`, el `COD_PROCESO_SISTEMA` asignado;
  - que existe `JK3-ADA/Forms/<codProceso>-consulta_afectacion_cuentas/`;
  - leer su `AGENTS.md` antes de seguir;
  - que `NOMBRE` no quedó con espacios o tabuladores adelante.

  **Avance 2026-10-26:** `crear_formulario` falló dos veces con un error genérico, sin rastro en el log de ADA
  VFS:
  - primero con categoría, subcategoría, módulo y descripción;
  - después solo con proceso, nombre, categoría y plantilla.

  Las dos veces se verificó con `query_database` que no quedó ningún proceso creado. En el mismo entorno falla
  también `listar_categorias_proceso` (falta `disCatProcesosJK3`). **Bloqueada:** lo crea el desarrollador desde
  el IDE JK3 con estos valores:
  - proceso `abm/consulta_afectacion_cuentas`;
  - nombre "Consulta de Afectación de Cuentas Contables";
  - categoría 415, subcategoría "Cuentas", plantilla 1, módulo Contabilidad.

  **Hecho 2026-10-26:** lo creó el desarrollador desde el IDE JK3. **Queda: 111741714.** Verificado con
  `query_database` y `form.json`:
  - proceso, nombre, categoría 415, subcategoría "Cuentas", plantilla 1;
  - solo `MODULO_CONTABILIDAD` = 1;
  - `NOMBRE_TABLA` vacío;
  - sin espacios ni tabuladores al principio.

  Está montado en `JK3-ADA/Forms/111741714-consulta_afectacion_cuentas/` y se leyó su `AGENTS.md`. Detalle
  cosmético: el IDE guardó `DESCRIPCION` recortada a 100 caracteres ("…conceptos, catego").
- [x] 3.2 Crear el webservice con `crear_webservice_desde_procedure('PROC_LIST_AFECTACION_CUENTAS')`, que lo
  linkea al formulario. Requiere 2.1 en `aplicados/`. Verificar:
  - con `consultar_parametros_webservice`, los tres parámetros `P_*` y su tipo;
  - con `listar_webservices_del_formulario`, que quedó linkeado;
  - que `dependencias/dependencias.json` lo lista.

  **Hecho 2026-10-26**, autorizado por el desarrollador y limitado al registro del webservice y su vínculo.
  - **Alcance revisado antes de crear.** `PROC_AUTOGENERAR_WS_FROM_PROC`, `PROC_INS_METODOS_WEBSERVICES`,
    `PROC_CL_TOMAR_METODO_WEBSERV`, `PROC_INS_PARAMS_METODOS_WEBSERV` y los triggers `_BI` escriben solo en
    `METODOS_WEBSERVICES` (alta, y la toma por el desarrollador sobre esa misma fila), `PARAMS_METODOS_WEBSERV` y
    `PROC_SIST_METODOS_WEBSERVICES`, y avanzan sus generadores.
  - **Resultado:** `COD_METODO_WEBSERVICE` 111741965 (`reutilizado: false`), `DATASET_PROCEDURE`, categoría
    1000, `SELECT * FROM PROC_LIST_AFECTACION_CUENTAS(@P_COD_CUENTA, @P_TABLA, @P_ENTIDAD)`, sin token. Queda
    tomado por OCAMPOA (1117419).
  - **Parámetros:** `P_COD_CUENTA` Integer, `P_TABLA` VarChar(31), `P_ENTIDAD` VarChar(100).
  - **Vínculo:** activo con el formulario 111741714; `listar_webservices_del_formulario` muestra 6 (los 5 de la
    plantilla y este). `dependencias.json` y `dependencias/webservices/PROC_LIST_AFECTACION_CUENTAS.md` ya lo
    incluyen.
  - **Diferencia contra la foto previa:** +1 método, +3 parámetros, +1 vínculo y ninguna otra fila nueva en esas
    tablas. Las versiones de los controles del formulario no cambiaron (39).
- [x] 3.3 Crear los controles con `crear_control`, con ancho solo por `RESPONSIVE` y layout según D5:
  - `CUENTA`: SELECT AJAX (17), con las cuatro propiedades de dataset juntas. `DATASET` =
    `SELECT * FROM PROC_GET_CUENTAS_IMPUTABLES(NULL)` (V3), `CAMPO_CLAVE_DATASET` = `COD_CUENTA`,
    `CAMPO_DESC_DATASET` = `CODIGO_DESCRIPCION`.
  - `TABLA`: SELECT (15), sin `DATASET`.
  - `ENTIDAD`: INPUT TEXT (1).
  - `BTN_BUSCAR` ("Buscar") y `BTN_EXPORTAR` ("Excel"): botón (25).
  - `GRILLA_AFECTACION`: SELGRID (20).

  Verificar en la respuesta de cada llamada el ID creado.

  **Hecho 2026-10-26:** `CUENTA` 1117412455, `TABLA` 1117412456, `ENTIDAD` 1117412457, `BTN_BUSCAR` 1117412458,
  `BTN_EXPORTAR` 1117412459 y `GRILLA_AFECTACION` 1117412460.
  - `CUENTA`, `TABLA` y `ENTIDAD` van en `col-md-6`, los botones en `col-md-2` y la grilla en `col-md-12`.
  - La tool asignó `ORDEN` desordenados (`CUENTA` 6, y 5 repetido en `BTN_EXPORTAR` y la grilla). Se fijaron 1 a
    6 con `modificar_control`.
  - Por V3 (1.3), el `DATASET` de `CUENTA` se cambió a `SELECT * FROM PROC_GET_CUENTAS_IMPUTABLES(NULL)`, con
    `modificar_control` y las cuatro propiedades de dataset juntas. Después se compiló (`exitoso: true`). La
    última versión en `PROCESOS_SISTEMAS_CONTROLES` (modificación 12) y `form.json` muestran el nuevo
    `DATASET`, clave `COD_CUENTA` y descripción `CODIGO_DESCRIPCION`.
- [x] 3.4 Agregar a `GRILLA_AFECTACION`, con `agregar_columna_grilla` y en el orden de D5, las seis columnas
  INPUT TEXT (1): `TABLA`, `COD_ENTIDAD`, `ENTIDAD`, `ROL_CUENTA`, `CODIGO_JERARQUICO` y `DESCRIPCION_CUENTA`.
  Verificar en la respuesta de cada llamada el ID de columna.

  **Hecho 2026-10-26:** columnas 1 a 6 (`CONTROL_GRID_1117412460_1` a `_6`), con `modificar_columna_grilla`:
  `TITULO`, `CAMPO`, tipo 1, no editables.
- [x] 3.5 `compilar_y_previsualizar` hasta `exitoso: true`. Después, con una lectura fresca de `form.json` y
  `form.html`, buscando por ID:
  - los seis controles, con su `COD_TIPO_CONTROL`;
  - el `DATASET` de `CUENTA`, decodificado de base64;
  - las seis columnas, sin `jk_Moneda`;
  - `NOMBRE_TABLA` vacío y ningún `"COD_TIPO_CONTROL": 19`.

  Si Grep devuelve contenido viejo, verificar con `obtener_estado_formulario`.

  **Hecho 2026-10-26:** dos compilaciones con `exitoso: true`. En la relectura de `form.json` y `form.html`:
  - tipos 17, 15, 1, 25, 25 y 20;
  - `ORDEN` 1 a 6;
  - `DATASET` de `CUENTA` = `SELECT * FROM PROC_GET_CUENTAS ORDER BY DESCRIPCION`, con `COD_CUENTA` /
    `CODIGO_DESCRIPCION`. Más tarde se cambió a las cuentas imputables por V3 (ver 3.3);
  - seis columnas sin clase;
  - `NOMBRE_TABLA` vacío y ningún tipo 19.

  Nota: el acento del placeholder de `ENTIDAD` se ve como carácter de reemplazo en la proyección de `form.html`.
  Pasa igual en 111741713 ("Selección"); es un efecto de la proyección del VFS, no del control.
- [x] 3.6 Crear el evento `SCRIPTS` con `crear_evento_formulario`: `ultimosFiltros`, `ultimaCantidad`,
  `limpiarResultado`, `armarFiltros`, `buscarAfectacion` y `exportarExcel` (D6, D7).
  - Solo `WebserviceJKMT.Ejecutar` / `WebapiJKMT.exportar`, jQuery, `let`, `BSAlert`.
  - Líneas de 120 caracteres como máximo.

  Verificar releyendo en frío `eventos/<codProceso>-FORM_SCRIPTS.js`: las piezas están, y `exportarExcel` pasa
  `callbackError` y una copia de `ultimosFiltros`.

  **Hecho 2026-10-26.** El evento se llama `SCRIPTS` (tipo 1030); con `SCRIPT` la tool lo rechaza sin crear
  nada. Relectura en frío de `eventos/111741714-FORM_SCRIPTS.js`:
  - 81 líneas, máximo 113 columnas, sintaxis OK (`node --check`);
  - funciones `cargarTablas`, `limpiarResultado`, `armarFiltros`, `buscarAfectacion` y `exportarExcel`.

  `exportarExcel` controla `typeof WebapiJKMT.exportar` antes de llamarlo, para que en un runtime sin la función
  avise con `BSAlert` en vez de tirar "is not a function" (D7). Es un control, no una exportación alternativa.
  Corrección del 2026-10-26: `buscarAfectacion` copia los filtros antes de `WebserviceJKMT.Ejecutar` (ver 5.2).
- [x] 3.7 Crear el evento `onLoad` con `crear_evento_formulario`: carga en `TABLA` la opción "Todas" (valor
  vacío) y las nueve tablas. Verificar releyendo el `.js` del evento.

  **Hecho 2026-10-26:** `FORM_onLoad.js` = `cargarTablas();`. Las opciones se arman en `SCRIPTS` a partir de la
  constante `TABLAS_AFECTACION`.
- [x] 3.8 Confirmar en `relaciones_controles` de `skills/esquema-eventos.json` que el botón (25) admite el evento
  2, `click`. Después crear con `crear_evento_control` el de `BTN_BUSCAR` (llama a `buscarAfectacion()`) y el de
  `BTN_EXPORTAR` (llama a `exportarExcel()`). Verificar releyendo cada `.js`.

  **Hecho 2026-10-26:** `relaciones_controles["25"]` incluye el 2 (`click`). Se crearon
  `111741714-1117412458-BTN_BUSCAR_CLICK.js` (`buscarAfectacion();`) y
  `111741714-1117412459-BTN_EXPORTAR_CLICK.js` (`exportarExcel();`).
- [x] 3.9 `compilar_y_previsualizar` hasta `exitoso: true`. Después, con una lectura fresca de `form.html` (o
  del `JAVASCRIPT` del proceso con `query_database`), verificar:
  - que figuran `buscarAfectacion`, `exportarExcel` y `WebapiJKMT.exportar`;
  - que los dos clicks están enlazados a sus botones.

  **Hecho 2026-10-26:** compilación con `exitoso: true`. El JS no está en `form.html`; se verificó en
  `PROCESOS_SISTEMAS.JAVASCRIPT` (5.513 caracteres): están las dos funciones, `WebapiJKMT.exportar`,
  `cargarTablas();` y los enlaces `$("#BTN_BUSCAR ").on("click", BTN_BUSCAR_CLICK)` y
  `$("#BTN_EXPORTAR ").on("click", BTN_EXPORTAR_CLICK)`.

## 4. Manifiesto de pruebas

- [x] 4.1 Agregar el formulario a `playwright/formularios.json`, con el formato de las demás entradas
  (`codProcesoSistema`, `proceso` `consulta_afectacion_cuentas`, `nombre`, `modulos`,
  `excluirDelRitualGenerico: false`). Verificar que el JSON sigue siendo válido
  (`node -e "require('./playwright/formularios.json')"`).

  **Hecho 2026-10-26:** entrada 111741714 / `CONTABILIDAD`, en orden alfabético (entre `constantes` y
  `consulta_aspirante`), con fin de línea CRLF como el resto. JSON válido, 2.195 formularios.

## 5. Testing

### Testing automatizado (Playwright)

- [x] 5.1 Correr el smoke genérico: `npm test -- -g "consulta_afectacion_cuentas" --project=DESARROLLO` (desde
  la carpeta real del repo; nunca `npm install` dentro de `playwright/`). Lo cubre `_smoke.spec.js` por el
  manifiesto: no hace falta spec puntual. Verde = abre y los controles responden. No es aval funcional.

  **Hecho 2026-10-26:** 1 passed en DESARROLLO (`111741714-consulta_afectacion_cuentas abre y sus controles
  responden`). Se corrió antes de crear el SP: el smoke no presiona Buscar, así que no depende de él. Si después
  cambia la estructura del formulario, se repite.

### Testing con Claude in Chrome

- [x] 5.2 En DESARROLLO, ejercitar el formulario y anotar lo visto:
  - (a) Buscar sin filtros: la grilla muestra todas las asignaciones.
  - (b) El combo `CUENTA` ofrece solo cuentas imputables. Elegir una asignada y buscar: solo esa cuenta.
  - (c) `TABLA` = `ARTICULOS` más texto en `ENTIDAD`: solo artículos que lo contienen.
  - (d) Una combinación sin resultados: `BSAlert` y grilla vacía.
  - (e) Ningún error en consola.

  El desarrollador confirma el resultado con captura o con una descripción de lo visto.

  **Avance 2026-10-26 (sin confirmar).** Claude in Chrome no está disponible en esta sesión. Se ejercitó con un
  spec Playwright temporal, ya borrado, contra el runtime de DESARROLLO a 1366×768. Solo consultas.
  - (b) Combo `CUENTA` con "ACTIVO": ofrece solo 3 imputables (238, 215 y 216); no aparecen los rubros "2,
    ACTIVO", "3, ACTIVO CORRIENTE" ni "21, ACTIVOS INTANGIBLES".
  - (a) Buscar sin filtros: 4.859 filas en la grilla, 10 por página. Sin aviso.
  - (b) Cuenta "68, Gastos de Oficina" (1719): 25 filas.
  - (c) `ARTICULOS` + "cuota": 8 filas, todas de `ARTICULOS`.
  - (d) "zzqqxxnoexiste": `BSAlert` "No hay cuentas asignadas para los filtros elegidos." y grilla vacía.
  - Excel sin buscar: `BSAlert` "No hay datos para exportar. Primero realice una busqueda.".
  - Excel con datos (`typeof WebapiJKMT.exportar` = `'undefined'`): `BSAlert` "La exportacion a Excel todavia no
    esta disponible en este servidor.", sin error de JS.
  - (e) Ningún `pageerror`. Hay tres 404 en consola, que son del entorno: `fullcalendar/timegrid/main.min.css`,
    `fullcalendar/timegrid/main.min.js` y `abm/images/footer_bg.gif`. Aparecen igual en 111741713.
  - Capturas en el scratchpad de la sesión: `prueba-sin-filtros.png` y `prueba-articulos-cuota.png`.
  - **Hallazgo, corregido el 2026-10-26 con autorización del desarrollador:** `ultimosFiltros` guardaba, además
    de los filtros, `_nombreMetodo_`, `_COD_PROCESO_SISTEMA_`, `_coddesarrollador_` y `_external_`.
    `WebserviceJKMT.Ejecutar` agrega esas claves al objeto que recibe, y `buscarAfectacion` copiaba los filtros
    después de la llamada.
    - **Corrección:** en `eventos/111741714-FORM_SCRIPTS.js` se copia `filtrosBusqueda = $.extend({}, filtros)`
      antes de llamar y se guarda esa copia. Se reescribió el archivo completo.
    - **Relectura en frío contra la copia original:** solo cambian 2 líneas agregadas y 1 modificada. Siguen las
      cinco funciones, las constantes y el control de `exportar`. Sintaxis OK, ninguna línea de más de 120.
    - **Compilación:** `exitoso: true`. En `PROCESOS_SISTEMAS.JAVASCRIPT` está la copia previa, ya no está la
      línea vieja, y siguen los enlaces de los dos botones.
    - **Sin cambios en el SP ni en el webservice:** fuente del SP de 11.514 caracteres y válido; webservice
      111741965 en su versión 1, con 3 parámetros y el vínculo activo.
    - **Prueba automatizada repetida (Playwright, specs temporales borrados).** `ultimosFiltros` contiene solo
      los filtros cargados:
      - sin filtros: `{}` (4.859 filas);
      - cuenta 1719: `{P_COD_CUENTA}` (25);
      - `ARTICULOS` + "cuota": `{P_TABLA, P_ENTIDAD}` (8);
      - 1719 + `ARTICULOS` + "Cafe": `{P_COD_CUENTA, P_TABLA, P_ENTIDAD}` (2);
      - sin resultados: `null`, con aviso.

      La combinación 1719 + `ARTICULOS` + "cuota" da 0 filas también en el SP; el aviso fue correcto.
    - Los avisos de Excel (sin buscar y sin `exportar`) siguen iguales. Sin `pageerror`; solo los tres 404 del
      entorno.

  **Capturas del desarrollador, 2026-10-26.** Coinciden con el SP consultado por el agente con los mismos
  filtros.
  - Cuenta "27, Acreedores Varios" (1677): 1 fila, `CUENTAS_FONDOS` 1073742757 → 5.1.01.02 Acreedores Varios.
    Después, Excel: aviso de exportación no disponible.
  - Entidad "ACTIVO": 5 filas de artículos con "Activo" en la descripción. El filtro no distingue mayúsculas.
  - Entidad "ACTIVO CORRIENTE": aviso "No hay cuentas asignadas…" y grilla vacía. Es correcto: Entidad busca en
    la descripción de la entidad, no en la de la cuenta. Las 4 asignaciones a la cuenta 3.0.00.00 ACTIVO CORRIENTE
    (rubro no imputable) son "CATEGORIA PRUEBA" (`CAT_RECARGOS`), "PRUEBA 6335 INTERESES DE MORA EXENTO" y
    "prueba 123" (`GASTOS`). Se ven sin filtros, o con Tabla o Entidad por el nombre de la entidad.
  - En la primera captura, la columna "SEL" marca la fila elegida ("1 filas seleccionadas"). Es el punto
    pendiente de la 5.4.

  - Sin filtros (dos capturas más): la grilla arranca por 3.0.00.00 ACTIVO CORRIENTE (las 4 filas de rubro no
    imputable) y sigue con 3.1.00.00 Recaudaciones a Depositar Gs. Respeta el orden del SP (código jerárquico,
    cuenta, tabla, entidad, rol). La segunda captura muestra una fila elegida con la columna "SEL".

  La consola (e) solo la cubrió la prueba automatizada.

  **Aprobada por el desarrollador el 2026-11-17**, con lo probado y sus capturas del 2026-10-26.
- [ ] 5.3 Excel (V4). Primero, en la consola del formulario, `typeof WebapiJKMT.exportar`. Si es `'function'`:
  - (a) Buscar con `TABLA` = `CONCEPTOS_COMPRAS`, cambiar `TABLA` a "Todas" sin volver a buscar y exportar: el
    archivo trae solo `CONCEPTOS_COMPRAS` y exactamente las siete columnas del contrato.
  - (b) Exportar sin haber buscado: `BSAlert` y ninguna llamada al servidor.
  - (c) Un error del servidor se muestra con `BSAlert`.

  Si es `'undefined'` (estado al 2026-10-26), anotarlo y dejar la task abierta: el mecanismo depende de la
  respuesta de 1.5 (V4).

  **2026-11-17:** el runtime de DESARROLLO sigue sin `exportar` (ver 1.5). Queda abierta.

### Verificación manual

- [x] 5.4 Layout: que la pantalla respete el mockup de la tarea (filtros arriba, grilla debajo) en el ancho
  habitual del cliente. Confirmación del desarrollador con captura.

  **Avance 2026-10-26:** `capturar_vista_previa_formulario` no está disponible en esta instancia (falta
  `DesignerBaseUrl`). La captura se sacó con un spec Playwright temporal (solo lectura, ya borrado), a 1366×768
  sobre el runtime de DESARROLLO:
  `C:\Users\soporte\AppData\Local\Temp\claude\z--DESARROLLO\f3d74483-3288-497d-b38b-a0e54beb5be4\scratchpad\layout-1366.png`.
  - Fila 1: Cuenta y Tabla. Fila 2: Entidad, Buscar y Excel. Debajo, la grilla con Tabla, Cód. entidad, Entidad,
    Rol cuenta, Cód. jerárquico y Cuenta.
  - El combo Tabla trae "Todas" más las nueve tablas. Los acentos se ven bien en el runtime.
  - Para decidir: la SELGRID muestra además la columna de selección "SEL", que no está en el mockup.

  **Aprobado por el desarrollador el 2026-11-17, con la columna "SEL".** Esa columna viene con la SELGRID, que
  GRID-01 exige en un formulario sin `NOMBRE_TABLA`, y no hay propiedad documentada para ocultarla. No se toca
  la estructura.
- [ ] 5.5 Después del pase a la base de Inmobiliaria de Cortés, revisar con datos reales:
  - qué filas salen como `(No existe en el plan de cuentas)`, en especial `COMPRA_4`, `*_ING_DIF` y
    `FIJA_DESCUENTO`;
  - cuántas asignaciones apuntan a cuentas no imputables (`DE_MOVIMIENTO = 0`), con la consulta de control de
    `design.md` ("Asignaciones a cuentas no imputables"). Hay que confirmar que salen sin filtro de cuenta y con
    los filtros de tabla y entidad;
  - con ese resultado, enviar la consulta 4 de `docs/changes/amo-consulta-afectacion-cuentas-contables-consultas.md`
    al responsable funcional: ¿alcanza el selector de imputables?;
  - la disponibilidad de `exportar` en ese runtime, con el procedimiento de la consulta 3 (JS publicado, API y
    columnas del archivo).
- [ ] 5.6 Compatibilidad con el reporte Stimulsoft (tarea de RGOMEZ). Cuando RGOMEZ empiece el reporte,
  confirmar que las siete columnas y los tres filtros de `PROC_LIST_AFECTACION_CUENTAS` le alcanzan.
  - Si pide una columna o un filtro nuevo, se suma con `jkmate-update`: cambio del SP con su script y su respaldo
    en `rollback/`, porque para entonces el SP ya existe.
  - No se agregan columnas por anticipado.
  - No bloquea el uso del formulario. Si al archivar el change sigue abierta, se decide con el desarrollador si
    pasa como seguimiento a la tarea del reporte.

  Confirmación del desarrollador.
