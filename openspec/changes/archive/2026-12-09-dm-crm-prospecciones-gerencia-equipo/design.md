## Context

- El change `dm-crm-cotizaciones-prospecciones-csv` (archivado el 2026-11-26) dejó en
  `abm/crm_cotizaciones` (111741610):
  - el panel `PANEL_PROSPECCIONES` (1117412561) con `FECHA_DESDE_PROSP` (1117412562),
    `FECHA_HASTA_PROSP` (1117412563) y `BTN_DESCARGAR_PROSP` (1117412564);
  - la lógica en `FORM_SCRIPTS`: `prepararPanelProspecciones()`, `inicializarFechasProspecciones()`,
    `descargarProspecciones()` y `armarCsvProspecciones()`;
  - `V_PROSPECTACION_MOVIL` con 24 columnas;
  - `PROC_LIST_PROSPECCIONES_VEND(P_COD_VENDEDOR, P_FECHA_DESDE, P_FECHA_HASTA)`, que lee solo de la
    vista y filtra `COD_VENDEDOR = P OR COD_JEFE_EQUIPO = P`.
- Jerarquía en la base: `VENDEDOR.COD_EQUIPO` -> `EQUIPO_VENDEDORES` (`COD_JEFE_EQUIPO`,
  `COD_GERENCIA_VENTA`, `FECHA_BAJA`) -> `GERENCIAS_VENTAS` (`COD_VENDEDOR_GERENTE`,
  `COD_VENDEDOR_DIRECTOR`, `DESCRIPCION`).
  - DESARROLLO: 4 gerencias, 62 equipos (7 sin gerencia).
  - jardines-paraguay-test: 11 gerencias, 15 equipos sin gerencia.
  - En ninguna de las dos bases hay `COD_GERENCIA_VENTA` ni `COD_EQUIPO` menores o iguales a 0.
- El mismo formulario ya tiene un SELECT AJAX en cascada, `selVendedores` (17):
  - `DATASET`: `SELECT coalesce(@COD_JEFE_EQUIPO,-1) AS COD_VENDEDOR, 'Todos' AS NOMBRE FROM
    RDB$DATABASE UNION ALL SELECT * FROM PROC_GET_VENDEDORES_X_JEFE(@COD_JEFE_EQUIPO)`;
  - `CAMPO_FILTRO`: `COD_JEFE_EQUIPO`.

  En `crm_paso3`, localidad y barrio siguen el mismo patrón (`@COD_PROVINCIA_ENTRA`). La API cliente
  (`SelectJKMT()`) expone `filtros`, `selectItem`, `clean`, `disabled`/`enabled` y `onSelectItem`.
- Convenciones que condicionan:
  - desplegables con datos de la BD como SELECT AJAX con `DATASET` a un SP (CTRL-01);
  - lógica en la base (BD-01);
  - un objeto de parámetros por llamada (EVT-02);
  - fechas `YYYY-MM-DD` hacia los SPs (EVT-03);
  - webservices con el mismo nombre que el SP y sin SQL directo;
  - nombres de hasta 31 caracteres.

## Goals / Non-Goals

**Goals:**
- Una sola regla de alcance (jefe, gerente o director) aplicada igual en las listas y en la descarga.
- La descarga sigue siendo la fuente de seguridad: ningún filtro amplía lo que el vendedor puede ver.
- El CSV conserva columnas y formato (mismas columnas de salida de `PROC_LIST_PROSPECCIONES_VEND`).

**Non-Goals:**
- Resolver el vendedor del lado del servidor: se sigue usando el `P_COD_VENDEDOR` que manda el JS
  (`_usuario.COD_VENDEDOR_POR_DEFECTO`), como hoy.
- Alcance histórico: el equipo de una prospección es el equipo **actual** del vendedor
  (`VENDEDOR.COD_EQUIPO`), igual que en el change anterior.
- Tocar `selVendedores`, `PROC_GET_EQUIPOS_VEND_X_JEFE` o el listado de cotizaciones.

## Decisions

### D1. Alcance en la vista para la descarga, en un privado para las listas
- `V_PROSPECTACION_MOVIL` agrega `EQ.COD_GERENCIA_VENTA`, `GR.COD_VENDEDOR_GERENTE` y
  `GR.COD_VENDEDOR_DIRECTOR` (el `JOIN` a `GERENCIAS_VENTAS` ya existe).
