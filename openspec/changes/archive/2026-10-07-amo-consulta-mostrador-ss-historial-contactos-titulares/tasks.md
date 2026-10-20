## 1. Base de datos (scripts, no ejecución directa)

- [x] 1.1 Escribir el script en `db-scripts/ConsultaMostradorServiciosSociales/pendientes/IDX_HIST_CFG_CUO_PER_CLI_CONFIG.sql`
      con `CREATE INDEX IDX_HIST_CFG_CUO_PER_CLI_CONFIG ON HIST_CONFIG_CUOTA_PER_CLI (COD_CONFIGURACION);`
      (design D3). Verificar que el archivo existe y que el nombre del índice tiene ≤ 31 caracteres.
- [x] 1.2 Escribir el script en `db-scripts/ConsultaMostradorServiciosSociales/pendientes/PROC_GET_MENSAJES_SOLICITUD_EXT.sql`
      con el `CREATE OR ALTER PROCEDURE PROC_GET_MENSAJES_SOLICITUD_EXT (P_COD_CONFIGURACION INTEGER)` según design D2
      (encabezado Nombre/Descripción/Última modificación, contrato `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)`,
      titulares de `CONFIG_CUOTA_PER_CLIENTES` ∪ `HIST_CONFIG_CUOTA_PER_CLI` unidos a `CAT_AFILIADO` con
      `PARENTESCO = 'Titular'`, `ORDER BY FECHA_HORA DESC`, columnas en común con los mismos nombres que
      `PROC_GET_MENSAJES_CLIENTES_EXT` más `COD_CLIENTE` y `TITULAR`). Verificar que el archivo existe y revisarlo
      con el desarrollador.
- [x] 1.3 Una vez que el desarrollador confirmó que ambos scripts están aplicados (y movidos a `aplicados/` según
      `db-scripts/README.md`), verificar con `get_indices("HIST_CONFIG_CUOTA_PER_CLI")` que existe el índice y, con
      `query_database`, que `SELECT * FROM PROC_GET_MENSAJES_SOLICITUD_EXT(<cod_config con cambio de titular>)` devuelve
      mensajes de más de un `COD_CLIENTE`, ordenados por `FECHA_HORA` desc, y que con `NULL` devuelve una fila con
      `RESULTADO = 0`.
- [x] 1.4 Verificar el plan de ejecución del SP (o de su consulta de titulares): el acceso a `HIST_CONFIG_CUOTA_PER_CLI`
      debe salir como `INDEX (IDX_HIST_CFG_CUO_PER_CLI_CONFIG)` y no `NATURAL`.

      _Verificado por el desarrollador en SQLHammer (2026-10-06): `PLAN JOIN (H INDEX (IDX_HIST_CFG_CUO_PER_CLI_CONFIG),
      CA INDEX (PK_CAT_AFILIADO))`, Execute 16 ms._
## 2. Webservices

- [x] 2.1 `crear_webservice_desde_procedure(formId=1000010134, nombreProcedure="PROC_GET_MENSAJES_SOLICITUD_EXT")`;
      anotar el `COD_METODO_WEBSERVICE` y el nombre real del parámetro registrado (`P_COD_CONFIGURACION`).
- [x] 2.2 `modificar_webservice` sobre ese `COD_METODO_WEBSERVICE`: nombre `FIRST100_PROC_GET_MENSAJES_SOLICITUD_EXT`,
      tipo `DATASET_SQL`, SSQL `SELECT FIRST 100 * FROM PROC_GET_MENSAJES_SOLICITUD_EXT(@P_COD_CONFIGURACION)`,
      categoría 1000 (design D4). Verificar con `consultar_webservice_por_nombre`.
- [x] 2.3 Volver a llamar a `crear_webservice_desde_procedure(formId=1000010134, nombreProcedure="PROC_GET_MENSAJES_SOLICITUD_EXT")`
      y verificar que la respuesta trae `reutilizado: false`.
- [x] 2.4 Verificar con `listar_webservices_del_formulario` que los dos webservices están linkeados a 1000010134 (si el
      `FIRST100_` no aparece, linkearlo con `linkear_webservice_formulario`) y que ambos figuran en
      `dependencias/dependencias.json`.

## 3. Estructura del formulario (tools MCP)

- [x] 3.1 `crear_control` TABCONTAINER `TABS_CONTACTOS` (`col-md-12`) con padre `TAB_CONTACTOS` (10079256).
- [x] 3.2 `crear_control` TABPANEL `TAB_CONTACTOS_ACTUAL` (título "Titular actual", orden 1) y TABPANEL
      `TAB_CONTACTOS_HISTORIAL` (título "Historial de titulares", orden 2), ambos con padre `TABS_CONTACTOS`.
