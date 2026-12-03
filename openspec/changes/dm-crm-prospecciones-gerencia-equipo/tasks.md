## 1. Preparación

- [ ] 1.1 Respaldar el estado vigente en DESARROLLO antes de los scripts destructivos:
  - `extract_ddl` (`jk3-DESARROLLO`) de `V_PROSPECTACION_MOVIL` ->
    `db-scripts/crm_cotizaciones/rollback/V_PROSPECTACION_MOVIL-rollback.sql`;
  - `extract_ddl` de `PROC_LIST_PROSPECCIONES_VEND`, envuelto en `SET TERM` ->
    `db-scripts/crm_cotizaciones/rollback/PROC_LIST_PROSPECCIONES_VEND-rollback.sql`.

  Cada encabezado indica el script que respalda. Verificación: la vista tiene 24 columnas
  (`COD_CLIENTE` al final, sin `COD_GERENCIA_VENTA`) y el SP tiene 3 parámetros.
- [ ] 1.2 Tomar `abm/crm_cotizaciones` (111741610) con `jkmate-form-checkout` (hoy no está montado) y
  leer su `AGENTS.md`. Copiar `eventos/111741610-FORM_SCRIPTS.js` y `eventos/111741610-FORM_ONLOAD.js`
  a `openspec/changes/dm-crm-prospecciones-gerencia-equipo/respaldo/`, confirmando que son la versión
  vigente de los eventos 1030 y 1000 en BD (mayor ID). Verificación: la carpeta del formulario existe,
  los respaldos tienen el mismo hash que los originales, y `FORM_SCRIPTS` contiene
  `descargarProspecciones` y `armarCsvProspecciones`.
- [ ] 1.3 Pedirle al desarrollador que tome en el IDE el webservice `PROC_LIST_PROSPECCIONES_VEND`
  (necesario para modificar parámetros y `SSQL`). Verificación: confirmación explícita del
  desarrollador.

## 2. Base de datos

Los cinco scripts se confirman juntos en `jkmate-apply` y se aplican en este orden.

- [ ] 2.1 Aplicar `db-scripts/crm_cotizaciones/pendientes/01_V_PROSPECTACION_MOVIL.sql` (design.md D1).
  Si el motor rechaza el `ALTER` por la dependencia con `PROC_LIST_PROSPECCIONES_VEND`, parar y seguir
  la mitigación de design.md (Risks). Verificación: `RDB$RELATION_FIELDS` lista 27 columnas, la
  última es `COD_VENDEDOR_DIRECTOR`, y `SELECT COUNT(*) FROM V_PROSPECTACION_MOVIL` = `SELECT COUNT(*)
  FROM PROSPECTACION_MOVIL`.
- [ ] 2.2 Aplicar `02_PRV_LIST_EQUIPOS_ALCANCE_VEND.sql`. Verificación: con un `COD_JEFE_EQUIPO` de
  DESARROLLO devuelve sus equipos; con un `COD_VENDEDOR_GERENTE` devuelve todos los equipos de su
  gerencia; con `NULL`, 0 filas.
- [ ] 2.3 Aplicar `03_PROC_LIST_GERENCIAS_ALC_VEND.sql` y `04_PROC_LIST_EQUIPOS_ALC_VEND.sql` (D2, D4).
  Verificación, con un vendedor jefe de equipos con y sin gerencia:
  - las gerencias salen por descripción, con `0`/"Sin gerencia" al final;
  - los equipos con `P_COD_GERENCIA` -1 son todos los del privado;
  - con 0 salen solo los sin gerencia;
  - los dados de baja aparecen al final con " (baja)".
- [ ] 2.4 Aplicar `05_PROC_LIST_PROSPECCIONES_VEND.sql` (D3). Verificación:
  - con `P_COD_GERENCIA` y `P_COD_EQUIPO` en `NULL`, el `COUNT(*)` de un vendedor jefe coincide con el
    de la versión anterior (mismo rango);
  - con un equipo ajeno devuelve 0;
  - con un gerente devuelve también las prospecciones de los equipos de su gerencia.

## 3. Webservices

- [ ] 3.1 `crear_webservice_desde_procedure` para `PROC_LIST_GERENCIAS_ALC_VEND` y
  `PROC_LIST_EQUIPOS_ALC_VEND` (formulario 111741610). Verificación:
  - `consultar_parametros_webservice` muestra `P_COD_VENDEDOR` (y `P_COD_GERENCIA`) como `Integer`;
  - los dos aparecen en `listar_webservices_del_formulario` y en `dependencias/dependencias.json`.
- [ ] 3.2 En el webservice `PROC_LIST_PROSPECCIONES_VEND` (tomado en 1.3): `agregar_parametro_webservice`
  `P_COD_GERENCIA` y `P_COD_EQUIPO` (`Integer`), y `modificar_webservice` con `SSQL` `SELECT * FROM
  PROC_LIST_PROSPECCIONES_VEND(@P_COD_VENDEDOR, @P_FECHA_DESDE, @P_FECHA_HASTA, @P_COD_GERENCIA,
  @P_COD_EQUIPO)`. Verificación: `consultar_parametros_webservice` lista los 5 parámetros con sus
  nombres reales (anotarlos para el JS), y `consultar_webservice_por_nombre` muestra el `SSQL` nuevo.

## 4. Controles