- `PROC_LIST_PROSPECCIONES_VEND` sigue leyendo solo de la vista, set-based, con
  `COD_VENDEDOR = P OR COD_JEFE_EQUIPO = P OR COD_VENDEDOR_GERENTE = P OR COD_VENDEDOR_DIRECTOR = P`.
- Las listas salen de `PRV_LIST_EQUIPOS_ALCANCE_VEND(P_COD_VENDEDOR)`. Devuelve `COD_EQUIPO`,
  `DESCRIPCION_EQUIPO`, `FECHA_BAJA`, `COD_GERENCIA_VENTA` y `DESCRIPCION_GERENCIA` de los equipos con
  `E.COD_JEFE_EQUIPO = P OR G.COD_VENDEDOR_GERENTE = P OR G.COD_VENDEDOR_DIRECTOR = P` (`EQUIPO_VENDEDORES
  E LEFT JOIN GERENCIAS_VENTAS G`). Los dos SPs de lista lo usan.
- La regla queda escrita dos veces (vista+SP y privado), con las mismas tres columnas. Un escenario de
  verificación (tarea 7.3) compara las dos.
- Alternativa descartada: la descarga con `COD_EQUIPO IN (SELECT ... FROM PRV_...)`, con el privado
  como única fuente. Evaluar un SP seleccionable por cada fila de la vista (26.670 en Paraguay) es caro,
  y rompe la decisión anterior de leer solo de la vista.

### D2. Valores especiales de los filtros
- Gerencia: `-1` = "Todas", `0` = "Sin gerencia", `> 0` = `COD_GERENCIA_VENTA`.
- Equipo: `-1` = "Todos", `> 0` = `COD_EQUIPO`.
- En los SPs, `NULL` y `-1` significan "todos" (`COALESCE(:P, -1) = -1`), así el JS puede omitir el
  parámetro (convención: nulos omitidos).
- Los dos códigos especiales no chocan con datos reales (no hay códigos <= 0 en DESARROLLO ni en
  Paraguay).

### D3. Firma de `PROC_LIST_PROSPECCIONES_VEND`
- Agrega `P_COD_GERENCIA INTEGER` y `P_COD_EQUIPO INTEGER` **al final**. Las columnas de salida no
  cambian.
- Filtro:
  - `(COALESCE(:P_COD_GERENCIA,-1) = -1 OR (:P_COD_GERENCIA = 0 AND V.COD_GERENCIA_VENTA IS NULL) OR
    V.COD_GERENCIA_VENTA = :P_COD_GERENCIA)`;
  - `(COALESCE(:P_COD_EQUIPO,-1) = -1 OR V.COD_EQUIPO = :P_COD_EQUIPO)`;
  - todo en `AND` con el alcance, así un filtro ajeno da cero filas.
- Webservice: `agregar_parametro_webservice` x2 (`Integer`) y `SSQL` `SELECT * FROM
  PROC_LIST_PROSPECCIONES_VEND(@P_COD_VENDEDOR, @P_FECHA_DESDE, @P_FECHA_HASTA, @P_COD_GERENCIA,
  @P_COD_EQUIPO)`. El desarrollador tiene que tenerlo tomado en el IDE. Los nombres reales de los
  parámetros se verifican con `consultar_parametros_webservice` antes de escribir el JS.
- Alternativa descartada: SP nuevo con otro nombre. Dejaría un objeto huérfano, y el único consumidor
  es este formulario.

### D4. SPs de lista y controles (SELECT AJAX, patrón `selVendedores`)
- `PROC_LIST_GERENCIAS_ALC_VEND(P_COD_VENDEDOR)` -> `COD_GERENCIA_VENTA`, `DESCRIPCION`:
  - gerencias distintas del privado, ordenadas por descripción;
  - `0`/"Sin gerencia" al final si algún equipo del alcance no tiene gerencia.
- `PROC_LIST_EQUIPOS_ALC_VEND(P_COD_VENDEDOR, P_COD_GERENCIA)` -> `COD_EQUIPO`, `DESCRIPCION`:
  - equipos del privado filtrados por gerencia con la misma regla de D2;
  - descripción `TRIM(DESCRIPCION) || ' (baja)'` si tiene `FECHA_BAJA`;
  - activos primero y después las bajas, por descripción.
