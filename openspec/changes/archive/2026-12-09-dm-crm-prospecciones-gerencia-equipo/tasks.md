## 1. Preparación

- [x] 1.1 Respaldar el estado vigente en DESARROLLO antes de los scripts destructivos:
  - `extract_ddl` (`jk3-DESARROLLO`) de `V_PROSPECTACION_MOVIL` ->
    `db-scripts/crm_cotizaciones/rollback/V_PROSPECTACION_MOVIL-rollback.sql`;
  - `extract_ddl` de `PROC_LIST_PROSPECCIONES_VEND`, envuelto en `SET TERM` ->
    `db-scripts/crm_cotizaciones/rollback/PROC_LIST_PROSPECCIONES_VEND-rollback.sql`.

  Cada encabezado indica el script que respalda. Verificación: la vista tiene 24 columnas
  (`COD_CLIENTE` al final, sin `COD_GERENCIA_VENTA`) y el SP tiene 3 parámetros.
- [x] 1.2 Tomar `abm/crm_cotizaciones` (111741610) con `jkmate-form-checkout` (hoy no está montado) y
  leer su `AGENTS.md`. Copiar `eventos/111741610-FORM_SCRIPTS.js` y `eventos/111741610-FORM_ONLOAD.js`
  a `openspec/changes/dm-crm-prospecciones-gerencia-equipo/respaldo/`, confirmando que son la versión
  vigente de los eventos 1030 y 1000 en BD (mayor ID). Verificación: la carpeta del formulario existe,
  los respaldos tienen el mismo hash que los originales, y `FORM_SCRIPTS` contiene
  `descargarProspecciones` y `armarCsvProspecciones`.
- [x] 1.3 Pedirle al desarrollador que tome en el IDE el webservice `PROC_LIST_PROSPECCIONES_VEND`
  (necesario para modificar parámetros y `SSQL`). Verificación: confirmación explícita del
  desarrollador.

## 2. Base de datos

Los cinco scripts se confirman juntos en `jkmate-apply` y se aplican en este orden.

- [x] 2.1 Aplicar `db-scripts/crm_cotizaciones/pendientes/01_V_PROSPECTACION_MOVIL.sql` (design.md D1).
  Si el motor rechaza el `ALTER` por la dependencia con `PROC_LIST_PROSPECCIONES_VEND`, parar y seguir
  la mitigación de design.md (Risks). Verificación: `RDB$RELATION_FIELDS` lista 27 columnas, la
  última es `COD_VENDEDOR_DIRECTOR`, y `SELECT COUNT(*) FROM V_PROSPECTACION_MOVIL` = `SELECT COUNT(*)
  FROM PROSPECTACION_MOVIL`.
- [x] 2.2 Aplicar `02_PRV_LIST_EQUIPOS_ALCANCE_VEND.sql`. Verificación: con un `COD_JEFE_EQUIPO` de
  DESARROLLO devuelve sus equipos; con un `COD_VENDEDOR_GERENTE` devuelve todos los equipos de su
  gerencia; con `NULL`, 0 filas.
- [x] 2.3 Aplicar `03_PROC_LIST_GERENCIAS_ALC_VEND.sql` y `04_PROC_LIST_EQUIPOS_ALC_VEND.sql` (D2, D4).
  Verificación, con un vendedor jefe de equipos con y sin gerencia:
  - las gerencias salen por descripción, con `0`/"Sin gerencia" al final;
  - los equipos con `P_COD_GERENCIA` -1 son todos los del privado;
  - con 0 salen solo los sin gerencia;
  - los dados de baja aparecen al final con " (baja)".
- [x] 2.4 Aplicar `05_PROC_LIST_PROSPECCIONES_VEND.sql` (D3). Verificación:
  - con `P_COD_GERENCIA` y `P_COD_EQUIPO` en `NULL`, el `COUNT(*)` de un vendedor jefe coincide con el
    de la versión anterior (mismo rango);
  - con un equipo ajeno devuelve 0;
  - con un gerente devuelve también las prospecciones de los equipos de su gerencia.

## 3. Webservices

