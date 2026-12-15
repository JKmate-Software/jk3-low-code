## Context

`PROC_GET_DASH_DES_RECONOC` resuelve "Mejor Desarrollador" con un `SELECT FIRST 1` contra
`HORARIOS_DESARROLLADORES` + `LEFT JOIN DESARROLLADORES DV`, devolviendo
`MEJOR_DEV_COD_DESARROLLADOR`, `MEJOR_DEV_ALIAS`, `MEJOR_DEV_COLOR_PERFIL_JK`,
`MEJOR_DEV_CANT_TAREAS`. La tabla `DESARROLLADORES` no tiene columna de foto; la foto vive en
`USUARIOS.FOTO_USUARIO` (`BLOB`), asociada por `USUARIOS.COD_DESARROLLADOR = DESARROLLADORES.COD_DESARROLLADOR`.

"Destrabó el más viejo" resuelve su desarrollador en un segundo bloque, vía
`MENSAJES_CLIENTES MC JOIN USUARIOS U ON U.COD_USUARIO = MC.COD_USUARIO JOIN DESARROLLADORES DV ON
DV.COD_DESARROLLADOR = U.COD_DESARROLLADOR`, hoy trayendo solo `TICKET_VIEJO_DEV_ALIAS` y
`TICKET_VIEJO_COLOR_PERFIL_JK`. Ese `U` ya es la fila `USUARIOS` correcta — a diferencia de "Mejor
Desarrollador", acá no hace falta ningún JOIN nuevo para llegar a `U.FOTO_USUARIO`.
El patrón de traer esa foto como `VARCHAR(500)` ya existe en `PROC_GET_PEND_X_RESP`
(`dashboardTicketsInterno`): `UD.FOTO_USUARIO` se asigna directo a un parámetro `VARCHAR(500)` de
salida (la columna, pese a declararse `BLOB` sin `SUB_TYPE`, guarda en la práctica una ruta/URL corta,
no la imagen binaria).

En el frontend, `construirAvatarUsuario(tamaño, fotoOColor, nombre)` (definida en `plantilla.js`,
cargada globalmente por la plataforma) ya es la función de plantilla para avatares: recibe la foto si
existe o un color hex si no, más el nombre para las iniciales de fallback, y devuelve el markup HTML
del círculo de avatar. La usa, por ejemplo, `pendientesPorResponsable` en
`dashboardTicketsInterno` (`eventos/170421174-FORM_SCRIPTS.js:131`):
`construirAvatarUsuario(1, item.FOTO_USUARIO || item.COLOR_PERFIL_JK, item.RESPONSABLE)`.

Ver `proposal.md` - Why/What Changes para la motivación completa.

## Goals / Non-Goals

**Goals:**
- Que `PROC_GET_DASH_DES_RECONOC` devuelva la foto de perfil del desarrollador de "Mejor
  Desarrollador" y del de "Destrabó el más viejo" cuando exista, sin romper a los consumidores
  actuales (campos nuevos al final de `RETURNS`).
- Que el avatar de ambos sub-bloques en `pintarReconocimientoSemana` se arme con
  `construirAvatarUsuario`, igual que el resto del sistema, con fallback a color + iniciales cuando
  no hay foto.
- Que ningún sub-bloque muestre círculo de avatar (ni siquiera el de color de fallback) cuando no
  tiene ningún reconocido en el período, mostrando en su lugar un mensaje de vacío custom.

**Non-Goals:**
- No se modifica `construirAvatarUsuario`/`plantilla.js` en sí (ya funciona en otras pantallas).
- No se agrega ningún control nuevo vía `crear_control`: los contenedores de iniciales ya existen en
  `form.html`/`form.json` (`#reconocimiento-mejor-dev-iniciales`,
  `#reconocimiento-ticket-viejo-iniciales`); el JS solo cambia cómo los llena u oculta.
- No se toca el caso de "ticket viejo existe pero no se pudo resolver su desarrollador"
  (`TICKET_VIEJO_DEV_ALIAS` vacío con `TICKET_VIEJO_COD_RECLAMO` válido): sigue mostrando el
  fallback de iniciales "?" ya existente — no es el caso de "no hay nada", hay ticket, solo no hay
  desarrollador asociado.

## Decisions

