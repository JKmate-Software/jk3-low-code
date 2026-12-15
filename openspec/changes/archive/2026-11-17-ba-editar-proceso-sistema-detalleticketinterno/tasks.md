## 1. Verificar dependencia del dataset de proceso de sistema

- [x] 1.1 Revisar `dependencias/dependencias.json` de `abm/detalleTicketInterno`
  (170421176-detalleTicketInterno) y confirmar si ya tiene linkeado un webservice sobre
  `PROC_GET_PROCESO_SISTEMA_TODOS` (el mismo que usa `selProcesoSistemaTarea` en `abm/misTareas`).
  Si falta, mostrar tabla de la dependencia faltante y pedir confirmación explícita del
  desarrollador antes de linkear (regla de dependencias faltantes de `CLAUDE.md`).
  **Resultado:** no hace falta linkear nada. El `DATASET` de `selProcesoSistemaTarea` (ID
  17042462 en `misTareas`) es SQL inline (`SELECT COD_PROCESO_SISTEMA, PROCESO FROM
  PROC_GET_PROCESO_SISTEMA_TODOS`, decodificado de base64 en `form.json`), no un webservice
  linkeado vía `dependencias.json` — por eso no aparece en ninguno de los dos índices de
  dependencias. El control nuevo en `detalleTicketInterno` puede usar el mismo `DATASET` inline
  directamente, sin tocar `dependencias/dependencias.json`.

## 2. Script de base de datos (pendiente de confirmación)

- [x] 2.1 ~~Escribir el `ALTER PROCEDURE` de `PROC_GET_INFO_TICKET_PORTAL` agregando columnas de
  salida~~ — **no hace falta.** Al revisar el SP se confirmó que ya devuelve `COD_PROCESO_SISTEMA`
  (`R.COD_PROCESO_SISTEMA`) y `NOMBRE_PROCESO_SISTEMA` (`PS.NOMBRE` vía `LEFT JOIN
  PROCESOS_SISTEMAS`); la asunción de `design.md`/`proposal.md` de que faltaban esas columnas era
  incorrecta. Confirmado con el desarrollador: no se modifica este SP, la precarga usa esos campos
  ya existentes.
- [x] 2.2 Escribir en el mismo archivo (o uno separado si el desarrollador lo prefiere así) el
  `ALTER PROCEDURE` de `PROC_INS_MEN_TICKET_PORTAL` agregando el parámetro de entrada
  `P_COD_PROCESO_SISTEMA INTEGER = NULL` (ver `design.md` — Decisions) y la lógica para
  actualizar `COD_PROCESO_SISTEMA` del ticket solo cuando el parámetro viene no nulo.
  Verificación: el script queda redactado como texto en `pendientes/`, sin ejecutarse.
  **Hecho:** `db-scripts/detalleTicketInterno/pendientes/proceso-sistema-editable-modal-informacion.sql`
  — todavía sin ejecutar, pendiente de confirmación (tarea 2.3).
- [x] 2.3 Pedir confirmación explícita del desarrollador antes de ejecutar el script. Recién con
  esa confirmación, ejecutarlo (si el agente puede, vía `query_database`; si no, que lo corra el
  desarrollador) y mover el archivo a `db-scripts/detalleTicketInterno/aplicados/` con prefijo de
  fecha `AAAAMMDD-nombre.sql`. Verificación: el archivo aparece en `aplicados/` con ese prefijo y
  ya no está en `pendientes/`.
  **Hecho:** el desarrollador lo ejecutó manualmente y confirmó. Movido a
  `aplicados/20261117-proceso-sistema-editable-modal-informacion.sql`.
  **Bug encontrado en verificación manual (tarea 5.2) y corregido:** el ALTER PROCEDURE solo
  modifica la stored procedure — el webservice `PROC_INS_MEN_TICKET_PORTAL` (COD_METODO_WEBSERVICE
  1704213) es un objeto aparte con su propio SSQL/lista de parámetros `@...`, y nunca se actualizó
  para pasar `@P_COD_PROCESO_SISTEMA`. Por eso el proceso elegido no se grababa (el SP lo recibía
  como `NULL` siempre). Corregido con `modificar_webservice` (SSQL con `@P_COD_PROCESO_SISTEMA` al
  final) + `agregar_parametro_webservice` (`P_COD_PROCESO_SISTEMA`, `Integer`, longitud 0) — el
  desarrollador tuvo que tomar el webservice primero (no había tool MCP de checkout, el mismo
  bloqueo de "tomado por desarrollador" que ya existe para formularios). Recompilado tras el
  cambio; `dependencias/webservices/PROC_INS_MEN_TICKET_PORTAL.md` ya refleja los 15 parámetros.

