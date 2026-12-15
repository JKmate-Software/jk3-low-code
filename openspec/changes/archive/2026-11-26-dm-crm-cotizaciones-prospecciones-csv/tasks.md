## 1. Preparación

- [x] 1.1 Guardar el estado previo de la vista de Jardines Paraguay en
  `db-scripts/crm_cotizaciones/rollback/V_PROSPECTACION_MOVIL-paraguay-rollback.sql`: con
  `firebird-clientes` (`base: "jardines-paraguay-test"`, solo lectura) leer `RDB$VIEW_SOURCE` y la
  lista de columnas (`RDB$RELATION_FIELDS` por `RDB$FIELD_POSITION`) y armar el
  `CREATE OR ALTER VIEW V_PROSPECTACION_MOVIL (<19 columnas>) AS <source>`, con una nota en el
  encabezado: en DESARROLLO la vista no existía (su inverso es el `DROP` del script 01); este respaldo
  es para revertir en Paraguay. Verificación: el archivo existe, tiene las 19 columnas desde
  `COD_PROSPECTACION_MOVIL` hasta `SUCURSAL` y ningún `CLIENTES`/`COALESCE`.
- [x] 1.2 Confirmar que `abm/crm_cotizaciones` (111741610) sigue montado y que
  `eventos/111741610-FORM_SCRIPTS.js` y `eventos/111741610-FORM_ONLOAD.js` coinciden con la versión
  vigente de los eventos 1030 y 1000 en BD (mayor `COD_PROCESO_SISTEMA_EVENTO`). Copiarlos a
  `openspec/changes/dm-crm-cotizaciones-prospecciones-csv/respaldo/`. Verificación: hash igual al
  original.

## 2. Base de datos

- [x] 2.1 Aplicar `db-scripts/crm_cotizaciones/pendientes/01_V_PROSPECTACION_MOVIL.sql` (design.md D4).
  Verificación en DESARROLLO: `SELECT COUNT(*) FROM V_PROSPECTACION_MOVIL` = `SELECT COUNT(*) FROM
  PROSPECTACION_MOVIL` (hoy 479), y `RDB$RELATION_FIELDS` lista 24 columnas en el orden del script.
- [x] 2.2 Aplicar `db-scripts/crm_cotizaciones/pendientes/02_PROC_LIST_PROSPECCIONES_VEND.sql`
  (D1, D2, D3, D5). Verificación: `SELECT COUNT(*) FROM PROC_LIST_PROSPECCIONES_VEND(<vendedor con
  prospecciones>, '2012-01-01', CURRENT_DATE)` corre sin error y devuelve las filas de ese vendedor;
  con un `COD_JEFE_EQUIPO` de DESARROLLO devuelve también las de su equipo; con `NULL` devuelve 0.

## 3. Webservice

- [x] 3.1 Crear y linkear el webservice con `crear_webservice_desde_procedure`
  (`nombreProcedure: "PROC_LIST_PROSPECCIONES_VEND"`, formulario 111741610). Verificar con
  `consultar_parametros_webservice` los nombres reales de los parámetros (`P_COD_VENDEDOR`,
  `P_FECHA_DESDE`, `P_FECHA_HASTA`) y que las fechas queden tipo `Date`. Verificación: el webservice
  aparece en `listar_webservices_del_formulario` y en `dependencias/dependencias.json`.

## 4. Controles

- [x] 4.1 Crear con `crear_control` en la raíz de 111741610 el PANEL COLLAPSE (`tipoControl` 201),
  `nombre` "Prospecciones", `columnasBootstrap` "col-md-12", `propiedades: { "ID": "PANEL_PROSPECCIONES" }`
  (design.md D6). Verificación: devuelve `controlId`.
- [x] 4.2 Dentro del panel (`contenedorPadreId` = controlId de 4.1), con `crear_control`:
  `FECHA_DESDE_PROSP` y `FECHA_HASTA_PROSP` (INPUT DATE2, 27, "Fecha desde" / "Fecha hasta",
  `col-md-3`; _2026-11-25: pasadas a INPUT DATE, 18, con `modificar_control` `COD_TIPO_CONTROL: 18`
  a pedido del desarrollador; el JS lee/carga `YYYY-MM-DD`, versión 369 del evento 1030_) y `BTN_DESCARGAR_PROSP` (BUTTON, 25, "Descargar CSV", `col-md-2`), en ese orden.
  Verificación: los tres devuelven `controlId` con el panel como padre.
