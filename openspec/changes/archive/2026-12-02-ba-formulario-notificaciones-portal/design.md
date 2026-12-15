## Context

`abm/notificaciones` es un formulario nuevo (`JK3-ADA/Forms/170771189-notificaciones`) que reusa dos
webservices que ya existen y ya sirven a la campanita de `portal_de_tickets`:

- `PROC_LIST_NOTIF_MSJ_TICKET(@P_COD_USUARIO, @P_COD_CLIENTE, @P_INCLUIR_VISTAS)` -- listado de
  notificaciones.
- `PROC_MARCAR_VISTA_NOTIF_TICKET(@P_COD_NOTIF_MENSAJE_TICKET)` -- marca UNA notificación como vista.

Ninguno de los dos agrupa del lado del servidor ni acepta más de un ID a la vez. El agrupamiento que
usa la campanita (mismo `COD_RECLAMO` + `TIPO_NOTIF` en una fila) se resuelve enteramente del lado
JS sobre el resultado plano de `PROC_LIST_NOTIF_MSJ_TICKET` -- ver `plantilla.js` de "Portal de
Tickets". Ver `proposal.md` -- Why / What Changes.

## Goals / Non-Goals

**Goals:**
- `PROC_LIST_NOTIF_MSJ_TICKET` sirve a los dos consumidores (campanita y `abm/notificaciones`) sin
  duplicar la lógica de JOIN/agrupamiento en dos SPs: un parámetro (`P_INCLUIR_VISTAS`) decide si
  trae solo pendientes (campanita, comportamiento histórico) o el historial completo con tope
  (`abm/notificaciones`).
- Resolver el agrupamiento ticket+tipo del lado cliente, con el mismo criterio que `plantilla.js` de
  "Portal de Tickets", generalizado a cualquier `TIPO_NOTIF` (la campanita solo agrupaba tipo 1).
- El nombre y color del remitente reflejan quién escribió realmente el mensaje: nombre completo (no
  alias) para usuarios internos, nombre del cliente cuando el mensaje lo escribió una cuenta de
  portal.
- Dar de alta un único stored procedure nuevo para el marcado grupal, respetando el contrato
  `RESULTADO`/`MENSAJE_ERROR`.

**Non-Goals:**
- No se implementa paginación ni filtros de fecha/tipo en la grilla -- lista el historial completo
  hasta el tope de 100.
- No se audita/loguea quién marcó como vista una notificación -- mismo nivel de trazabilidad que ya
  tenía `PROC_MARCAR_VISTA_NOTIF_TICKET`.

## Decisions

### `PROC_LIST_NOTIF_MSJ_TICKET`: parámetro `P_INCLUIR_VISTAS` + columnas ampliadas
- **`P_INCLUIR_VISTAS SMALLINT DEFAULT 0`**:
  - `= 0` (campanita, sin cambios en su JS): `WHERE N.VISTA = 0`, sin tope de filas.
  - `= 1` (`abm/notificaciones`): vistas y no vistas (sin filtro de `VISTA`), con `FIRST 100` (las
    más recientes por `FECHA_HORA`) para no colapsar la grilla con un historial sin límite.
- **El webservice en sí** (`crear_webservice_desde_procedure`/`modificar_webservice`) tiene los 3
  parámetros declarados en su SSQL (`@P_COD_USUARIO, @P_COD_CLIENTE, @P_INCLUIR_VISTAS`) -- el
  `DEFAULT` del SP no alcanza para omitir un parámetro desde la capa de webservice
  (`SELECT * FROM PROC(@A, @B, @C)` liga los 3 placeholders siempre), así que todo consumidor
  (campanita, `pruebaAdjuntos`, `abm/notificaciones`) manda los 3 valores explícitos. `P_COD_CLIENTE`
  va en `0` (no en `null`) cuando no aplica -- el binding de `WebserviceJKMT` descarta claves `null`
  del payload, lo que reproduciría el mismo error de parámetros faltantes; `0` es un sentinel seguro
  porque no existe ningún `COD_CLIENTE_DESTINO = 0` real.
- **Columnas de salida agregadas:** `VISTA SMALLINT` (0/1, para el pintado de fila),
  `TITULO_TICKET VARCHAR(200)` (`RECLAMOS.TITULO`, para la columna "Ticket"), `COLOR_REMITENTE
  VARCHAR(7)` (`USUARIOS.COLOR_PERFIL_JK`, para el avatar del detalle expandible).