## 3. Control nuevo en el modal

- [x] 3.1 Con la tool MCP `crear_control`, agregar el select "Proceso sistema" dentro de
  `modal-editar-informacion` de `abm/detalleTicketInterno`, tipo de control 17 (select), con
  `CAMPO_CLAVE_DATASET=COD_PROCESO_SISTEMA`, `CAMPO_DESC_DATASET=PROCESO` y el mismo `DATASET`
  (`SELECT COD_PROCESO_SISTEMA, PROCESO FROM PROC_GET_PROCESO_SISTEMA_TODOS`) que usa
  `selProcesoSistemaTarea` en `abm/misTareas`, respetando `RESPONSIVE` con clases Bootstrap
  (sin estilos en línea ni anchos fijos) para que quede alineado con el resto del modal (ver
  mockup en `proposal.md`). A diferencia de los selects obligatorios del modal, este select NO
  debe marcarse como campo requerido (sin validación de obligatoriedad en el front).
  **Hecho:** control `select-proceso-sistema` (ID real 170772710), `RESPONSIVE=col-12 w-75
  mx-auto`, `REQUERIDO=0`, mismo `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` que
  `selProcesoSistemaTarea`. Nota: `crear_control` esperaba el `DATASET` en SQL plano (lo codifica
  internamente a base64) — pasarlo ya en base64 lo dejó doble-encodeado; corregido con
  `modificar_control` pasando las tres propiedades (`DATASET`+ambos `CAMPO_*`) juntas en la misma
  llamada, porque llamadas separadas pisaban las propiedades no incluidas.
  **Corrección post-verificación manual:** el control nuevo quedó con el mismo `ORDEN` (7) que
  `textarea-comentario-edicion`, rompiendo el layout (el desarrollador pidió que el comentario
  quede debajo del select). Reordenado vía `modificar_control`: `textarea-comentario-edicion`
  (17042264) → `ORDEN=8`, `DIV` del botón Guardar (17042250) → `ORDEN=9`, select de proceso
  sistema se mantiene en `ORDEN=7`. Recompilado y confirmado en `form.json`.
- [x] 3.2 Llamar a `compilar_y_previsualizar` y esperar `exitoso: true`. Verificación: releer en
  frío (búsqueda puntual del ID del control nuevo, no listar todo el árbol) `form.json`/
  `form.html` de `abm/detalleTicketInterno` y confirmar que el select aparece dentro de
  `modal-editar-informacion`.
  **Hecho:** `compilar_y_previsualizar` → `exitoso: true`. Confirmado en `form.json` (control
  170772710 con las propiedades esperadas) y en `form.html` (`<select id="select-proceso-sistema">`
  dentro de `modal-editar-informacion`).

## 4. Eventos JS

- [x] 4.1 Editar `170421176-FORM_ONLOAD.js` (handler de `#btn-editar-informacion`): tras recibir
  la respuesta de `PROC_GET_INFO_TICKET_PORTAL`, precargar el nuevo select con
  `JKSelectInstances['<id-select-proceso>'].selectItem(COD_PROCESO_SISTEMA, PROCESO)`, igual que
  ya se hace con Prioridad/Usuario asignado/Tipo sistema/Estado/Tipo Ticket. Verificación:
  compilar tras el cambio (ver tarea 4.3) y abrir el modal con un ticket que tenga proceso
  asociado — el select queda preseleccionado.
  **Hecho:** `if (datos.COD_PROCESO_SISTEMA) JKSelectInstances['select-proceso-sistema'].selectItem(datos.COD_PROCESO_SISTEMA, datos.NOMBRE_PROCESO_SISTEMA);`
  (campos ya existentes de `PROC_GET_INFO_TICKET_PORTAL`, ver nota en tarea 2.1).
- [x] 4.2 Editar `170421176-17042249-BTN_GUARDAR_INFO_CLICK.js`: extraer el valor elegido del
  select nuevo y enviarlo como `P_COD_PROCESO_SISTEMA` en la llamada a
  `PROC_INS_MEN_TICKET_PORTAL` (vía `WebserviceJKMT.Ejecutar`, con el valor real extraído del
  control, nunca el objeto jQuery; omitir el parámetro en vez de mandar `null` si el select queda
  vacío). Verificación: compilar tras el cambio (ver tarea 4.3) y guardar el modal con un proceso
  distinto seleccionado — el ticket queda con el nuevo `COD_PROCESO_SISTEMA` al releerlo.
  **Hecho:** `const procesoSistema = $("#select-proceso-sistema").val();` + se arma
  `parametrosGuardar` y solo se agrega `P_COD_PROCESO_SISTEMA` si `procesoSistema` es truthy
  (si el select queda vacío, el parámetro se omite del todo).
