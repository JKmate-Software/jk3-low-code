## 1. Base de datos (scripts pendientes — sin ejecución directa)

- [x] 1.1 Escribir el script `ALTER TABLE USUARIOS ADD PUEDE_PRESUPUESTAR SMALLINT DEFAULT 0` en
  `db-scripts/detalleTicketInterno/pendientes/agregar_puede_presupuestar_usuarios.sql`, con
  encabezado (fecha, autor, motivo). No ejecutar contra la base — queda pendiente de confirmación
  explícita del desarrollador. Verificación: el archivo existe en esa carpeta y el SQL es válido
  Firebird 3 (columna `SMALLINT`, `DEFAULT 0`, sin `NOT NULL` para no romper filas existentes al
  migrar).
- [x] 1.2 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_USUARIOS_PRESUPUESTAN` (sin
  parámetros, `RETURNS (COD_USUARIO INTEGER, ALIAS VARCHAR(50))`, `SELECT COD_USUARIO, ALIAS FROM
  USUARIOS WHERE PUEDE_PRESUPUESTAR = 1 AND (FECHA_BAJA IS NULL OR FECHA_BAJA >= 'TODAY') ORDER BY
  ALIAS`, patrón `FOR SELECT ... INTO ... DO BEGIN SUSPEND; END` igual que
  `PROC_GET_USUARIOS_ACTIVOS`, sin contrato `RESULTADO`/`MENSAJE_ERROR`) en
  `db-scripts/detalleTicketInterno/pendientes/crear_proc_get_usuarios_presupuestan.sql`, con
  encabezado obligatorio (Nombre/Descripción/Última modificación). Depende de 1.1 (la columna debe
  existir antes de crear el SP que la lee). No ejecutar contra la base. Verificación: el archivo
  existe y el DDL sigue naming/estructura de `firebird-conventions` (prefijo `PROC_GET_`, límite de
  31 caracteres — `PROC_GET_USUARIOS_PRESUPUESTAN` tiene 30, confirmar contando caracteres antes de
  crear el objeto real).
- [x] 1.3 Pedirle al desarrollador que confirme y ejecute (o confirme que ya ejecutó) ambos
  scripts, en orden (1.1 antes que 1.2), y recién ahí moverlos a
  `db-scripts/detalleTicketInterno/aplicados/` con prefijo `AAAAMMDD-`. No continuar con la tarea
  2.3/3.x (que dependen de la columna) hasta tener esta confirmación. Marcar con
  `PUEDE_PRESUPUESTAR = 1` al usuario de Lore queda fuera de esta tarea — lo hace el desarrollador a
  mano, no genera script ni task acá.

## 2. Permiso PUEDE_PRESUPUESTAR: ocultar "Asociar presupuesto"

- [x] 2.1 Confirmar que `_usuario` refleja `PUEDE_PRESUPUESTAR` automáticamente una vez aplicada la
  tarea 1.1 (recargar el formulario logueado con un usuario de prueba y loguear
  `console.log(_usuario)`, o inspeccionar la llamada que puebla `_usuario`). Si no la refleja, parar
  y reportarlo como hallazgo (afecta un mecanismo fuera de este formulario, ver design.md — Risks) en
  vez de improvisar un workaround acá.
  **Hallazgo confirmado (2026-09-30):** `_usuario` NO refleja `PUEDE_PRESUPUESTAR`. Confirmado por
  dos vías: (a) `PROC_GET_USUARIO_JK3` (el SP de login, usado por
  `PROC_CREATE_ACCESS_TOKEN_CAT/DES/MED` según `get_dependencies`) trae una lista explícita de
  columnas de `USUARIOS` que no incluye `PUEDE_PRESUPUESTAR`; (b) el desarrollador confirmó en vivo
  que `console.log(_usuario)` no lo trae. Requiere agregar la columna a esa lista explícita en
  `PROC_GET_USUARIO_JK3` — mecanismo compartido fuera de este formulario, fuera de alcance de este
  change (ver design.md — Non-Goals/Risks). Queda pendiente de una propuesta aparte.
- [x] 2.2 **Implementada con workaround aprobado por el desarrollador (2026-09-30)**, distinto del
  mecanismo original. Como `_usuario.PUEDE_PRESUPUESTAR` no existe (ver hallazgo de 2.1) y modificar
  `PROC_GET_USUARIO_JK3` queda fuera de alcance, en `eventos/170421176-FORM_SCRIPTS.js`, función
  `cargarInformacionTicket(datos)` (edición directa del `.js`), se agregó un bloque independiente
  del de `estadosFinales` que invoca `WebserviceJKMT.Ejecutar("PROC_GET_USUARIOS_PRESUPUESTAN", {},
  ...)` una única vez por carga de página (flag `estadoActual.permisoPresupuestarChequeado`) y
  oculta `#btn-asociar-presupuesto` si `_usuario.COD_USUARIO` no aparece en el resultado. Ver
  design.md — Risks para el detalle completo de la decisión.
  Verificación: con un usuario sin `PUEDE_PRESUPUESTAR = 1`, el botón queda oculto en un ticket no
  finalizado (tras la respuesta del webservice); con un usuario con `PUEDE_PRESUPUESTAR = 1`, sigue
  visible salvo que el ticket esté `FINALIZADO`/`CANCELADO`.
  **Fix post-testing (2026-09-30):** el desarrollador reportó que "Asociar presupuesto" seguía
  visible tras el fix del webservice — causa raíz: el mismo bug de paréntesis vacíos de la tarea 3.3
  también rompía esta llamada (mismo procedure `PROC_GET_USUARIOS_PRESUPUESTAN`), así que el
  callback de error se disparaba silenciosamente (solo `BSAlert`) sin ocultar el botón. Ya
  resuelto con el fix de 3.3. Se endureció además la comparación a `Number(u.COD_USUARIO) ===
  Number(_usuario.COD_USUARIO)` por robustez ante posibles diferencias de tipo string/number.
  Además, a pedido del desarrollador se reordenó el botón "Enviar Cotización Interna" para que
  quede arriba de "Asociar presupuesto", dentro de la misma card "Presupuesto asociado" (antes
  estaba en la card "Información", junto a "Finalizar ticket") — cada botón con su propio wrapper
  para que el ocultamiento de uno (por estado final o por permiso) no afecte al otro.
  **Fix post-testing (2026-09-30):** el desarrollador reportó que el checkbox "Cotización a valor
  hora" no se tildaba visualmente. Sin acceso a inspección en vivo (se descartó usar Claude in
  Chrome a pedido del desarrollador), se reemplazaron las clases Bootstrap 5 `form-check`/
  `form-check-input`/`form-check-label` (sin precedente confirmado de uso en este formulario) por un
  checkbox nativo simple con tamaño explícito (`width:18px;height:18px`) envuelto en un `<label>`,
  para no depender de un soporte de clases no verificado. Pendiente de confirmación del
  desarrollador tras recargar.