- **`NOMBRE_REMITENTE` y `COLOR_REMITENTE` -- resolución por `USUARIOS.DE_CREAR`:**
  `USUARIOS.DE_CREAR = 1` identifica un usuario interno (staff); `= 0` identifica una cuenta de
  portal de cliente (mismo campo que ya usa `urlTicketNotifCampana()` en `plantilla.js` para decidir
  `detalleTicket` vs `detalleTicketInterno`). Cuando el remitente del mensaje
  (`MENSAJES_CLIENTES.COD_USUARIO`) es interno, `NOMBRE_REMITENTE`/`COLOR_REMITENTE` son su nombre
  completo y color de perfil. Cuando es una cuenta de portal, `NOMBRE_REMITENTE` es el nombre del
  CLIENTE del mensaje (`MENSAJES_CLIENTES.COD_CLIENTE -> CLIENTES.NOMBRE` -- el cliente del mensaje,
  no `USUARIOS.COD_CLIENTE`, porque una cuenta de portal puede ser compartida entre varios clientes
  en ambientes de prueba) y `COLOR_REMITENTE` queda `NULL` (sin color de perfil propio).
- **Tope de 100:** aplicado únicamente en la rama `P_INCLUIR_VISTAS = 1`.

### Nuevo SP para marcado grupal: `PROC_MARCAR_GRUPO_NOTIF_TICKET`
- **Nombre:** `PROC_MARCAR_GRUPO_NOTIF_TICKET` (30 caracteres, dentro del límite de 31 de Firebird 3;
  prefijo `PROC_MARCAR_` ya usado por el SP individual).
