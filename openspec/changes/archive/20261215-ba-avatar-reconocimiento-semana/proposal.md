**Tarea JKmate:** #7218 -- Avatar con foto de perfil en "Reconocimiento de la semana" (dashboardDesarrollo)

## Why

El sub-bloque "Mejor Desarrollador" de `HTMLBOX_RECONOCIMIENTO_SEMANA` (formulario
`abm/dashboardDesarrollo`) muestra siempre un círculo de iniciales sobre color de perfil, armado a
mano en `pintarReconocimientoSemana` (`eventos/170421184-FORM_SCRIPTS.js`). El resto del sistema ya
tiene una función de plantilla reutilizable (`construirAvatarUsuario`, definida en `plantilla.js`) que
muestra la foto real del usuario cuando existe y cae a un círculo de color cuando no — la usan, por
ejemplo, `dashboardTicketsInterno` (`pendientesPorResponsable`). El reconocido de la semana nunca
muestra su foto real porque ni el sub-bloque usa esa función de plantilla ni el procedure que lo
alimenta (`PROC_GET_DASH_DES_RECONOC`) devuelve la foto de perfil.

## What Changes

- `PROC_GET_DASH_DES_RECONOC` agrega dos campos de salida, mismo patrón que
  `PROC_GET_PEND_X_RESP.FOTO_USUARIO` (`VARCHAR(500)`, null si el desarrollador reconocido no tiene
  usuario asociado o no tiene foto cargada):
  - `MEJOR_DEV_FOTO_USUARIO`, resuelto desde `USUARIOS.FOTO_USUARIO` vía
    `DESARROLLADORES.COD_DESARROLLADOR = USUARIOS.COD_DESARROLLADOR`.
  - `TICKET_VIEJO_FOTO_USUARIO`, resuelto desde `USUARIOS.FOTO_USUARIO` de la misma fila `USUARIOS U`
    que ya se joinea para resolver `TICKET_VIEJO_DEV_ALIAS`/`TICKET_VIEJO_COLOR_PERFIL_JK` (sin JOIN
    nuevo).
- `pintarReconocimientoSemana` arma AMBOS avatares — "Mejor Desarrollador" y "Destrabó el más
  viejo" — con `construirAvatarUsuario(tamaño, foto || colorPerfil, alias)` en vez de los `<div>` de
  iniciales armados a mano, igual que ya hace `dashboardTicketsInterno`.
- Ampliación de alcance (reemplaza la exclusión original de este proposal): ya no queda afuera
  "Destrabó el más viejo" — ambos sub-bloques traen foto real cuando existe.
- Cuando un sub-bloque no tiene nada que mostrar en el período (`MEJOR_DEV_COD_DESARROLLADOR = -1` /
  `TICKET_VIEJO_COD_RECLAMO = -1`), `pintarReconocimientoSemana` ya no pinta ningún círculo de
  avatar (ni color de fallback) y muestra un mensaje de vacío custom: "Mejor Desarrollador" suma el
  texto que hoy ya usa "Destrabó el más viejo" para este caso ("Sin datos en el período" / "Ningún
  desarrollador con tareas cerradas esta semana."), y "Destrabó el más viejo" mantiene el suyo ("Sin
  datos en el período" / "Ningún ticket cerrado esta semana.") pero deja de mostrar el círculo "-".
- Ampliación de alcance (pedido del desarrollador durante la implementación): el texto principal y
  las iniciales del avatar de ambos sub-bloques dejan de priorizar el alias
  (`DESARROLLADORES.ALIAS`/`NOMBRE`, hoy "BAUTISTAR") y pasan a priorizar el nombre real del usuario
  asociado (`USUARIOS.NOMBRE`, ej. "Bautista Rodriguez") cuando existe, usando las mismas filas
  `USUARIOS UM`/`U` ya joineadas para la foto (sin JOIN nuevo). Sin usuario asociado, cae al criterio
  anterior (`COALESCE(DV.ALIAS, DV.NOMBRE, '')`).
- Ampliación de alcance (pedido del desarrollador durante la implementación): el avatar de ambos
  sub-bloques pasa de tamaño `1` a `2` en `construirAvatarUsuario` (más grande que los 42px
  actuales), verificado visualmente con `capturar_vista_previa_formulario` antes de confirmarlo.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_desarrollo/reconocimiento-semana`: el requirement "El sub-bloque 'Destrabó el más
  viejo' muestra avatar y alias con la misma jerarquía visual que 'Mejor Desarrollador'" se extiende
  para cubrir: (a) el avatar de ambos sub-bloques con foto de perfil real (con fallback a iniciales
  sobre color cuando no hay foto), y (b) ocultar el avatar y mostrar un mensaje de vacío custom en
  vez de iniciales/color de fallback cuando el sub-bloque no tiene ningún reconocido en el período.

## Impact

- **Código/formulario**: `JK3-ADA/Forms/170421184-dashboardDesarrollo/` — JS de
  `eventos/170421184-FORM_SCRIPTS.js` (función `pintarReconocimientoSemana`), sin cambios de
  controles/estructura (no hace falta `crear_control`/`modificar_control`: los `<div>` de iniciales
  se reemplazan por el `innerHTML` que arma `construirAvatarUsuario`, dentro de los mismos
  contenedores `#reconocimiento-mejor-dev-iniciales` / `#reconocimiento-ticket-viejo-iniciales`, y
  se ocultan por completo cuando el sub-bloque no tiene nada que mostrar).
- **Base de datos**: `CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC` agregando
  `MEJOR_DEV_FOTO_USUARIO VARCHAR(500)` y `TICKET_VIEJO_FOTO_USUARIO VARCHAR(500)` al final de
  `RETURNS` (riesgo BAJO: solo agrega campos de salida, confirmado con
  `JKMT_DONDE_SE_USA('PROC_GET_DASH_DES_RECONOC', NULL, NULL, NULL)` — el único consumidor es el
  propio `FORM_ONLOAD` de `abm/dashboardDesarrollo`). Script en
  `db-scripts/dashboardDesarrollo/pendientes/`.
- **Dependencias**: ninguna nueva — `PROC_GET_DASH_DES_RECONOC` ya está linkeado en
  `dependencias/dependencias.json` y `construirAvatarUsuario`/`plantilla.js` son globales del
  sistema (no se declaran como dependencia de formulario).
