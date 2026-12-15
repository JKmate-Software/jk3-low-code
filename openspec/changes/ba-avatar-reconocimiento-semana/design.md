## Context

`PROC_GET_DASH_DES_RECONOC` resuelve "Mejor Desarrollador" con un `SELECT FIRST 1` contra
`HORARIOS_DESARROLLADORES` + `LEFT JOIN DESARROLLADORES DV`, devolviendo
`MEJOR_DEV_COD_DESARROLLADOR`, `MEJOR_DEV_ALIAS`, `MEJOR_DEV_COLOR_PERFIL_JK`,
`MEJOR_DEV_CANT_TAREAS`. La tabla `DESARROLLADORES` no tiene columna de foto; la foto vive en
`USUARIOS.FOTO_USUARIO` (`BLOB`), asociada por `USUARIOS.COD_DESARROLLADOR = DESARROLLADORES.COD_DESARROLLADOR`.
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
  Desarrollador" cuando exista, sin romper a los consumidores actuales (campo nuevo al final de
  `RETURNS`).
- Que el avatar de "Mejor Desarrollador" en `pintarReconocimientoSemana` se arme con
  `construirAvatarUsuario`, igual que el resto del sistema, con fallback a color + iniciales cuando
  no hay foto.

**Non-Goals:**
- No se toca el avatar de "Destrabó el más viejo" (`TICKET_VIEJO_*`) — ver "Fuera de alcance" en
  `proposal.md`.
- No se modifica `construirAvatarUsuario`/`plantilla.js` en sí (ya funciona en otras pantallas).
- No se agrega ningún control nuevo vía `crear_control`: el contenedor de iniciales ya existe en
  `form.html`/`form.json` (`#reconocimiento-mejor-dev-iniciales`); el JS solo cambia cómo lo llena.

## Decisions

- **Nombre del campo nuevo**: `MEJOR_DEV_FOTO_USUARIO VARCHAR(500)`, agregado al final de `RETURNS`
  de `PROC_GET_DASH_DES_RECONOC` (después de `RACHA_DIAS_SIN_REAPERTURAS`, el último campo actual).
  Agregar al final evita reordenar el dataset
  que ya consume el `FORM_ONLOAD` (riesgo BAJO según `JKMT_DONDE_SE_USA`, ver proposal.md - Impact).
  Se eligió `MEJOR_DEV_FOTO_USUARIO` (no `MEJOR_DEV_FOTO_PERFIL` ni `MEJOR_DEV_FOTO`) para que el
  nombre sea consistente con la columna de origen (`USUARIOS.FOTO_USUARIO`) y con el campo homólogo
  ya existente en `PROC_GET_PEND_X_RESP.FOTO_USUARIO`.
- **Join para resolver la foto**: `DESARROLLADORES DV` no tiene FK directa a `USUARIOS`; es
  `USUARIOS.COD_DESARROLLADOR` el que apunta a `DESARROLLADORES.COD_DESARROLLADOR`. El join agregado
  es `LEFT JOIN USUARIOS UM ON UM.COD_DESARROLLADOR = DV.COD_DESARROLLADOR` (alias `UM` para no
  colisionar con el patrón `UD` usado en `PROC_GET_PEND_X_RESP`), tomando `UM.FOTO_USUARIO`. Un
  desarrollador puede no tener usuario asociado (`UM` nulo) o tener usuario sin foto
  (`UM.FOTO_USUARIO` nulo): en ambos casos `MEJOR_DEV_FOTO_USUARIO` queda `NULL`, que es exactamente
  el valor que hace caer a `construirAvatarUsuario` al color de fondo (mismo contrato que
  `FOTO_USUARIO || COLOR_PERFIL_JK` en `dashboardTicketsInterno`).
- **Frontend**: reemplazar en `pintarReconocimientoSemana` las líneas que arman
  `#reconocimiento-mejor-dev-iniciales` a mano (texto de iniciales + `background-color` +
  `!important` en color de texto) por `$("#reconocimiento-mejor-dev-iniciales").replaceWith(construirAvatarUsuario(...))`
  o el equivalente que use el mismo contenedor/tamaño que ya consume `construirAvatarUsuario` en
  `dashboardTicketsInterno` — el tasks.md de implementación debe confirmar contra `form.html` cuál es
  el contenedor real (`<div id="reconocimiento-mejor-dev-iniciales">`) antes de decidir si usa
  `.replaceWith()` o `.html()`, para no duplicar el círculo.
- **"Destrabó el más viejo" queda sin tocar**: ver Non-Goals; es una decisión de alcance explícita
  basada en la redacción singular de la tarea #7218, no una limitación técnica — extenderlo es
  simétrico (mismo patrón, join por `TICKET_VIEJO_DEV_ALIAS` ya resuelto) si se pide después.

## Risks / Trade-offs

- [`VARCHAR(500)` puede no alcanzar si `FOTO_USUARIO` alguna vez pasara a guardar una URL larga o un
  dato distinto a una ruta corta] → Mitigación: mismo límite que el precedente ya en producción
  (`PROC_GET_PEND_X_RESP`); si algún día no alcanza, es un problema preexistente del patrón, no nuevo
  de este change.
- [Firebird trunca/convierte un `BLOB` sin `SUB_TYPE TEXT` a `VARCHAR` de forma implícita; si algún
  registro de `USUARIOS.FOTO_USUARIO` contuviera binario real en vez de una ruta corta, la asignación
  podría fallar o devolver basura] → Mitigación: mismo riesgo preexistente que ya corre
  `PROC_GET_PEND_X_RESP` en producción; no se introduce un caso nuevo.
- [Reemplazar el contenedor de iniciales por el markup de `construirAvatarUsuario` podría no heredar
  exactamente el mismo tamaño/clases que el diseño actual de "Mejor Desarrollador"] → Mitigación:
  usar el mismo parámetro de tamaño (`1`) que `dashboardTicketsInterno` y comparar visualmente con
  `capturar_vista_previa_formulario` tras compilar.