- **Parámetros:** `P_COD_NOTIF_MENSAJE_TICKET BLOB SUB_TYPE 1` -- lista de
  `COD_NOTIF_MENSAJE_TICKET` separados por `;` (mismo formato CSV que la convención de "llamadas en
  bloque" de `jk3-javascript-conventions`).
- **Contrato de retorno:** `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)`.
- **Alternativa descartada -- reusar `PROC_MARCAR_TODAS_NOTIF_TICKET`:** marca *todas* las
  notificaciones pendientes del usuario/cliente, sin filtrar por grupo -- no sirve para "marcar este
  grupo puntual".
- **Alternativa descartada -- loop de `PROC_MARCAR_VISTA_NOTIF_TICKET` del lado JS:** prohibido por
  la convención de llamadas en bloque; multiplica round-trips de red por cada notificación del grupo.
- Parsea el CSV token a token, valida cada uno como entero antes de usarlo; si un token no parsea o
  no corresponde a una notificación existente, el SP devuelve `RESULTADO = 0` con el detalle en
  `MENSAJE_ERROR` en vez de fallar a mitad de camino (corta en el primer token inválido, sin dejar el
  lote a medio marcar).

### Agrupamiento, texto compuesto y dropdown: resuelto en JS sobre el resultado plano
- `FORM_onLoad` arma el agrupamiento (`COD_RECLAMO` + `TIPO_NOTIF`) iterando el array que devuelve
  `PROC_LIST_NOTIF_MSJ_TICKET`, generalizando el criterio que ya usa `plantilla.js` para la
  campanita (ahí solo agrupa tipo 1; acá aplica a cualquier tipo).
- **Texto de la fila principal**, compuesto según `TIPO_NOTIF` (mismo criterio que
  `cargarListadoDropdownCampana` de la campanita): tipo 1 agrupado ("Tenés N mensajes nuevos en el
  ticket #X") o individual ("Mensaje nuevo de &lt;remitente&gt; en el ticket #X"); tipo 2 ("El
  ticket #X cambió de estado a &lt;estado&gt;"); tipo 3/4 y genéricos (descripción del catálogo con
  color verde/rojo + "en el ticket #X"). El ticket se menciona como link (subrayado, azul, abre en
  pestaña nueva) -- única mención del ticket en la fila principal.
- **Columna "Ticket":** muestra `TITULO_TICKET` (asunto), no el número -- fallback a `#<COD_RECLAMO>`
  si el título no está disponible.
- **Flechita + detalle expandible (columna 1, sin título):** visible solo en filas agrupadas (más de
  una notificación). Al togglear, rota 90° y expande/colapsa un bloque de detalle agregado dentro de
  la misma celda ancha de "Notificación" (no una ventana flotante ni la Child Row API de DataTables
  -- este formulario usa el modo scroll de DataTables para `#dataTables_scrollBody`, y la Child Row
  API queda con `display:none` en ese modo; el bloque de detalle como contenido normal dentro de la
  celda sí expande el alto real de la fila sin romper el resto de la grilla). La línea separadora
  entre el texto de la fila y el detalle es un `border-top` simple dentro de esa misma celda -- se
  intentó una versión que cruzara toda la grilla de punta a punta (margen negativo + ancho
  calculado en JS), pero `_GRID_GRID_NOTIFICACIONES` (contenedor nativo de la grilla) tiene
  `overflow:hidden` y ese truco rompía el layout completo de la tabla; se revirtió a la versión
  simple y estable, acotada al ancho de la columna.
- **Clase `tabla-notificaciones`** (en vez de `tabla-reducida`, pedido inicial del desarrollador):
  `tabla-reducida` es una clase ya existente en el sistema que oculta TANTO la fila de
  "Mostrar/Buscar" de DataTables COMO la paginación (`.dataTables_wrapper > .row:nth-child(1)` y
  `:nth-child(3)`) -- rompía el buscador nativo de la grilla. `tabla-notificaciones` es una clase
  propia de este formulario que solo oculta la fila de "Mostrar/Buscar" (`:first-child`), dejando la
  paginación visible.
- **Ítems del detalle:** avatar (iniciales + `COLOR_REMITENTE` si el remitente es un usuario interno,
  ícono genérico si no aplica el concepto de remitente -- tipos 2/3/4), texto sin mencionar el ticket
  (ya se entiende por la fila que lo contiene), fecha, botón de marcar visto individual (tilde,
  oculto -- `invisible`, no ausente -- cuando ya está vista, para no desalinear el resto del renglón
  respecto a los que sí tienen el botón). Alto fijo por ítem (44px) con `scroll-snap-align: start`;
  a partir de 6 ítems, el contenedor limita su alto a 5 ítems (menos un pequeño margen de seguridad
  para que no asome el borde del sexto por redondeo de sub-píxel) con
  `scroll-snap-type: y mandatory`, de forma que el scroll siempre encastra en un ítem completo. El
  último ítem no lleva borde inferior.
- **Columna "Visto":** un tilde (ícono, sin texto) que marca como vista toda la fila (grupo completo
  o notificación individual si no está agrupada) en una sola llamada; vacío (`invisible`) si ya está
  vista.

### Botón de la campanita
- El botón "Ver todas las notificaciones" en `plantilla.html` es `<a href="/abm/notificaciones">` --
  la ruta es fija y no depende de ningún dato en runtime, así que no hace falta JS.

## Risks / Trade-offs

- [Parsing de CSV en un SP Firebird (`P_COD_NOTIF_MENSAJE_TICKET BLOB`) agrega complejidad de
  parsing dentro del SP] → mitigado documentando el formato exacto esperado (`;` sin espacios) y
  validando cada token como entero antes de usarlo; si un token no parsea, el SP devuelve
  `RESULTADO = 0` con el detalle en `MENSAJE_ERROR` en vez de fallar a mitad de camino.
- [Agrupamiento client-side duplicado entre `plantilla.js` (campanita) y el JS de
  `abm/notificaciones`] → mitigado documentando en el código de ambos lugares que deben mantenerse
  en sync manualmente (no hay un módulo JS compartido entre plantilla y formulario en el IDE JK3).
- [`USUARIOS.COD_CLIENTE` no está poblado en cuentas de portal compartidas entre varios clientes en
  ambientes de prueba] → mitigado resolviendo el nombre del cliente vía
  `MENSAJES_CLIENTES.COD_CLIENTE` (el cliente real del mensaje puntual) en vez de
  `USUARIOS.COD_CLIENTE`, y distinguiendo remitente interno/cliente por `USUARIOS.DE_CREAR`.

## Migration Plan

No aplica -- no hay datos existentes que migrar. Los stored procedures se aplican contra la base sin
impacto en datos existentes (alta de uno nuevo, modificación retrocompatible del otro). El
formulario y el cambio en la plantilla se despliegan juntos; no hay rollback especial más allá de
revertir los scripts SQL si no se aplicó commit de datos dependientes.