- [x] 4.3 Mover `PANEL_PROSPECCIONES` antes de `BUSCARCOTIZACION` con `mover_control`
  (`nuevoControlAnteriorId` = id de `BUSCARCOTIZACION`: deja el control ANTES del indicado).
  Verificación: tras compilar, el panel aparece antes de `BUSCARCOTIZACION` en `form.json`.
  _Los hijos quedaron Hasta / Botón / Desde al crearlos; se movió `FECHA_DESDE_PROSP` (1117412562)
  antes de `FECHA_HASTA_PROSP` (1117412563). Orden final en `form.html`: panel (Desde, Hasta,
  Botón) y después `BUSCARCOTIZACION`._
- [x] 4.4 `compilar_y_previsualizar` (esperar `exitoso: true`), releer en frío `form.json` y
  `form.html` buscando `PANEL_PROSPECCIONES`, `FECHA_DESDE_PROSP`, `FECHA_HASTA_PROSP` y
  `BTN_DESCARGAR_PROSP`, y `capturar_vista_previa_formulario`. Anotar acá cómo dibuja el PANEL
  COLLAPSE el encabezado (flecha/ícono, cursor, estado inicial) y el selector del encabezado y del
  cuerpo para D7. Verificación: los cuatro IDs existen, anchos solo en `RESPONSIVE`, y la anotación
  está escrita.
  _Compilado OK (2 veces). Controles: panel 1117412561, desde 1117412562, hasta 1117412563, botón
  1117412564. Dibujo del PANEL COLLAPSE (de `form.html`): wrapper `#PANEL_PROSPECCIONES-COLLAPSE`;
  encabezado `#PANEL_PROSPECCIONES-HEADER` con un `<button data-toggle="collapse"
  data-target="#PANEL_PROSPECCIONES">` (cursor de mano por ser botón), título en
  `#PANEL_PROSPECCIONES-TITLE` y un ícono fijo `<i class="fas fa-caret-down">` a la derecha que no
  cambia con el estado; cuerpo `#PANEL_PROSPECCIONES` con `collapse show` (arranca desplegado), pero
  el botón trae `collapsed` y `aria-expanded="false"` (inconsistente). D7: se usa el ícono nativo
  (alternando `fa-caret-down`/`fa-caret-right`), se agrega el texto de ayuda y se corrige
  `collapsed`/`aria-expanded`. Los dos `width` inline de `form.html` son del `spinner` preexistente.
  La captura se hace una sola vez al final, con el JS cargado (tool costosa)._

## 5. JS del formulario