- [x] 3.1 `crear_webservice_desde_procedure` para `PROC_LIST_GERENCIAS_ALC_VEND` y
  `PROC_LIST_EQUIPOS_ALC_VEND` (formulario 111741610). Verificación:
  - `consultar_parametros_webservice` muestra `P_COD_VENDEDOR` (y `P_COD_GERENCIA`) como `Integer`;
  - los dos aparecen en `listar_webservices_del_formulario` y en `dependencias/dependencias.json`.
- [x] 3.2 En el webservice `PROC_LIST_PROSPECCIONES_VEND` (tomado en 1.3): `agregar_parametro_webservice`
  `P_COD_GERENCIA` y `P_COD_EQUIPO` (`Integer`), y `modificar_webservice` con `SSQL` `SELECT * FROM
  PROC_LIST_PROSPECCIONES_VEND(@P_COD_VENDEDOR, @P_FECHA_DESDE, @P_FECHA_HASTA, @P_COD_GERENCIA,
  @P_COD_EQUIPO)`. Verificación: `consultar_parametros_webservice` lista los 5 parámetros con sus
  nombres reales (anotarlos para el JS), y `consultar_webservice_por_nombre` muestra el `SSQL` nuevo.

## 4. Controles

- [x] 4.1 `crear_control` dentro de `PANEL_PROSPECCIONES` (1117412561) de dos SELECT AJAX (17)
  (design.md D4):
  - `SEL_GERENCIA_PROSP` ("Gerencia", `col-md-2`): `DATASET` `SELECT -1 AS COD_GERENCIA_VENTA, 'Todas'
    AS DESCRIPCION FROM RDB$DATABASE UNION ALL SELECT * FROM PROC_LIST_GERENCIAS_ALC_VEND(@COD_VENDEDOR)`,
    `CAMPO_CLAVE_DATASET` `COD_GERENCIA_VENTA`, `CAMPO_DESC_DATASET` `DESCRIPCION`, `CAMPO_FILTRO`
    `COD_VENDEDOR`;
  - `SEL_EQUIPO_PROSP` ("Equipo", `col-md-2`): `DATASET` `SELECT -1 AS COD_EQUIPO, 'Todos' AS DESCRIPCION
    FROM RDB$DATABASE UNION ALL SELECT * FROM PROC_LIST_EQUIPOS_ALC_VEND(@COD_VENDEDOR, @COD_GERENCIA)`,
    `CAMPO_CLAVE_DATASET` `COD_EQUIPO`, `CAMPO_DESC_DATASET` `DESCRIPCION`, `CAMPO_FILTRO`
    `COD_VENDEDOR;COD_GERENCIA` (ajustado en 5.4).

  Los dos pasan a `col-md-3` en 4.5.

  Verificación: los dos devuelven `controlId` con el panel como padre.
- [x] 4.2 Ordenar con `mover_control` (siempre con `nuevoContenedorPadreId` = 1117412561; deja el
  control ANTES del indicado): `SEL_GERENCIA_PROSP` y `SEL_EQUIPO_PROSP` antes de `BTN_DESCARGAR_PROSP`
  (1117412564). Con `modificar_control`, `RESPONSIVE` `col-md-2` en `FECHA_DESDE_PROSP` (1117412562) y
  `FECHA_HASTA_PROSP` (1117412563). Verificación: tras compilar, el orden en `form.html` es Desde,
  Hasta, Gerencia, Equipo, Botón.
- [x] 4.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html`
  buscando `SEL_GERENCIA_PROSP` y `SEL_EQUIPO_PROSP`. Verificación:
  - `COD_TIPO_CONTROL` 17 y `DATASET` correcto (decodificar el base64);
  - anchos solo en `RESPONSIVE`;
  - anotar acá el selector del wrapper de cada control (para ocultarlo en 5.1).
- [x] 4.4 `crear_control` HTMLBOX (29) `HTML_ESTILOS_PROSP` dentro de `PANEL_PROSPECCIONES` (1117412561),
  `RESPONSIVE` `col-md-12 d-none`, `TEXTO` con el `<style>` de design.md D7, último en el panel (después
  de `BTN_DESCARGAR_PROSP`). Verificación: devuelve `controlId` con el panel como padre.
- [x] 4.5 `modificar_control` con **solo** `RESPONSIVE` `col-md-3` en `SEL_GERENCIA_PROSP` (1117412584) y
  `SEL_EQUIPO_PROSP` (1117412585), sin propiedades de dataset (si va alguna, `modificar_control` deja en
  NULL las otras). Verificación: la fila vigente de cada control en `PROCESOS_SISTEMAS_CONTROLES` conserva
  `DATASET`, `CAMPO_CLAVE_DATASET`, `CAMPO_DESC_DATASET` y `CAMPO_FILTRO`.
- [x] 4.6 `compilar_y_previsualizar` (esperar `exitoso: true`), relectura en frío de `form.json`/`form.html`
  y captura del panel con Playwright simulando el vendedor 418. Verificación:
  - la flecha y la cruz se ven en los dos filtros (`#SEL_GERENCIA_PROSP_JKBTNCARET span` computa
    `font-family` "Font Awesome 5 Free");
  - "Todas" y "Todos" se leen completos y la fila entra entera;
  - el smoke de 6.1 sigue verde.