- **Nombres de los campos nuevos**: `MEJOR_DEV_FOTO_USUARIO VARCHAR(500)` y
  `TICKET_VIEJO_FOTO_USUARIO VARCHAR(500)`, agregados al final de `RETURNS` de
  `PROC_GET_DASH_DES_RECONOC` (después de `RACHA_DIAS_SIN_REAPERTURAS`, el último campo actual).
  Agregar al final evita reordenar el dataset que ya consume el `FORM_ONLOAD` (riesgo BAJO según
  `JKMT_DONDE_SE_USA`, ver proposal.md - Impact). Se eligieron estos nombres (no `*_FOTO_PERFIL` ni
  `*_FOTO`) para que sean consistentes con la columna de origen (`USUARIOS.FOTO_USUARIO`) y con el
  campo homólogo ya existente en `PROC_GET_PEND_X_RESP.FOTO_USUARIO`.
- **Join para resolver la foto de "Mejor Desarrollador"**: `DESARROLLADORES DV` no tiene FK directa
  a `USUARIOS`; es `USUARIOS.COD_DESARROLLADOR` el que apunta a `DESARROLLADORES.COD_DESARROLLADOR`.
  El join agregado es `LEFT JOIN USUARIOS UM ON UM.COD_DESARROLLADOR = DV.COD_DESARROLLADOR` (alias
  `UM` para no colisionar con el patrón `UD` usado en `PROC_GET_PEND_X_RESP`), tomando
  `UM.FOTO_USUARIO`. Un desarrollador puede no tener usuario asociado (`UM` nulo) o tener usuario sin
  foto (`UM.FOTO_USUARIO` nulo): en ambos casos `MEJOR_DEV_FOTO_USUARIO` queda `NULL`, que es
  exactamente el valor que hace caer a `construirAvatarUsuario` al color de fondo (mismo contrato que
  `FOTO_USUARIO || COLOR_PERFIL_JK` en `dashboardTicketsInterno`).
- **Foto de "Destrabó el más viejo" sin join nuevo**: el bloque que resuelve
  `TICKET_VIEJO_DEV_ALIAS`/`TICKET_VIEJO_COLOR_PERFIL_JK` ya hace
  `MENSAJES_CLIENTES MC JOIN USUARIOS U ON U.COD_USUARIO = MC.COD_USUARIO JOIN DESARROLLADORES DV ON
  DV.COD_DESARROLLADOR = U.COD_DESARROLLADOR`; alcanza con sumar `U.FOTO_USUARIO` a ese mismo
  `SELECT ... INTO`. Cuando `TICKET_VIEJO_COD_RECLAMO = -1` (rama `ELSE` del procedure) o cuando no
  se resuelve desarrollador para el ticket, `TICKET_VIEJO_FOTO_USUARIO` queda `NULL` igual que
  `TICKET_VIEJO_COLOR_PERFIL_JK`.
- **Frontend — ambos avatares con `construirAvatarUsuario`**: reemplazar en
  `pintarReconocimientoSemana` las líneas que arman `#reconocimiento-mejor-dev-iniciales` y
  `#reconocimiento-ticket-viejo-iniciales` a mano (texto de iniciales + `background-color` +
  `!important` en color de texto) por `.replaceWith(construirAvatarUsuario(...))` o el equivalente
  que use el mismo contenedor/tamaño que ya consume `construirAvatarUsuario` en
  `dashboardTicketsInterno` — la task de implementación debe confirmar contra `form.html` cuál es el
  contenedor real de cada uno antes de decidir si usa `.replaceWith()` o `.html()`, para no duplicar
  el círculo.
- **Ocultar avatar cuando no hay nada**: en vez de pintar el círculo con el color de fallback
  `#3B82F6` cuando `MEJOR_DEV_COD_DESARROLLADOR = -1` / `TICKET_VIEJO_COD_RECLAMO = -1`,
  `pintarReconocimientoSemana` oculta el contenedor del avatar (`.hide()` o clase `d-none`) para ese
  sub-bloque, dejando solo el mensaje de vacío. Se eligió ocultar el contenedor en vez de no invocar
  `construirAvatarUsuario`, para no depender de que esa función de plantilla soporte "sin nombre ni
  color" como caso válido.
- **Mensaje de vacío de "Mejor Desarrollador"**: reutiliza el mismo texto y jerarquía que ya existe
  para "Destrabó el más viejo" en este caso ("Sin datos en el período" en el título principal,
  "Ningún desarrollador con tareas cerradas esta semana." en el detalle), para que ambos sub-bloques
  se lean consistentes cuando están vacíos.
