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

- `PROC_GET_DASH_DES_RECONOC` agrega un campo de salida `MEJOR_DEV_FOTO_USUARIO` (mismo patrón que
  `PROC_GET_PEND_X_RESP.FOTO_USUARIO`: `VARCHAR(500)`, resuelto desde `USUARIOS.FOTO_USUARIO` vía
  `DESARROLLADORES.COD_DESARROLLADOR = USUARIOS.COD_DESARROLLADOR`), null si el desarrollador
  reconocido no tiene usuario asociado o no tiene foto cargada.
- `pintarReconocimientoSemana` arma el avatar de "Mejor Desarrollador" con
  `construirAvatarUsuario(tamaño, datos.MEJOR_DEV_FOTO_USUARIO || datos.MEJOR_DEV_COLOR_PERFIL_JK, datos.MEJOR_DEV_ALIAS)`
  en vez del `<div>` de iniciales armado a mano, igual que ya hace `dashboardTicketsInterno`.
- Fuera de alcance (ver Impact): el sub-bloque "Destrabó el más viejo" (`TICKET_VIEJO_*`) sigue
  mostrando iniciales sobre color, sin foto — la tarea #7218 habla en singular de "el reconocido de
  la semana" / "el procedure que trae los datos del reconocido de la semana", que es
  `MEJOR_DEV_*`, no `TICKET_VIEJO_*`. Si el desarrollador quiere extenderlo también a ese
  sub-bloque, es un ajuste de alcance a confirmar antes de implementar.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_desarrollo/reconocimiento-semana`: el requirement "El sub-bloque 'Destrabó el más
  viejo' muestra avatar y alias con la misma jerarquía visual que 'Mejor Desarrollador'" se extiende
  para cubrir el avatar de "Mejor Desarrollador" con foto de perfil real (con fallback a iniciales
  sobre color cuando no hay foto).

## Impact

- **Código/formulario**: `JK3-ADA/Forms/170421184-dashboardDesarrollo/` — JS de
  `eventos/170421184-FORM_SCRIPTS.js` (función `pintarReconocimientoSemana`), sin cambios de
  controles/estructura (no hace falta `crear_control`/`modificar_control`: el `<div>` de iniciales se
  reemplaza por el `innerHTML` que arma `construirAvatarUsuario`, dentro del mismo contenedor
  `#reconocimiento-mejor-dev-iniciales` o el que exponga esa función de plantilla).
- **Base de datos**: `CREATE OR ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC` agregando
  `MEJOR_DEV_FOTO_USUARIO VARCHAR(500)` al final de `RETURNS` (riesgo BAJO: solo agrega un campo de
  salida, confirmado con `JKMT_DONDE_SE_USA('PROC_GET_DASH_DES_RECONOC', NULL, NULL, NULL)` — el
  único consumidor es el propio `FORM_ONLOAD` de `abm/dashboardDesarrollo`). Script en
  `db-scripts/dashboardDesarrollo/pendientes/`.
- **Dependencias**: ninguna nueva — `PROC_GET_DASH_DES_RECONOC` ya está linkeado en
  `dependencias/dependencias.json` y `construirAvatarUsuario`/`plantilla.js` son globales del
  sistema (no se declaran como dependencia de formulario).
