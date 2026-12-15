## 1. Base de datos

- [x] 1.1 Escribir el script del procedure `PROC_GET_MOTIVO_TICKETS_DASHD` (parámetro `P_PERIODO
  VARCHAR(10)` con valores `'SEMANA'`/`'MES'`/`'TODOS'`; devuelve siempre una fila por cada
  `TIPOS_TICKET` con `ACTIVO = 1`, con `CANTIDAD`/`PORCENTAJE` en 0 para los tipos sin tickets en el
  período -- corrección sobre la v1, que solo devolvía los tipos con datos; filtra por
  `RECLAMOS.FECHA_HORA` -- "SEMANA" = lunes de la semana calendario actual a hoy, "MES" = día 1 del
  mes calendario actual a hoy, "TODOS" sin filtro de fecha -- devuelve `COD_TIPO_TICKET`,
  `DESCRIPCION_TIPO_TICKET`, `CANTIDAD`, `PORCENTAJE` con el contrato `RESULTADO`/`MENSAJE_ERROR`) en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/proc_get_motivo_tickets_dashd_v2.sql` y
  verificar que el archivo exista con el SQL completo.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script. Tras la
  confirmación, ejecutarlo con `query_database` (o pedirle al desarrollador que lo corra si el
  agente no puede) y mover el archivo a
  `db-scripts/dashboardDocumentacionProcesos/aplicados/<AAAAMMDD>-proc_get_motivo_tickets_dashd_v2.sql`
  -- verificar con `extract_ddl` (`type: procedure`) que `PROC_GET_MOTIVO_TICKETS_DASHD` quedó
  actualizado en la base.
- [x] 1.3 Probar el procedure manualmente con `query_database` (`SELECT * FROM
  PROC_GET_MOTIVO_TICKETS_DASHD('SEMANA')`, luego `'MES'` y `'TODOS'`) y verificar que
  `RESULTADO = 1`, que siempre devuelve las 6 filas de `TIPOS_TICKET` activos, que la suma de
  `PORCENTAJE` por período redondea a 100 (o 0 si no hubo tickets en ese período), y que los
  `COD_TIPO_TICKET` devueltos coinciden con `TIPOS_TICKET`.

## 2. Webservice

- [x] 2.1 Dar de alta el webservice `DATASET_PROCEDURE` con `crear_webservice_desde_procedure`
  (`nombreProcedure: "PROC_GET_MOTIVO_TICKETS_DASHD"`) y verificar en la respuesta que quedó
  creado/reutilizado y linkeado al formulario `abm/dashboardDocumentacionProcesos`.
- [x] 2.2 Verificar con `consultar_parametros_webservice` que el parámetro `P_PERIODO` quedó
  registrado con el `TIPO` correcto (`VarChar`) y que el nombre coincide con el usado en el SP (no
  asumir coincidencia automática -- ver gotcha de `jk3-javascript-conventions`).
- [x] 2.3 Confirmar con el desarrollador si el webservice nuevo debe declararse en
  `dependencias/dependencias.json` del formulario (ver regla de "Dependencias faltantes" de
  `CLAUDE.md`) antes de linkearlo ahí.

## 3. Control y JS del panel

- [x] 3.1 Modificar el `TEXTO` de `HTMLBOX_PANEL_MOTIVO_TICKETS` (`modificar_control`) agregando el
  selector de período (Esta semana / Este mes / Todos) como grupo de botones
  `.selector-mostrar-grupo`/`.selector-mostrar-btn` (mismo maquetado que `SELECTOR_VISTAS_DASHD`,
  no un `<select>`), y los marcadores `[MARCADOR]` necesarios para pintar la barra/leyenda dinámica
  -- verificar releyendo el `TEXTO` del control tras la llamada.
- [x] 3.2 Editar `170771186-FORM_onLoad.js` para: declarar una función camelCase que invoque
  `WebserviceJKMT.Ejecutar("PROC_GET_MOTIVO_TICKETS_DASHD", {P_PERIODO: ...}, ...)`, arme el HTML de
  la barra/leyenda a partir del resultado (siempre las filas de los `TIPOS_TICKET` activos que
  devuelva el SP; si todos vienen en 0% pintar un único segmento gris `#ADB5BD` al 100% de ancho) y
  lo inyecte con jQuery en `HTMLBOX_PANEL_MOTIVO_TICKETS`, y llamarla una vez con el período por
  defecto ("Esta semana") al cargar el formulario.
- [x] 3.3 Agregar el handler de `click` de los botones del nuevo selector (mismo patrón que
  `$(document).on('click', '#selector-vistas-dashd button', ...)`: toggle de clase `active` +
  invocar la función de 3.2 con el período del botón clickeado).
- [x] 3.4 Reemplazar/eliminar el HTML hardcodeado de la barra de 4 segmentos y su leyenda fija del
  `TEXTO` del control, dejando solo los marcadores que rellena el JS.

## 4. Compilación y verificación

- [x] 4.1 Correr `compilar_y_previsualizar` y esperar `exitoso: true`.
- [x] 4.2 Releer en frío `form.html`/`form.json` buscando puntualmente `HTMLBOX_PANEL_MOTIVO_TICKETS`
  (no listar el árbol completo) y verificar que el selector y los marcadores quedaron como se
  definió en 3.1.

## 5. Testing

### Testing automatizado (Playwright)
- [x] 5.1 Crear/actualizar `playwright/specs/dashboardDocumentacionProcesos.spec.js` (o el spec ya
  existente del formulario) agregando casos: el selector de "Motivo de los tickets" muestra las 3
  opciones (como botones); al cambiar a "Este mes" se dispara una nueva llamada al webservice y el
  panel se repinta; la leyenda siempre lista los 6 tipos de `TIPOS_TICKET` activos; los porcentajes
  mostrados en el DOM suman 100.

### Verificación manual
- [x] 5.2 Con datos reales de la instancia, comparar visualmente la cantidad de segmentos y los
  porcentajes del panel contra un `SELECT` de control agrupado por `COD_TIPO_TICKET` para el mismo
  período, y pedir confirmación del desarrollador (captura o descripción explícita de lo visto).