## 5. JS del formulario

- [x] 5.1 En `eventos/111741610-FORM_SCRIPTS.js` (escritura completa y relectura en frío contra el
  respaldo de 1.2), agregar (design.md D5):
  - `inicializarFiltrosProspecciones()`: `filtros = { COD_VENDEDOR }` en los dos controles; llamada a
    `PROC_LIST_GERENCIAS_ALC_VEND` con un objeto de parámetros propio. Con 0 gerencias oculta los dos
    wrappers. Con 1 hace `selectItem` + `disabled`. Con más de 1 hace `selectItem(-1, "Todas")` +
    `enabled`. Después llama a `actualizarEquiposProspecciones(codGerencia)` y asigna `onSelectItem`
    de `SEL_GERENCIA_PROSP` a esa función.
  - `actualizarEquiposProspecciones(codGerencia)`: `clean()` de `SEL_EQUIPO_PROSP`,
    `filtros = { COD_VENDEDOR, COD_GERENCIA }`, llamada a `PROC_LIST_EQUIPOS_ALC_VEND`. Con 1 equipo,
    `selectItem` + `disabled`; con más de 1, `selectItem(-1, "Todos")` + `enabled`.
  - En `descargarProspecciones()`, sumar `P_COD_GERENCIA` y `P_COD_EQUIPO` (los nombres reales de
    3.2) con el valor seleccionado, o `-1` si el control está oculto o vacío. El resto de la función
    queda igual. Ajuste en 7.2: también `-1` si el filtro está fijo (una sola opción), con
    `filtrosProspeccionesFijos`; verificado con Playwright: BRODRIGUEZ 448, gerente 10 314 / 293 con
    el equipo 77, 418 con BROKER filtra solo por gerencia.

  Sin `alert`, sin `document.*`, variables con `let`, `#spinner` en las llamadas. Verificación:
  - el diff contra el respaldo solo agrega las dos funciones y las dos propiedades en
    `descargarProspecciones()`;
  - no hay `alert(` ni `document.getElementById`/`querySelector` en lo nuevo.
- [x] 5.2 En `eventos/111741610-FORM_ONLOAD.js` (escritura completa y relectura en frío), agregar
  `inicializarFiltrosProspecciones();` después de `inicializarFechasProspecciones();`. Verificación:
  el diff solo agrega esa línea.
- [x] 5.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y relectura en frío de `form.json` y de
  los dos `.js`. Verificación: compila y los dos eventos tienen el código completo.
- [x] 5.4 Probar en el navegador (DESARROLLO, usuario cuyo vendedor sea jefe de equipos de más de una
  gerencia) que la cascada funciona: al elegir una gerencia, `SEL_EQUIPO_PROSP` solo ofrece sus
  equipos, es decir que `@COD_GERENCIA` llega al `DATASET` vía `filtros`. Si no llega, parar y aplicar
  la mitigación de design.md (Risks) con el desarrollador. Verificación: confirmación del
  desarrollador o captura del desplegable filtrado.
  Hecho con Playwright (spec temporal, borrado): con `CAMPO_FILTRO` `COD_VENDEDOR` el desplegable de
  equipos venía vacío; con `COD_VENDEDOR;COD_GERENCIA`, el vendedor 418 da Todas=19 equipos,
  BROKER=1, COMERCIAL=17 y Sin gerencia=1 (igual que el SP). Además se corrigió el orden
  `enabled()` -> `selectItem` en el JS. Inicialización verificada con 418 (Todas/Todos), 1073742399
  (COMERCIAL fija, Todos) y 1073742382 (sin filtros). Webservice con el gerente 10: 314 / 314 /
  293 (equipo 77), igual que el SP.