- [x] 5.1 En `eventos/111741610-FORM_SCRIPTS.js` (escritura completa del archivo y relectura en frío
  contra el respaldo de 1.2), agregar:
  - `prepararPanelProspecciones()`: según lo anotado en 4.4, flecha y texto de ayuda
    "clic para ocultar"/"clic para mostrar" (texto con `d-none d-md-inline`), actualizados con
    `shown.bs.collapse`/`hidden.bs.collapse`; `role="button"` si falta el cursor de mano; deja el
    panel desplegado (D7).
  - `inicializarFechasProspecciones()`: desde = hoy menos 1 mes, hasta = hoy (en `YYYY-MM-DD`, por
    ser INPUT DATE nativo).
  - `descargarProspecciones()`: valida `_usuario.COD_VENDEDOR_POR_DEFECTO` ("El usuario no tiene
    vendedor asignado"), fechas vacías y desde > hasta con `BSAlert`; `#spinner`; llama
    `WebserviceJKMT.Ejecutar("PROC_LIST_PROSPECCIONES_VEND", {...}, ..., true)` con un objeto de
    parámetros propio (EVT-02) y fechas `YYYY-MM-DD` (EVT-03); con 0 filas, "No hay prospecciones en
    el período".
  - `armarCsvProspecciones(filas)` y la descarga `Prospecciones_AAAAMMDD-AAAAMMDD.csv` (D8): `;`,
    comillas duplicadas, BOM UTF-8, fechas `DD/MM/YYYY` (con `HH:mm` en `FECHA_HORA` y
    `FECHA_HORA_AGENDA`), nulos vacíos, sin mutar `filas`; `<a download>` creado con jQuery.
  Sin `alert`, sin `document.*`, variables con `let`. Verificación: no quedan `alert(`,
  `document.getElementById`/`querySelector` en las funciones nuevas, y el resto del archivo es
  idéntico al respaldo (diff solo agrega).
  _Hecho: el respaldo es prefijo exacto del archivo nuevo. Ojo: la primera escritura convirtió el
  escape `\uFEFF` en el carácter real y, como el evento se guarda en ISO-8859-1, quedó `"?"`. Se
  reemplazó por `String.fromCharCode(0xFEFF)` (versión 366 del evento 1030, sin `"?"`). La flecha
  usa el ícono nativo del encabezado (a la derecha del título), alternando `fa-caret-down` /
  `fa-caret-right`. 2026-11-25: a pedido del desarrollador se quitó el texto de ayuda "clic para
  ocultar/mostrar" (no se veía bien); queda solo la flecha (versión 368 del evento 1030)._
- [x] 5.2 En `eventos/111741610-FORM_ONLOAD.js` (escritura completa y relectura en frío), agregar las
  llamadas a `prepararPanelProspecciones()` e `inicializarFechasProspecciones()` sin tocar las tres
  existentes. Verificación: diff solo agrega esas dos líneas.
- [x] 5.3 Confirmar en `skills/esquema-eventos.json` que el tipo de evento click (2) figura para
  BUTTON (25) y crear el evento de `BTN_DESCARGAR_PROSP` con `crear_evento_control`, con código
  `descargarProspecciones();`. Verificación: aparece `eventos/111741610-<controlId>-BTN_DESCARGAR_PROSP_CLICK.js`
  con esa línea.
- [x] 5.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y relectura en frío de `form.json` y de
  los `.js` de `eventos/` tocados. Verificación: compila y los tres eventos tienen el código completo.

## 6. Testing automatizado (Playwright)

- [x] 6.1 `crm_cotizaciones` (111741610) ya está en `playwright/formularios.json`: lo cubre el smoke
  genérico, sin spec nuevo. Correr `npm test -- -g "crm_cotizaciones"` según `playwright/README.md`
  (sin `npm install` dentro de `playwright/`). Verificación: verde (solo indica que el formulario abre
  y sus controles responden).
  _2026-11-25: `npm test -- -g "crm_cotizaciones" --project=DESARROLLO` -> 1 passed, exit 0._

## 7. Verificación manual (con confirmación del desarrollador, preferentemente con captura)

- [x] 7.1 Visual: el panel aparece arriba de las cotizaciones, desplegado, con las fechas por defecto;
  el clic en el encabezado lo pliega y despliega con la flecha correcta (sin texto de ayuda).
  Captura del panel abierto y cerrado.
  _2026-11-25: confirmado por el desarrollador._
- [x] 7.2 Datos (usuario con vendedor por defecto en DESARROLLO): descargar y abrir el CSV en Excel
  con configuración regional en español; columnas bien separadas, tildes/ñ correctas, fechas
  `DD/MM/YYYY`, una prospección del día "hasta" incluida, dos descargas seguidas iguales.
  _2026-11-25: confirmado por el desarrollador._
- [x] 7.3 Regla del jefe: con un vendedor jefe de equipo y con uno que no lo es, comparar las filas del
  CSV contra `SELECT COUNT(*) FROM PROC_LIST_PROSPECCIONES_VEND(...)` y contra
  `PROSPECTACION_MOVIL` filtrada por vendedor/equipo.
  _2026-11-26: confirmado por el desarrollador._
- [x] 7.4 Validaciones: usuario sin vendedor por defecto, desde > hasta, y rango sin prospecciones
  muestran su aviso y no descargan.
  _2026-11-26: confirmado por el desarrollador._
- [x] 7.5 Listado de cotizaciones sin cambios: buscar, filtrar y "Cerrar venta" se comportan igual
  que antes.
  _2026-11-26: confirmado por el desarrollador._
