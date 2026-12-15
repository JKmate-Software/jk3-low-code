## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER PROCEDURE PROC_GET_TICKETS_CLIENTE_PORTAL` que agrega
  `CONTACTO` (tomado de `RECLAMOS.CONTACTO`) al final del `RETURNS`, en
  `db-scripts/misTickets/pendientes/agregar-contacto-ticket-cliente-portal.sql`, sin modificar
  los campos de salida existentes. Verificar leyendo el script escrito y comparándolo contra el
  `RETURNS` actual del procedure (`extract_ddl`/`query_database` sobre `RDB$PROCEDURES`).
- [x] 1.2 Esperar confirmación explícita del desarrollador y, tras aplicarlo (por `query_database`
  si el agente puede ejecutarlo, o manualmente por el desarrollador), mover el script a
  `db-scripts/misTickets/aplicados/<AAAAMMDD>-agregar-contacto-ticket-cliente-portal.sql`.
  Verificar consultando `RDB$PROCEDURES`/`RDB$PROCEDURE_PARAMETERS` que `CONTACTO` ya existe en el
  `RETURNS` de `PROC_GET_TICKETS_CLIENTE_PORTAL`.

## 2. Webservice

- [x] 2.1 Agregar la columna de salida `CONTACTO` al webservice `PROC_GET_TICKETS_CLIENTE_PORTAL`
  (tool MCP `agregar_columna_salida_browser` o la equivalente según el tipo `DATASET_SQL` de este
  webservice) una vez aplicado el script de 1.2. Verificar con
  `consultar_webservice_por_nombre`/`consultar_parametros_webservice` que la columna nueva figura
  en la salida registrada.

## 3. Formulario `misTickets`

- [x] 3.1 Agregar la columna "Responsable" a la grilla de tickets de la vista cliente del
  formulario `170421172-misTickets` (`abm/misTickets`) con la tool MCP `agregar_columna_grilla`,
  mapeada al campo `CONTACTO` del webservice, sin handler de edición.
- [x] 3.2 Ejecutar `compilar_y_previsualizar` y, con respuesta `exitoso: true`, releer en frío
  `form.json`/`form.html` buscando la columna nueva por su `ID` para confirmar que quedó
  persistida correctamente.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar (o crear, si no existe) `playwright/specs/misTickets.spec.js` agregando un
  caso que verifica que la grilla de la vista cliente muestra la columna "Responsable" con el
  valor de `RECLAMOS.CONTACTO` del ticket, para al menos un ticket de prueba conocido.
- [x] 4.2 Agregar un caso que confirma que las columnas existentes de la grilla
  (`COD_RECLAMO`, `TITULO_TICKET`, `TIPO_TICKET`, `ESTADO`, `PRIORIDAD`,
  `FECHA_ULTIMA_ACTUALIZACION`, `FECHA_CREACION`) siguen mostrando los mismos valores que antes
  del cambio.

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador, mostrando una captura de la grilla de `misTickets`
  (vista cliente) ya compilada, que la columna "Responsable" se ve correctamente posicionada y
  legible junto al resto de columnas.