## 6. Testing automatizado (Playwright)

- [x] 6.1 `crm_cotizaciones` (111741610) ya está en `playwright/formularios.json`: lo cubre el smoke
  genérico, sin spec nuevo. Correr `npm test -- -g "crm_cotizaciones"` según `playwright/README.md`
  (sin `npm install` dentro de `playwright/`). Verificación: verde. Solo indica que el formulario abre y
  sus controles responden.

## 7. Verificación manual (con confirmación del desarrollador, preferentemente con captura)

- [x] 7.1 Visual: el panel muestra en una fila Desde, Hasta, Gerencia, Equipo y el botón. Un usuario
  vendedor común no ve los filtros y su CSV es igual al de antes.
- [x] 7.2 Jefe de un solo equipo: los dos filtros aparecen fijos y deshabilitados, y el CSV trae lo
  propio y lo del equipo. Jefe de varios equipos: arranca en "Todas"/"Todos", los dados de baja dicen
  "(baja)", y elegir un equipo deja solo ese equipo en el CSV.
  Verificado 2026-12-03 con Playwright (descarga real, CSV parseado): BRODRIGUEZ (jefe de un equipo,
  filtros fijos) 448 = 293 de EJECUTIVO + 155 propias de SUPERVISOR CORPO 1; gerente 10 con Todos 314 y con
  el equipo 77 293, todas de EJECUTIVO; 1073742399 lista 6 equipos con "MAXIMILIANO CALELLO (baja)".
- [x] 7.3 Gerente que no es jefe y director (en DESARROLLO con datos armados en
  `db-scripts/crm_cotizaciones/datos-prueba/` si hace falta, o en jardines-paraguay-test con 4314 y
  2485 cuando tenga la vista nueva):
  - las listas coinciden con el alcance de la descarga, comparando
    `PRV_LIST_EQUIPOS_ALCANCE_VEND` contra los `COD_EQUIPO` distintos de `PROC_LIST_PROSPECCIONES_VEND`
    con "Todas"/"Todos" en un rango amplio;
  - "Sin gerencia" trae solo equipos sin gerencia.
  Verificado 2026-12-03 en DESARROLLO con 10 (gerente), 8 (director), 44 y 418: ningún equipo del CSV
  queda fuera de `PRV_LIST_EQUIPOS_ALCANCE_VEND` y "Sin gerencia" trae solo equipos sin gerencia.
- [x] 7.4 Seguridad: invocar el webservice `PROC_LIST_PROSPECCIONES_VEND` con el vendedor de un usuario
  común y un `P_COD_EQUIPO` ajeno devuelve 0 filas.
  Verificado 2026-12-03 por el webservice: vendedor común 1000000 con equipo 5 o gerencia 5 ajenos = 0,
  BRODRIGUEZ y gerente 10 con equipo 5 = 0 (lo propio del 1000000: 293).
- [x] 7.5 Sin regresiones: las validaciones de fechas y de vendedor, el formato del CSV y el listado de
  cotizaciones ("Cerrar venta" incluido) se comportan igual que antes.
  Verificado 2026-12-03 con Playwright (JAKEMATE): las validaciones dan sus 4 mensajes (desde > hasta,
  fecha vacía, sin resultados, sin vendedor); el CSV sale con BOM, `;`, 22 columnas, 293 filas y fechas
  DD/MM/YYYY; el listado llama a sus webservices sin errores. Pendiente: "Cerrar venta", porque en
  DESARROLLO no hay cotizaciones de los últimos 30 días (la última es del 07/10/2026) y el listado sale
  vacío. Su código (líneas 1-383 de FORM_SCRIPTS) es idéntico al respaldo.
  2026-12-09: el desarrollador la da por buena sin probar "Cerrar venta" de punta a punta (Playwright
  hizo clic en el botón, pero no registró el resultado; el código de `cerrarVenta` no cambió).