- [x] 3.3 `mover_control` de `ddlCatMensaje`, `txtMensaje`, `CONTROL_FORM_100801125`, `CONTROL_FORM_10079298` y
      `grillamensajes` a `TAB_CONTACTOS_ACTUAL`, en ese orden (1..5).
- [x] 3.4 `crear_control` SELGRID `grillaMensajesHistorial` (`col-md-12`, `BUSCADOR`=0, `MULTISELECCION`=0,
      `AUTOMATICO`=0) con padre `TAB_CONTACTOS_HISTORIAL`, y `agregar_columna_grilla` para `FECHA_HORA` (Fecha/Hora),
      `TITULAR` (Titular), `MENSAJE` (Mensaje), `USUARIO` (Usuario) y `CATEGORIA` (Cat. Mensaje). No se agregan
      controles de carga en esa sub-solapa.
- [x] 3.5 `compilar_y_previsualizar(1000010134)`, esperar `exitoso: true` y, con una lectura nueva, verificar en
      `form.json` que los cinco controles quedaron bajo `TAB_CONTACTOS_ACTUAL` y la grilla nueva bajo
      `TAB_CONTACTOS_HISTORIAL`, y en `form.html` que existe el `<a>` con id `TAB_TAB_CONTACTOS_HISTORIAL` (lo usa el
      handler de 4.2) y la tabla de `grillaMensajesHistorial`.
      _Nota de implementación: `mover_control` con `nuevoControlAnteriorId` dejó los cinco controles en orden invertido
      y los TABPANEL con ORDEN 2/0; se corrigió con `modificar_control` (`ORDEN`) y se recompiló._
- [x] 3.6 `crear_evento_control` `onPintarCelda` en `grillaMensajesHistorial` que formatea `FECHA_HORA` como
      `DD/MM/YYYY HH:mm` (salvo `PRJ_ODONTOS`), igual que `GRILLAMENSAJES_ONPINTARCELDA`. Verificado: aparece en
      `form.json` (evento 4000) y en `eventos/1000010134-1117412346-grillaMensajesHistorial_ONPINTARCELDA.js`.

## 4. JavaScript (`eventos/1000010134-FORM_SCRIPTS.js`)

- [x] 4.1 Parametrizar `pintarFilas(idGrilla)` con `idGrilla = idGrilla || 'grillamensajes'` y reemplazar el literal
      `"grillamensajes"` interno por `idGrilla`. Verificar que las llamadas existentes sin argumento siguen igual.
- [x] 4.2 Agregar `cargarMensajesHistorialTitulares(codConfiguracion)` y el handler
      `$("#TAB_TAB_CONTACTOS_HISTORIAL").click(...)` según design D5 (`WebserviceJKMT.Ejecutar`, variante `FIRST100_`
      con `existePrecompilador("PRJ_ODONTOS")`, filtro `RESULTADO == 1`, mismo formateo de `MENSAJE`,
      `pintarFilas('grillaMensajesHistorial')`, error con `BSAlert`, sin `alert`, `let` en todas las variables, líneas
      ≤ 120 caracteres). No tocar `$("#TAB_TAB_CONTACTOS").click(...)` ni `cargarMensajeCliente`.
- [x] 4.3 `compilar_y_previsualizar(1000010134)` (el JS editado en un evento existente necesita compilar para tomar
      efecto), esperar `exitoso: true` y releer `eventos/1000010134-FORM_SCRIPTS.js` desde el VFS para confirmar
      que el código quedó persistido (`form.html` no incluye el JS de los eventos, así que no sirve para verificarlo).

- [x] 4.4 Ajustes tras la prueba del desarrollador (2026-10-06): `FuncionesGrillas.ocultarSeleccion('grillaMensajesHistorial')`
      en `FormatoGrilla()` (la grilla mostraba la columna SEL) y el handler de `TAB_TAB_CONTACTOS_HISTORIAL` exige también
      `txtcodclie` (cargaba el historial con un número tipeado en `TXTCOD_CONFIG` sin solicitud cargada). Compilado y
      verificado en el `.js` releído desde el VFS.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): `ConsultaMostradorServiciosSociales` ya está en
      `playwright/formularios.json`, así que lo cubre el smoke genérico (sin spec nuevo). Correr
      `npm test -- -g "ConsultaMostradorServiciosSociales"` y verificar que pasa (el formulario carga sin errores JS).
      _Corrido como `npm test -- specs/_smoke.spec.js -g "ConsultaMostradorServiciosSociales" --project=DESARROLLO`: 1 passed.
      Con el filtro solo, la corrida aborta por un error ajeno al change en `specs/visualizacion_datos_contratos_ss2.spec.js`
      (`loadConfig is not a function`)._