- Los dos son de solo lectura, sin `RESULTADO`/`MENSAJE_ERROR` (igual que
  `PROC_LIST_PROSPECCIONES_VEND`) y sin `WHEN ANY`.
- `SEL_GERENCIA_PROSP` (17, "Gerencia", `col-md-3`):
  - `DATASET` `SELECT -1 AS COD_GERENCIA_VENTA, 'Todas' AS DESCRIPCION FROM RDB$DATABASE UNION ALL
    SELECT * FROM PROC_LIST_GERENCIAS_ALC_VEND(@COD_VENDEDOR)`;
  - clave `COD_GERENCIA_VENTA`, descripción `DESCRIPCION`, `CAMPO_FILTRO` `COD_VENDEDOR`.
- `SEL_EQUIPO_PROSP` (17, "Equipo", `col-md-3`):
  - `DATASET` `SELECT -1 AS COD_EQUIPO, 'Todos' AS DESCRIPCION FROM RDB$DATABASE UNION ALL SELECT *
    FROM PROC_LIST_EQUIPOS_ALC_VEND(@COD_VENDEDOR, @COD_GERENCIA)`;
  - `CAMPO_FILTRO` `COD_VENDEDOR;COD_GERENCIA` (varias claves separadas por `;`, como `selPlan` de
    `crm_paso2`): los dos valores viajan en `filtros`. Con un solo `CAMPO_FILTRO` el `@COD_GERENCIA`
    no se resolvia y el desplegable quedaba vacio (visto en la tarea 5.4).
- Anchos: las fechas pasan de `col-md-3` a `col-md-2` y los filtros van en `col-md-3`, para que todo
  entre en una fila (2+2+3+3+2 = 12). Solo por `RESPONSIVE`. Con `col-md-2` el texto de los filtros se
  cortaba ("Toda").
- Alternativa descartada: SELECT (15) llenado por JS con un solo webservice. Es más simple para contar
  opciones, pero CTRL-01 reserva el 15 para listas fijas.

### D5. Cantidad de opciones: webservices desde el JS
- El `DATASET` alimenta el desplegable, pero no dice cuántas opciones hay. Para ocultar, fijar o dejar
  en "Todas", `FORM_SCRIPTS` llama a los webservices `PROC_LIST_GERENCIAS_ALC_VEND` y
  `PROC_LIST_EQUIPOS_ALC_VEND` (asincrónicos, un objeto de parámetros por llamada).
- `inicializarFiltrosProspecciones()` (desde `FORM_ONLOAD`):
  - setea `filtros = { COD_VENDEDOR }` en los dos controles;
  - pide las gerencias. Con 0 oculta los dos controles (`.parent()` del wrapper). Con 1 hace
    `selectItem` + `disabled`. Con más de 1 hace `selectItem(-1, "Todas")`;
  - después llama a `actualizarEquiposProspecciones(codGerencia)`.
- `actualizarEquiposProspecciones(codGerencia)`:
  - limpia `SEL_EQUIPO_PROSP`, setea `filtros = { COD_VENDEDOR, COD_GERENCIA }` y pide los equipos;
  - con 1 hace `selectItem` + `disabled`; con más de 1, `selectItem(-1, "Todos")` + `enabled`.
- El `onSelectItem` de `SEL_GERENCIA_PROSP` llama a `actualizarEquiposProspecciones(value)`.
- `descargarProspecciones()` agrega al objeto de parámetros `P_COD_GERENCIA` y `P_COD_EQUIPO` desde
  los valores seleccionados (`-1` si el control está oculto o vacío, o si está fijo por tener una
  sola opción). Un filtro fijo no achica el alcance y, con el valor, dejaba afuera las prospecciones
  propias del vendedor cuando pertenece a otro equipo que el que encabeza (BRODRIGUEZ en DESARROLLO:
  293 en vez de 448). Elegir a mano un equipo sí filtra, y ahí las propias de otro equipo no salen.

### D6. Orden del CSV
Sin cambios: `ORDER BY V.EQUIPO_VENDEDOR, V.NOMBRE_VENDEDOR, V.FECHA_HORA`. La columna
`GERENCIA_VENTA` ya sale en el CSV.