- **Nombre real en vez de alias (ampliación post-implementación)**: `DESARROLLADORES.ALIAS` puede
  venir `NULL` (caso confirmado: `COD_DESARROLLADOR = 170421` tiene `ALIAS` nulo y `NOMBRE =
  'BAUTISTAR'`, un valor tipo usuario, no un nombre real), mientras que el nombre real vive en
  `USUARIOS.NOMBRE` (`'Bautista Rodriguez'` para ese mismo desarrollador). Las filas `USUARIOS UM`
  (Mejor Desarrollador) y `USUARIOS U` (Destrabó el más viejo) ya están joineadas por el cambio de
  foto de este mismo change, así que alcanza con sumar `UM.NOMBRE`/`U.NOMBRE` a los `SELECT` ya
  existentes, sin JOIN nuevo. Se mantiene el **nombre de campo** `MEJOR_DEV_ALIAS`/
  `TICKET_VIEJO_DEV_ALIAS` sin cambios (evita romper el único consumidor, `FORM_ONLOAD` de este mismo
  formulario, ya confirmado de riesgo BAJO en proposal.md - Impact) pero se cambia su **resolución**:
  `COALESCE(UM.NOMBRE, DV.ALIAS, DV.NOMBRE, '')` para "Mejor Desarrollador" y `COALESCE(U.NOMBRE,
  DV.ALIAS, DV.NOMBRE, '')` para "Destrabó el más viejo" — prioriza el nombre real del usuario
  asociado y solo cae al criterio anterior (alias de desarrollador) cuando no hay usuario asociado.
  Esto también cambia, en el frontend, el texto principal visible (`#reconocimiento-mejor-dev-nombre`
  / `#reconocimiento-ticket-viejo-titulo`) y las iniciales que arma `construirAvatarUsuario`, porque
  ambos ya consumen ese mismo campo sin tocar `pintarReconocimientoSemana` de nuevo salvo el nombre
  del parámetro recibido.
- **Avatar más grande (ampliación post-implementación)**: cambiar el primer parámetro de
  `construirAvatarUsuario` de `1` a `2` en ambos sub-bloques (`dashboardTicketsInterno` solo usa `1`,
  no hay otro precedente en este repo para `2`) y confirmar visualmente con
  `capturar_vista_previa_formulario` que el tamaño resultante no rompe el layout de
  `HTMLBOX_RECONOCIMIENTO_SEMANA` (mismo riesgo ya señalado en Risks/Trade-offs para el tamaño `1`,
  ahora aplicado a `2`).

## Risks / Trade-offs

- [`VARCHAR(500)` puede no alcanzar si `FOTO_USUARIO` alguna vez pasara a guardar una URL larga o un
  dato distinto a una ruta corta] → Mitigación: mismo límite que el precedente ya en producción
  (`PROC_GET_PEND_X_RESP`); si algún día no alcanza, es un problema preexistente del patrón, no nuevo
  de este change.
- [Firebird trunca/convierte un `BLOB` sin `SUB_TYPE TEXT` a `VARCHAR` de forma implícita; si algún
  registro de `USUARIOS.FOTO_USUARIO` contuviera binario real en vez de una ruta corta, la asignación
  podría fallar o devolver basura] → Mitigación: mismo riesgo preexistente que ya corre
  `PROC_GET_PEND_X_RESP` en producción; no se introduce un caso nuevo (aplica igual a los dos campos
  nuevos).
- [Reemplazar los contenedores de iniciales por el markup de `construirAvatarUsuario` podría no
  heredar exactamente el mismo tamaño/clases que el diseño actual] → Mitigación: usar el mismo
  parámetro de tamaño (`1`) que `dashboardTicketsInterno` y comparar visualmente con
  `capturar_vista_previa_formulario` tras compilar, para los dos sub-bloques.
- [Ocultar el contenedor del avatar en el caso "vacío" podría dejar un hueco o descuadrar el layout
  de `HTMLBOX_RECONOCIMIENTO_SEMANA` si el CSS actual asume que el círculo siempre está presente] →
  Mitigación: verificar visualmente con `capturar_vista_previa_formulario` el caso vacío de cada
  sub-bloque, no solo el caso con datos (task de Verificación).