- [x] 5.2 Testing con Claude in Chrome sobre la instancia DESARROLLO, con una solicitud que haya tenido cambio de titular
      (buscarla en `HIST_CONFIG_CUOTA_PER_CLI` con `query_database`): en Contactos, "Titular actual" muestra lo mismo que
      antes y permite cargar un mensaje que aparece al refrescar; "Historial de titulares" muestra los mensajes de los dos
      titulares con la columna Titular y los colores por categoría; sin solicitud seleccionada, la grilla queda vacía.
      _Avance (2026-10-06): sin Claude in Chrome en la sesión, se ejercitó con un spec Playwright temporal (ya borrado)
      contra DESARROLLO, solicitud 125: "Titular actual" activa por defecto; sin solicitud, historial vacío; con 125,
      203 filas de los 3 titulares (25723, 164840, 168025); sin controles de carga en el historial; sin errores JS.
      Pendiente: alta de un mensaje en "Titular actual" (escribe datos reales, no se automatizó) y colores/fecha (5.3)._
      _Confirmado por el desarrollador con capturas (2026-10-06), solicitud 125 sin "Sólo Activo": historial con los
      3 titulares, sin columna SEL, Usuario/Cat. Mensaje visibles con scroll; alta de "prueba historial titulares" en
      "Titular actual" OK (grabada al cliente seleccionado 59278, dependiente, por eso no figura en el historial);
      sin solicitud, historial vacío._
- [x] 5.3 Verificación manual (layout): que las sub-solapas y la grilla nueva se vean bien dentro de `TAB_CONTACTOS` y que
      la columna `MENSAJE` mantenga su ancho y su ajuste de línea. Requiere confirmación del desarrollador, de preferencia
      con captura.

## 6. Ajuste: el historial muestra solo los titulares anteriores (revisión 2026-10-06)

- [x] 6.1 Escribir el script en `db-scripts/ConsultaMostradorServiciosSociales/pendientes/PROC_GET_MENSAJES_SOLICITUD_EXT-solo-anteriores.sql`:
      `CREATE OR ALTER PROCEDURE PROC_GET_MENSAJES_SOLICITUD_EXT` con la misma firma y columnas de salida, tomando
      los titulares solo de `HIST_CONFIG_CUOTA_PER_CLI` (`PARENTESCO = 'Titular'`) y excluyendo con `NOT EXISTS` a
      quien hoy es titular en `CONFIG_CUOTA_PER_CLIENTES` (design D2). Actualizar el encabezado (Descripción y Última
      modificación). Verificar que el archivo existe y revisarlo con el desarrollador.
- [x] 6.2 Con confirmación explícita del desarrollador, aplicar el script en DESARROLLO y en Plenitud (lo corre el
      desarrollador; `query_database` no permite DDL) y moverlo a `aplicados/` con prefijo de fecha. Verificar en
      DESARROLLO con `query_database` sobre `PROC_GET_MENSAJES_SOLICITUD_EXT`: 75849 → solo 209007 (OJEDA DE COLMAN);
      57997 → solo 147396 y 289650 (111 filas); 56359 → solo 282439 (12 filas); 125 → solo 25723 y 168025;
      75158 → 0 filas; `NULL` → una fila con `RESULTADO = 0`.
- [x] 6.3 Sin cambios de JS ni de webservices (misma firma). Re-correr
      `npm test -- specs/_smoke.spec.js -g "ConsultaMostradorServiciosSociales" --project=DESARROLLO` y verificar que pasa;
      repetir en el formulario la prueba manual con 75849 (historial solo con OJEDA DE COLMAN) y 75158 (historial vacío).
      Requiere confirmación del desarrollador, de preferencia con captura.
      _Verificado (2026-10-07): DESARROLLO con `query_database` (75849 → 209007; 57997 → 111 filas de 147396 y 289650;
      56359 → 12; 125 → 69; 75158 → 0; NULL → RESULTADO 0); Plenitud aplicado por el desarrollador. Smoke 1 passed.
      Capturas del desarrollador: 75849 muestra solo OJEDA DE COLMAN (incluye un "comentario de prueba" cargado en la
      prueba) y 75158 historial vacío._