- [x] 4.3 Llamar a `compilar_y_previsualizar` tras editar ambos eventos y esperar
  `exitoso: true` (editar un evento ya existente también requiere este paso, aunque el `.js` se
  edite directo). Verificación: respuesta `exitoso: true`.
  **Hecho:** `compilar_y_previsualizar` → `exitoso: true`.

## 6. Pedidos adicionales del desarrollador en verificación manual (fuera del alcance original)

- [x] 6.1 Mostrar "Proceso sistema" en el panel "Información" del ticket (card 1 de
  `CONTROL_FORM_1704235`, COD_PROCESO_SISTEMA_CONTROL 17042156), no solo en el modal de edición.
  **Hecho:** nueva fila `<span id="proceso-sistema-ticket">` entre "Tipo Ticket" y "Asignado a"
  (TEXTO del control editado vía `modificar_control`); `cargarInformacionTicket()` en
  `170421176-FORM_SCRIPTS.js` la popula. Recompilado y verificado en `form.html`.
- [x] 6.2 El valor mostrado (tanto en el panel "Información" como en la precarga del select del
  modal) debe ser la RUTA del proceso (`PROCESOS_SISTEMAS.PROCESO`, ej. `abm/prueba` — el mismo
  campo que arma las opciones del select vía `PROC_GET_PROCESO_SISTEMA_TODOS`), no
  `PROCESOS_SISTEMAS.NOMBRE`.
  **Hecho:** `PROC_GET_INFO_TICKET_PORTAL` ya devolvía `NOMBRE_PROCESO_SISTEMA` (`PS.NOMBRE`)
  desde antes de este change, consumido por otros formularios (ver proposal.md) — no se reutilizó
  esa columna. Se agregó una columna aditiva nueva `RUTA_PROCESO_SISTEMA` (`PS.PROCESO`) al final
  del `RETURNS`/`SUSPEND`, vía `db-scripts/detalleTicketInterno/pendientes/
  proceso-sistema-mostrar-ruta.sql` → confirmado por el desarrollador → ejecutado →
  `aplicados/20261117-proceso-sistema-mostrar-ruta.sql`. `FORM_ONLOAD.js` (precarga del select) y
  `FORM_SCRIPTS.js` (`cargarInformacionTicket`) actualizados para leer `RUTA_PROCESO_SISTEMA` en
  vez de `NOMBRE_PROCESO_SISTEMA`. Recompilado.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): agregar/actualizar
  `playwright/specs/detalleTicketInterno.spec.js` cubriendo: (a) abrir
  `modal-editar-informacion` y verificar que el select "Proceso sistema" muestra el proceso
  precargado del ticket de prueba; (b) cambiar el proceso, guardar, reabrir el modal y verificar
  que el nuevo proceso quedó persistido; (c) guardar sin tocar el select de proceso y verificar
  que el proceso original no se vació.
  **Hecho:** 7 tests nuevos (2 describe blocks) — select precargado con/sin proceso, cambiar y
  guardar (`P_COD_PROCESO_SISTEMA=7`), guardar sin tocar un select ya precargado (reenvía el mismo
  valor, `P_COD_PROCESO_SISTEMA=5`), guardar sin seleccionar ninguno (parámetro omitido, no
  bloquea), y 2 tests del panel "Información" (`#proceso-sistema-ticket` con/sin proceso). Corridos
  con `npm test -- specs/detalleTicketInterno.spec.js --grep "Proceso sistema"` → 7/7 pasan.
  El mock `datosTicketCompletos()` necesitó agregar `COD_RESULTADO_RECLAMO_VIGENTE`/`RESULTADO`
  (sin eso, `validarDatosIniciales()` bloqueaba el guardado por "Debe asignar un estado").
- [x] 5.2 Verificación manual: confirmar con el desarrollador (captura o descripción explícita)
  que el layout del select nuevo respeta el mockup de `proposal.md` (ancho/alineación vía
  `RESPONSIVE`, sin solaparse con los selects existentes del modal).
  **Hecho:** desarrollador confirmó en el navegador que todo funciona — select del modal (con el
  fix de orden del layout), guardado/persistencia del proceso (con el fix del webservice), y el
  panel "Información" mostrando la ruta del proceso.