- [ ] 4.1 `crear_control` dentro de `PANEL_PROSPECCIONES` (1117412561) de dos SELECT AJAX (17)
  (design.md D4):
  - `SEL_GERENCIA_PROSP` ("Gerencia", `col-md-2`): `DATASET` `SELECT -1 AS COD_GERENCIA_VENTA, 'Todas'
    AS DESCRIPCION FROM RDB$DATABASE UNION ALL SELECT * FROM PROC_LIST_GERENCIAS_ALC_VEND(@COD_VENDEDOR)`,
    `CAMPO_CLAVE_DATASET` `COD_GERENCIA_VENTA`, `CAMPO_DESC_DATASET` `DESCRIPCION`, `CAMPO_FILTRO`
    `COD_VENDEDOR`;
  - `SEL_EQUIPO_PROSP` ("Equipo", `col-md-2`): `DATASET` `SELECT -1 AS COD_EQUIPO, 'Todos' AS DESCRIPCION
    FROM RDB$DATABASE UNION ALL SELECT * FROM PROC_LIST_EQUIPOS_ALC_VEND(@COD_VENDEDOR, @COD_GERENCIA)`,
    `CAMPO_CLAVE_DATASET` `COD_EQUIPO`, `CAMPO_DESC_DATASET` `DESCRIPCION`, `CAMPO_FILTRO` `COD_VENDEDOR`.

  Verificación: los dos devuelven `controlId` con el panel como padre.
- [ ] 4.2 Ordenar con `mover_control` (siempre con `nuevoContenedorPadreId` = 1117412561; deja el
  control ANTES del indicado): `SEL_GERENCIA_PROSP` y `SEL_EQUIPO_PROSP` antes de `BTN_DESCARGAR_PROSP`
  (1117412564). Con `modificar_control`, `RESPONSIVE` `col-md-2` en `FECHA_DESDE_PROSP` (1117412562) y
  `FECHA_HASTA_PROSP` (1117412563). Verificación: tras compilar, el orden en `form.html` es Desde,
  Hasta, Gerencia, Equipo, Botón.
- [ ] 4.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html`
  buscando `SEL_GERENCIA_PROSP` y `SEL_EQUIPO_PROSP`. Verificación:
  - `COD_TIPO_CONTROL` 17 y `DATASET` correcto (decodificar el base64);
  - anchos solo en `RESPONSIVE`;
  - anotar acá el selector del wrapper de cada control (para ocultarlo en 5.1).

## 5. JS del formulario

- [ ] 5.1 En `eventos/111741610-FORM_SCRIPTS.js` (escritura completa y relectura en frío contra el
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
    queda igual.

  Sin `alert`, sin `document.*`, variables con `let`, `#spinner` en las llamadas. Verificación:
  - el diff contra el respaldo solo agrega las dos funciones y las dos propiedades en
    `descargarProspecciones()`;
  - no hay `alert(` ni `document.getElementById`/`querySelector` en lo nuevo.
- [ ] 5.2 En `eventos/111741610-FORM_ONLOAD.js` (escritura completa y relectura en frío), agregar
  `inicializarFiltrosProspecciones();` después de `inicializarFechasProspecciones();`. Verificación:
  el diff solo agrega esa línea.
- [ ] 5.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y relectura en frío de `form.json` y de
  los dos `.js`. Verificación: compila y los dos eventos tienen el código completo.
- [ ] 5.4 Probar en el navegador (DESARROLLO, usuario cuyo vendedor sea jefe de equipos de más de una
  gerencia) que la cascada funciona: al elegir una gerencia, `SEL_EQUIPO_PROSP` solo ofrece sus
  equipos, es decir que `@COD_GERENCIA` llega al `DATASET` vía `filtros`. Si no llega, parar y aplicar
  la mitigación de design.md (Risks) con el desarrollador. Verificación: confirmación del
  desarrollador o captura del desplegable filtrado.

## 6. Testing automatizado (Playwright)

- [ ] 6.1 `crm_cotizaciones` (111741610) ya está en `playwright/formularios.json`: lo cubre el smoke
  genérico, sin spec nuevo. Correr `npm test -- -g "crm_cotizaciones"` según `playwright/README.md`
  (sin `npm install` dentro de `playwright/`). Verificación: verde. Solo indica que el formulario abre y
  sus controles responden.

## 7. Verificación manual (con confirmación del desarrollador, preferentemente con captura)

- [ ] 7.1 Visual: el panel muestra en una fila Desde, Hasta, Gerencia, Equipo y el botón. Un usuario
  vendedor común no ve los filtros y su CSV es igual al de antes.
- [ ] 7.2 Jefe de un solo equipo: los dos filtros aparecen fijos y deshabilitados, y el CSV trae lo
  propio y lo del equipo. Jefe de varios equipos: arranca en "Todas"/"Todos", los dados de baja dicen
  "(baja)", y elegir un equipo deja solo ese equipo en el CSV.
- [ ] 7.3 Gerente que no es jefe y director (en DESARROLLO con datos armados en
  `db-scripts/crm_cotizaciones/datos-prueba/` si hace falta, o en jardines-paraguay-test con 4314 y
  2485 cuando tenga la vista nueva):
  - las listas coinciden con el alcance de la descarga, comparando
    `PRV_LIST_EQUIPOS_ALCANCE_VEND` contra los `COD_EQUIPO` distintos de `PROC_LIST_PROSPECCIONES_VEND`
    con "Todas"/"Todos" en un rango amplio;
  - "Sin gerencia" trae solo equipos sin gerencia.
- [ ] 7.4 Seguridad: invocar el webservice `PROC_LIST_PROSPECCIONES_VEND` con el vendedor de un usuario
  común y un `P_COD_EQUIPO` ajeno devuelve 0 filas.
- [ ] 7.5 Sin regresiones: las validaciones de fechas y de vendedor, el formato del CSV y el listado de
  cotizaciones ("Cerrar venta" incluido) se comportan igual que antes.
