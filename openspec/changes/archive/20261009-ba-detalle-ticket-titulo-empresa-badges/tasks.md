## 1. Base de datos — nuevo campo de empresa en `PROC_GET_INFO_TICKET_PORTAL`

- [x] 1.1 Escribir el script de modificación de `PROC_GET_INFO_TICKET_PORTAL` (agrega el parámetro
  de salida `NOMBRE_CLIENTE_TICKET VARCHAR(100)` vía `LEFT JOIN CLIENTES C ON C.COD_CLIENTE =
  R.COD_CLIENTE`, seleccionando `C.NOMBRE`) en
  `db-scripts/detalleTicketInterno/pendientes/alter-proc-get-info-ticket-portal-empresa.sql` — el
  change toca dos formularios (`detalleTicket` y `detalleTicketInterno`) pero el campo se agrega a un
  único procedure compartido, así que el script va en la carpeta del formulario donde se originó el
  pedido (`detalleTicketInterno`); no ejecutar directo contra la base; verificar que el archivo quede
  en `pendientes/` a la espera de confirmación del desarrollador.
- [x] 1.2 Mostrarle el script al desarrollador y esperar confirmación explícita antes de aplicarlo.
  Una vez confirmado: ejecutarlo (si la herramienta lo permite, vía `query_database`) y mover el
  archivo a `db-scripts/detalleTicketInterno/aplicados/<AAAAMMDD>-alter-proc-get-info-ticket-portal-empresa.sql`;
  si no se puede ejecutar desde acá, pedirle al desarrollador que lo corra manualmente y mover el
  archivo recién cuando confirme que lo aplicó.
- [x] 1.3 Verificar la columna nueva corriendo `SELECT * FROM PROC_GET_INFO_TICKET_PORTAL(<algún
  COD_RECLAMO real>)` y confirmando que `NOMBRE_CLIENTE_TICKET` devuelve el nombre esperado.

## 2. `abm/detalleTicket` (vista cliente) — título y badges

- [x] 2.1 Editar `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`,
  función `cargarInformacionTicket`: reemplazar la línea que setea `titulo-detalle-ticket` por
  `"#T-" + codReclamo + " " + (datos.TITULO_TICKET || "")` (siempre con el prefijo, ya no solo en
  el fallback) — es un evento ya existente, se edita el `.js` directo.
- [x] 2.2 Eliminar con `eliminar_control` los controles `nro-ticket-badge`, `estado-ticket-badge` y
  `prioridad-ticket-badge` del formulario `170421168-detalleTicket`.
- [x] 2.3 En el mismo `FORM_SCRIPTS.js`, quitar las líneas que referencian esos controles eliminados
  (`aplicarBadgeEstado("#estado-ticket-badge", ...)`, `aplicarBadgePrioridad("#prioridad-ticket-badge",
  ...)`, `$("#nro-ticket-badge").text(...)`), dejando solo las variantes no-badge (`#estado-ticket`,
  `#prioridad-ticket`).
- [x] 2.4 Llamar `compilar_y_previsualizar` para `170421168-detalleTicket` y verificar en frío
  (releyendo `form.json`/`form.html`) que los tres controles ya no existen y que el título renderiza
  el `ID` esperado.

## 3. `abm/detalleTicketInterno` (vista interna) — título, línea de empresa y badges

- [x] 3.1 Editar `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`,
  función `cargarInformacionTicket`: mismo cambio de título que 2.1 (`"#T-" + codReclamo + " " +
  (datos.TITULO_TICKET || "")`).
- [x] 3.2 Crear con `crear_control` un control `HTMLBOX` (`<p class="text-secondary ml-1
  d-flex align-items-center gap-2 mb-0"><span id="empresa-ticket-desc"></span><span
  id="separador-empresa-contacto" class="d-none">-</span><span id="contacto-ticket-desc"
  class="d-flex align-items-center gap-1"></span></p>`) debajo de `titulo-detalle-ticket` para
  mostrar el nombre de la empresa (corregido de un intento inicial con `STATIC`, que renderiza como
  label+input) y, al lado, un ícono `icon-circle-user-round fs-5` (sin background, pedido explícito
  del desarrollador) + el contacto del ticket (`PROC_GET_INFO_TICKET_PORTAL` ya devuelve
  `CONTACTO`), separados por un `-` que solo se muestra si ambos datos están presentes.
- [x] 3.3 En `cargarInformacionTicket`, setear el texto de `#empresa-ticket-desc` con
  `datos.NOMBRE_CLIENTE_TICKET` (campo agregado en la tarea 1) y el de `#contacto-ticket-desc` con
  el ícono + `datos.CONTACTO` (si viene vacío, no se muestra, y se oculta el separador), ocultando el
  `<p>` contenedor completo cuando el ticket no tiene cliente asociado.
- [x] 3.4 Eliminar con `eliminar_control` los controles `nro-ticket-badge`, `estado-ticket-badge` y
  `prioridad-ticket-badge` del formulario `170421176-detalleTicketInterno`, y quitar del
  `FORM_SCRIPTS.js` las líneas que los referencian (mismo criterio que 2.3).
- [x] 3.5 Llamar `compilar_y_previsualizar` para `170421176-detalleTicketInterno` y verificar en frío
  que el control nuevo de empresa existe y renderiza, que los tres badges ya no existen, y que el
  título muestra el `ID` esperado.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar o crear
  `playwright/specs/detalleTicket.spec.js` y `playwright/specs/detalleTicketInterno.spec.js`
  cubriendo: el título arranca con `#T-<numero>`; en `detalleTicketInterno` aparece la línea de
  empresa con el nombre esperado; en `detalleTicket` esa línea no aparece; en ambos no quedan los
  tres controles de badge. Se agregó también cobertura del contacto + ícono y de la lógica del
  separador `-` (visible solo con empresa y contacto presentes).
- [x] 4.2 Verificación manual: abrir un ticket real en `detalleTicket` y en `detalleTicketInterno` y
  confirmar visualmente el formato del título, la línea de empresa (solo interno) y la ausencia de
  badges — confirmado por el desarrollador (tickets #74590 y #74818).