### D7. Íconos de los SELECT AJAX dentro del panel plegable
- El tema trae `.accordion .card span { font-family: "Edu Diatype"; font-size: 24px; font-weight: 300 }`,
  que dentro de un PANEL COLLAPSE le gana a `.fas` (Font Awesome): la flecha y la cruz de los SELECT
  AJAX salen como cuadraditos. Fuera del panel (`selVendedores`, `selGenero` de `crm_carga_titular`) se
  ven bien: es el mismo control (17), no un tipo distinto.
- Un HTMLBOX (29) `HTML_ESTILOS_PROSP`, último dentro de `PANEL_PROSPECCIONES`, con `RESPONSIVE`
  `col-md-12 d-none` (no ocupa lugar; el `<style>` aplica igual) y `TEXTO`:
  `<style>#PANEL_PROSPECCIONES .selectdataset .input-group-append span.fas { font-family: "Font Awesome 5
  Free"; font-weight: 900; font-size: inherit; line-height: inherit; }</style>` (en una sola línea).
  El selector (un ID y dos clases) le gana a la regla del tema y solo alcanza a los botones de los
  selects del panel.
- Elegido por el desarrollador en lugar de un CSSBOX (31). Descartado: sacar los filtros del panel
  (cambia la sección plegable del spec).

## Risks / Trade-offs

- **[`CREATE OR ALTER VIEW` con un SP dependiente que usa `TYPE OF COLUMN` de la vista]**: Firebird
  puede rechazar alterar la vista. Mitigación: las columnas existentes no cambian. Si el motor la
  rechaza, se reordena el grupo: primero `PROC_LIST_PROSPECCIONES_VEND` con un cuerpo provisorio sin
  dependencia, después la vista y después el SP definitivo. El grupo nuevo se vuelve a confirmar antes
  de reintentar.
- **[`filtros` con dos claves en un SELECT AJAX]** (resuelto en 5.4): con `CAMPO_FILTRO` `COD_VENDEDOR`
  el `@COD_GERENCIA` no se resolvía y el control devolvía `[]`. Se resolvió con `CAMPO_FILTRO`
  `COD_VENDEDOR;COD_GERENCIA`, patrón ya usado en otros formularios, sin tocar SPs.
- **[API de `JKSelect`]** (visto en 5.4): `enabled()` vacía valor y texto, por eso se llama antes de
  `selectItem`. `modificar_control` con alguna propiedad de dataset deja en NULL las otras: hay que
  mandar juntas `DATASET`, `CAMPO_CLAVE_DATASET`, `CAMPO_DESC_DATASET` y `CAMPO_FILTRO`.
- **[Regla de alcance duplicada (D1)]**: si alguien cambia una de las dos copias, las listas y la
  descarga dejan de coincidir. Mitigación: comentario cruzado en los encabezados de
  `PRV_LIST_EQUIPOS_ALCANCE_VEND` y `PROC_LIST_PROSPECCIONES_VEND`, y la verificación 7.3.
- **[Director con alcance casi total]**: en Paraguay el 2485 ve casi toda la empresa. Lo confirmó el
  desarrollador. El volumen está acotado por el rango de fechas, como hoy.
- **[Confianza en `P_COD_VENDEDOR` del cliente]**: preexistente, ver Non-Goals.
- **[Copia de Paraguay desactualizada]**: tiene la vista vieja y datos hasta el 22/10. Las pruebas con
  vendedores reales (1592, 4314, 2485) requieren llevarle antes los dos changes.

## Migration Plan

1. Respaldo de la vista y de `PROC_LIST_PROSPECCIONES_VEND` vigentes en DESARROLLO (`rollback/`).
2. Scripts en orden: vista -> privado -> SPs de lista -> `PROC_LIST_PROSPECCIONES_VEND`.
3. Webservices nuevos y parámetros del existente; después controles y JS.
4. Al archivar, la migración lleva vista y SPs a los clientes (`jkmate-archive`).

Rollback: restaurar la vista y el SP desde `rollback/`, `DROP` de los tres SPs nuevos (primero los de
lista, después el privado) y volver los eventos al respaldo de la tarea 1.2.
