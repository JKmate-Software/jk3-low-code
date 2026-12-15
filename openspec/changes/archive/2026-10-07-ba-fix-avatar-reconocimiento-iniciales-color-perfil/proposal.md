**Tarea JKmate:** #6170 -- Avatar de reconocimiento semanal en dashboardDesarrollo: 2 iniciales y color de perfil real

## Why

En el bloque "Reconocimiento de la semana" de `abm/dashboardDesarrollo`, los avatares circulares de
"Mejor Desarrollador" y "Destrabó el más viejo" muestran una sola inicial sobre un color de fondo fijo
(`#F1F5F9`), en vez de replicar el patrón ya establecido en el resto del sistema (`usuarios/color-perfil-fijo-usuario`):
2 iniciales y el `COLOR_PERFIL_JK` real del desarrollador. Esto rompe la consistencia visual con
`abm/misTareas`, donde el mismo desarrollador ya se ve con su color propio.

## What Changes

- `obtenerIniciales()` en `eventos/170421184-FORM_SCRIPTS.js` pasa a devolver 2 caracteres también
  cuando el alias es una sola palabra (primeros 2 caracteres), igual que `getIniciales` de
  `abm/misTareas`.
- `pintarReconocimientoSemana()` setea el `background-color` de `#reconocimiento-mejor-dev-iniciales`
  y `#reconocimiento-ticket-viejo-iniciales` con el `COLOR_PERFIL_JK` real del desarrollador
  correspondiente (fallback `#3B82F6` si viene nulo), en vez del `#F1F5F9` hardcodeado en `form.html`.
- `PROC_GET_DASH_DES_RECONOC` agrega dos columnas al `RETURNS`: `MEJOR_DEV_COLOR_PERFIL_JK` y
  `TICKET_VIEJO_DEV_COLOR_PERFIL_JK`, pobladas desde `DESARROLLADORES.COLOR_PERFIL_JK` en los mismos
  `SELECT` que ya traen `ALIAS`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_desarrollo/reconocimiento-semana`: el requirement "El sub-bloque 'Destrabó el más viejo'
  muestra avatar y alias con la misma jerarquía visual que 'Mejor Desarrollador'" se extiende para
  exigir 2 iniciales (no 1) en ambos avatares y background-color con el `COLOR_PERFIL_JK` real del
  desarrollador (no un gris fijo).
- `usuarios/color-perfil-fijo-usuario`: el requirement "Propagación del color en los puntos de
  identificación de usuario" agrega un 7mo punto de UI a su lista: los avatares del bloque
  "Reconocimiento de la semana" de `abm/dashboardDesarrollo`.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_SCRIPTS.js`
  (funciones `obtenerIniciales` y `pintarReconocimientoSemana`, edición directa del evento existente).
- **Tools MCP para el cambio estructural**: ninguna -- no se agrega/mueve/elimina ningún control ni
  columna de grilla; solo se edita el `.js` del evento ya existente. Después de editarlo, corresponde
  `compilar_y_previsualizar` y revisar `form.html` con lectura fresca.
- **Cambios de BD**: sí -- `PROC_GET_DASH_DES_RECONOC` agrega las columnas `MEJOR_DEV_COLOR_PERFIL_JK`
  y `TICKET_VIEJO_DEV_COLOR_PERFIL_JK` al `RETURNS`. El script va en
  `db-scripts/dashboardDesarrollo/pendientes/` para confirmación explícita del desarrollador antes de
  aplicarse (ver `db-scripts/README.md`).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna -- el webservice
  `PROC_GET_DASH_DES_RECONOC` ya está linkeado al formulario; solo cambian las columnas que expone,
  debería levantarlas automáticamente al regenerarse contra el proc actualizado (verificar tras
  aplicar el SP).
- **Consumidores existentes de `PROC_GET_DASH_DES_RECONOC`** (`JKMT_DONDE_SE_USA`, riesgo BAJO --
  solo se agregan columnas de resultado, ninguna se quita/renombra/cambia de tipo): el único consumidor
  encontrado es `abm/dashboardDesarrollo` (`FORM_ONLOAD`), el mismo formulario y evento que este change
  ya modifica -- no aparecen otros formularios, browsers ni reportes afectados. `JKMT_DONDE_SE_USA`
  también listó `PROC_GET_DASH_DES_RECONOC_NUM`/`_TXT` como webservices separados usados en el mismo
  `FORM_onLoad`, pero no exponen datos del bloque de reconocimiento -- son otros webservices del mismo
  dashboard, no consumidores del proc que este change modifica.