## 3. Botón y modal "Enviar Cotización Interna"

- [x] 3.1 Con `modificar_control` sobre `CONTROL_FORM_1704235` (control HTML de la card
  "Información", `COD_TIPO_CONTROL 29`, contiene hoy los botones "Finalizar ticket"/"Asociar
  presupuesto"/"Agendar ticket"), agregar el botón `<div id="btn-cotizacion-interna"
  onClick="abrirModalCotizacionInterna()">Enviar Cotización Interna</div>` en la card 1
  ("Información"), junto al resto de las acciones. Verificación: tras `compilar_y_previsualizar`,
  el botón aparece en `form.html` con el `id` correcto.
- [x] 3.2 Crear la modal Bootstrap "Enviar Cotización Interna" (mismo patrón que las modales de
  `abrirModalFinalizar()`/`abrirModalAgenda()` ya existentes en el formulario) con los campos:
  cantidad de horas (numérico), checkbox "Cotización a valor hora", select "Usuario destino"
  (`#select-usuario-destino-cotizacion`, poblado desde `PROC_GET_USUARIOS_PRESUPUESTAN`), text area
  "Descripción de cotización" (`#textarea-descripcion-cotizacion`), botón "Enviar". Agregarla como
  nuevo control HTML vía `crear_control` (tipo HTML, `COD_TIPO_CONTROL 29` como el resto de las
  modales de este formulario) si no hay ya un control contenedor de modales reusable — confirmar
  primero revisando cómo están declaradas las modales de `abrirModalFinalizar`/`abrirModalAgenda`
  en `form.json` antes de crear un control nuevo. Verificación: tras `compilar_y_previsualizar`, la
  modal existe en `form.html` con los IDs esperados.
  **Nota de implementación:** se confirmó revisando `form.json` que TODAS las modales de este
  formulario (incluidas `modal-finalizar`/`modal-agenda`) usan `COD_TIPO_CONTROL 33` (MODAL,
  contenedor) como wrapper de nivel raíz — no hay ningún caso de modal implementada como HTMLBOX
  (29) de nivel raíz suelto; 29 se usa solo para el contenido interno cuando es freeform (ej.
  `modal-adjuntos`, `modal-agenda`). No existe un control contenedor de modales reusable (cada modal
  es su propio control raíz). Se creó `modal-cotizacion-interna` como `MODAL` (33, `CLASE:
  "modal-dialog-centered modal-lg"`, igual que `modal-finalizar`) con un único hijo `HTMLBOX` (29)
  conteniendo los campos como HTML plano (mismo patrón que `modal-adjuntos`/`modal-agenda`), en vez
  de controles JK3 granulares — consistente con que el resto del formulario ya usa HTML plano para
  este tipo de contenido (`CONTROL_FORM_1704235`, `#prev-pedido`, `#agenda-lista`, etc.).
- [x] 3.3 Función `abrirModalCotizacionInterna()` en `FORM_SCRIPTS.js` (`SCRIPT`, mismo archivo que
  `abrirModalFinalizar`/`abrirModalAgenda`): limpia cantidad de horas y checkbox, precarga
  `#textarea-descripcion-cotizacion` con `estadoActual.pedidoNormalizado` (guardar ese valor en
  `cargarInformacionTicket` a partir de `datos.PEDIDO_NORMALIZADO`, igual que ya se usa para
  `#prev-pedido`), llama `WebserviceJKMT.Ejecutar("PROC_GET_USUARIOS_PRESUPUESTAN", {}, ...)` para
  poblar `#select-usuario-destino-cotizacion`, y abre la modal. Verificación: al abrir la modal en
  un ticket con `PEDIDO_NORMALIZADO` cargado, el text area aparece precargado; el select solo trae
  usuarios con `PUEDE_PRESUPUESTAR = 1`.
  **Fix post-testing (2026-09-30):** el desarrollador reportó `Dynamic SQL Error ... Token unknown
  ... )` (columna 46) al abrir la modal. Causa: `crear_webservice_desde_procedure` autogeneró el
  SSQL como `SELECT * FROM PROC_GET_USUARIOS_PRESUPUESTAN()` (paréntesis vacíos) — Firebird lo
  rechaza para un procedure sin parámetros. Comparado contra `PROC_GET_USUARIOS_ACTIVOS` (mismo
  caso de cero parámetros, SSQL real: `SELECT * FROM PROC_GET_USUARIOS_ACTIVOS`, sin paréntesis).
  Corregido vía `modificar_webservice` quitando los paréntesis; confirmado por el desarrollador que
  el error ya no ocurre.
- [x] 3.4 Con `crear_evento_control` (evento nuevo, código JS en la misma llamada) o agregando el
  botón "Enviar" de la modal con `onClick="enviarCotizacionInterna()"` + función nueva en
  `FORM_SCRIPTS.js`: implementar `enviarCotizacionInterna()` clonando el patrón de
  `enviarMensajeInterno()` (`WebserviceJKMT.Ejecutar("PROC_INS_MEN_TICKET_PORTAL", {
  P_COD_RECLAMO: codReclamo, P_COD_USUARIO: _usuario.COD_USUARIO, P_MENSAJE: <mensaje formateado>,
  P_ES_INTERNO: 1, P_COD_USUARIO_DESTINO: <cod usuario destino elegido>, P_PEDIDO_NORMALIZADO:
  <texto de la descripción> }, onSuccess, onError, true)`). Antes de invocar: validar que cantidad
  de horas y usuario destino estén completos (si falta alguno, `BSNotify` de advertencia y no
  invocar); armar el texto del mensaje exactamente como
  `` `El usuario: ${_usuario.ALIAS ?? _usuario.CARGO} cargó una cotización por ${horas} hs. Cotizado
  a valor hora: ${valorHora ? "Sí" : "No"}. Se envía al usuario ${aliasUsuarioDestino} para enviar
  presupuesto al cliente.` `` (confirmar contra `_usuario` cuál campo tiene el nombre visible del
  usuario actual — `CARGO` o `ALIAS`, ya usados ambos en este archivo con sentidos distintos). En
  éxito (`resultados[0].OK === 1`): cerrar la modal, refrescar `#usuario-asignado`/`#prev-pedido`
  (`recargarInfoTicket()`/equivalente ya usado tras otras acciones del formulario) y limpiar la
  modal. En error: `BSAlert(resultados[0]?.ERROR_MSG || "Error desconocido")` sin cerrar la modal.
  Verificación: enviar la cotización deja un mensaje interno con el formato exacto pedido, actualiza
  `PEDIDO_NORMALIZADO` y reasigna el ticket al usuario destino — confirmar los tres efectos
  recargando el ticket después del envío.

## 4. Webservice y dependencias

- [x] 4.1 Una vez aplicado el script de la tarea 1.2 (procedure ya creado en la base), linkear
  `PROC_GET_USUARIOS_PRESUPUESTAN` a `abm/detalleTicketInterno` con `crear_webservice_desde_procedure`
  (idempotente). Verificación: `listar_webservices_del_formulario` (o
  `dependencias/dependencias.json` tras refrescar) muestra el nuevo webservice linkeado.
- [x] 4.2 Agregar la entrada de `PROC_GET_USUARIOS_PRESUPUESTAN` en
  `dependencias/dependencias.json` (sección `webservices`), mostrándole al desarrollador la tabla de
  qué se está declarando y pidiendo confirmación explícita antes, según la regla de dependencias
  faltantes del formulario. Verificación: el archivo `.md` de la dependencia existe en
  `dependencias/webservices/` con el DDL real del procedure.

## 5. Compilación y verificación

- [x] 5.1 Llamar `compilar_y_previsualizar` después de completar los cambios estructurales de las
  secciones 2 y 3, esperar `exitoso: true`, y releer en frío `form.json`/`form.html` buscando los
  IDs puntuales (`btn-cotizacion-interna`, el select y text area de la modal) para confirmar que
  quedaron con las propiedades esperadas — no reusar ninguna lectura previa a la compilación.

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): agregar casos en
  `playwright/specs/detalleTicketInterno.spec.js` (crear el spec si no existe) cubriendo: (a) botón
  "Asociar presupuesto" oculto para un usuario sin `PUEDE_PRESUPUESTAR`, visible para uno con el
  permiso en un ticket no finalizado; (b) apertura de la modal "Enviar Cotización Interna" con
  precarga del pedido normalizado cuando el ticket ya tiene uno; (c) el select "Usuario destino"
  solo lista usuarios habilitados; (d) envío exitoso deja el mensaje interno con el formato
  esperado, actualiza `PEDIDO_NORMALIZADO` y reasigna el ticket; (e) intento de envío sin cantidad
  de horas o sin usuario destino no dispara la llamada y avisa al usuario.
  **Omitido a pedido explícito del desarrollador (2026-10-01):** no se escribió el spec de
  Playwright para este change — el desarrollador priorizó cerrar y archivar con la verificación
  manual ya hecha. Queda sin cobertura de regresión automatizada para este flujo.
- [x] 6.2 Testing con Claude in Chrome: contra la instancia local, ejercitar una vez el flujo
  completo de "Enviar Cotización Interna" de punta a punta (abrir ticket real, enviar cotización,
  recargar y confirmar los tres efectos) antes de fijar los casos en el spec de Playwright de 6.1 —
  sirve para validar el formato exacto del mensaje interno y el efecto colateral del mensaje
  automático de `PEDIDO_NORMALIZADO` documentado en design.md.
  **Reemplazado por prueba manual del desarrollador (2026-10-01):** a pedido explícito, no se usó
  Claude in Chrome — el desarrollador ejercitó el flujo end-to-end manualmente y confirmó que
  funciona.
- [x] 6.3 Verificación manual: confirmar con el desarrollador, con captura, que tras aplicar el
  script de la tarea 1.1 la columna `PUEDE_PRESUPUESTAR` aparece en `USUARIOS` con default `0` — es
  el único punto de este change que no se puede cubrir con Playwright ni Claude in Chrome (estado de
  esquema de base, no de UI).
  **Confirmado por el desarrollador (2026-10-01):** columna aplicada y verificada en la base.
