## 1. Base de datos

- [x] 1.1 Escribir el SQL del nuevo stored procedure `PROC_GET_TIPOS_TAREA_DASH_X_DES`
  (`P_COD_USUARIO` INTEGER; LEFT JOIN desde `TIPO_ASIGNACION_JK3` hacia la suma de horas de
  `HORARIOS_DESARROLLADORES`/`ASIGNACION_JK3` de los últimos 30 días; contrato
  `RESULTADO`/`MENSAJE_ERROR` igual a `PROC_GET_RESUMEN_DASH_X_DES`) como archivo en
  `db-scripts/dashboardDetallexDesarrollador/pendientes/01-proc_get_tipos_tarea_dash_x_des.sql` y
  verificar que el archivo existe con el SQL completo.
- [x] 1.2 Esperar confirmación explícita del desarrollador y, recién entonces, ejecutar el script
  (vía `query_database` si el agente puede, o pedirle al desarrollador que lo corra) y mover el
  archivo a `db-scripts/dashboardDetallexDesarrollador/aplicados/` con prefijo de fecha
  (`AAAAMMDD-proc_get_tipos_tarea_dash_x_des.sql`); verificar con `extract_ddl` que el procedure
  existe en la base con la firma esperada.

## 2. Webservice y dependencias

- [x] 2.1 Crear el webservice autogenerado desde el procedure con
  `crear_webservice_desde_procedure` (nombre terminado en `_DASH_X_DES`) y verificar con
  `consultar_webservice_por_nombre` que quedó creado con el parámetro `P_COD_USUARIO`.
- [x] 2.2 Mostrar al desarrollador una tabla con el webservice nuevo a linkear al formulario
  `abm/dashboardDetallexDesarrollador`, pedir confirmación explícita, y recién entonces linkearlo
  con `linkear_webservice_formulario`; verificar con `listar_webservices_del_formulario` que
  aparece linkeado.
  (`crear_webservice_desde_procedure` linkea el webservice al formulario en la misma llamada —
  no existe paso separado; se verificó con `listar_webservices_del_formulario` que quedó
  linkeado: COD_METODO_WEBSERVICE 17077107.)

## 3. Estructura del formulario

- [x] 3.1 Agregar la clase Bootstrap `pt-2` al control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`
  (COD_PROCESO_SISTEMA_CONTROL 170772701) con `modificar_control`.
- [x] 3.2 Correr `compilar_y_previsualizar` y verificar con una lectura fresca de `form.json`
  buscando el ID 170772701 que la clase `pt-2` quedó aplicada.
  (`form.json` montado quedó stale tras compilar; se verificó con `obtener_estado_formulario`
  que RESPONSIVE quedó en "col-md-12 pt-2".)

## 4. Eventos JS

- [x] 4.1 Agregar en `eventos/170771187-FORM_SCRIPTS.js` una función propia (ej.
  `cargarPanelEnQueSeFueElTiempo(cod_usuario)`, separada, sin inlinear en
  `cargarStatCardsResumen` ni en `iniciarGraficoHorasPorSemana`) que invoque
  `WebserviceJKMT.Ejecutar()` sobre el nuevo webservice, calcule el % de cada tipo de tarea en el
  cliente a partir de las horas devueltas (0% si el total es 0), y repinte la barra segmentada y la
  lista de detalle de `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO`, incluyendo un color de fallback para
  cualquier tipo de tarea sin color explícito en el mapa.
- [x] 4.2 Editar `eventos/170771187-FORM_onLoad.js` (evento ya existente) para llamar a
  `cargarPanelEnQueSeFueElTiempo(_usuario.COD_USUARIO)` junto a las llamadas existentes de
  `cargarStatCardsResumen`/`iniciarGraficoHorasPorSemana`.
- [x] 4.3 Editar `eventos/170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js` (evento ya
  existente) para llamar a `cargarPanelEnQueSeFueElTiempo(value)` junto a las llamadas existentes.
- [x] 4.4 Correr `compilar_y_previsualizar` tras estos cambios de eventos (protocolo obligatorio
  del repo, aunque sean ediciones de eventos ya existentes) y verificar con una lectura fresca de
  `form.html`/los `.js` que el código quedó persistido.
  (`form.html` no embebe el texto de los eventos -- se sirven aparte en runtime -- así que la
  verificación válida fue releer en frío los 3 archivos `.js` editados, confirmando el código
  persistido.)

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar o crear
  `playwright/specs/dashboardDetallexDesarrollador.spec.js` con un caso que verifique que el panel
  "En que se fue el tiempo" muestra horas/porcentajes distintos de los valores de ejemplo
  hardcodeados originales (26h/17%, 72h/46%, 29h/18%, 22h/14%, 8h/5%) tras cargar el formulario, y
  correr la suite confirmando que pasa.
  (Por pedido explícito del desarrollador, no se corrió la suite completa -- solo los tests
  nuevos/modificados de este change, con `-g`. Pasan.)
- [x] 5.2 Agregar un caso que, al cambiar `COMBO_DESARROLLADOR`, verifique que el panel se repinta
  con valores distintos a los del desarrollador anterior (o que al menos se dispara una nueva
  llamada de red al webservice `_DASH_X_DES`), y correr la suite confirmando que pasa.
  (Idem 5.1 -- corrido con `-g`, pasa.)

## 6. Verificación manual

- [x] 6.1 Verificar manualmente, con una categoría de `TIPO_ASIGNACION_JK3` sin horas cargadas
  (ej. "UX/UI") para el desarrollador de prueba, que el panel la muestra igual con 0h/0% en vez de
  omitirla, y dejar constancia (captura o descripción explícita) confirmada por el desarrollador.
  (Confirmado explícitamente por el desarrollador: "ya lo verifiqué y queda bien".)
