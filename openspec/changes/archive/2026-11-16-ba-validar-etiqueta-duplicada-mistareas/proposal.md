**Tarea JKmate:** #6795 — Validar nombre de etiqueta duplicado y deshabilitar botón al crear etiqueta (misTareas)

## Why

Hoy `crearEtiquetaPersonal()` en `abm/misTareas` no valida que el nombre de etiqueta ya exista, y el
botón "Crear etiqueta" (`BTN_CREAR_ETIQUETA_CLICK`) queda habilitado durante toda la llamada
asincrónica al webservice de alta. Esto permite crear etiquetas duplicadas por nombre y, con doble
click, disparar dos altas antes de que la primera responda.

## What Changes

- El procedure `PROC_INS_ETIQUETA_TAREAS` rechaza el alta si ya existe una etiqueta con el mismo
  nombre de forma global, sin importar qué usuario la creó, devolviendo `RESULTADO = 0` y
  `MENSAJE_ERROR` descriptivo (contrato ya vigente en el procedure).
- `crearEtiquetaPersonal()` muestra ese error de duplicado con `BSNotify` (tipo error) en vez de
  `BSAlert`.
- `BTN_CREAR_ETIQUETA_CLICK` se deshabilita inmediatamente al click y se rehabilita al recibir la
  respuesta del webservice (éxito o error), evitando doble submit.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/etiquetas-personales-usuario`: el requirement "Validación de nombre obligatorio al
  crear" se amplía para cubrir también la validación de nombre duplicado a nivel global (sin
  importar qué usuario la creó; rechazo por el procedure, notificación vía `BSNotify`, y
  deshabilitación del botón "Crear etiqueta" durante la llamada asincrónica para evitar doble
  submit).

## Impact

- **Código/formulario afectado**: `abm/misTareas` (170421183) — función `crearEtiquetaPersonal()`
  en `170421183-FORM_SCRIPTS.js`; control `BTN_CREAR_ETIQUETA_CLICK` (170772678).
- **Tools MCP**: ninguna tool de estructura (`crear_control`/`modificar_control`) — el código de
  `crearEtiquetaPersonal()` es un evento ya existente, se edita directo el `.js` en `eventos/`
  siguiendo el protocolo de compilación (`compilar_y_previsualizar` tras el cambio).
- **Cambios de BD**: modificación de `PROC_INS_ETIQUETA_TAREAS` (agrega validación de duplicado) —
  el script de `ALTER PROCEDURE` se escribe en `db-scripts/misTareas/pendientes/` y se ejecuta solo
  tras confirmación explícita del desarrollador.
- **Dependencias nuevas**: ninguna — `PROC_INS_ETIQUETA_TAREAS` ya está declarado en
  `dependencias/dependencias.json` del formulario.
- **Consumidores de `PROC_INS_ETIQUETA_TAREAS`** (según `JKMT_DONDE_SE_USA`): único consumidor es
  `abm/misTareas` (función `FORM_SCRIPTS`, el mismo formulario ya alcanzado por este change) —
  riesgo MEDIO (cambia solo lógica interna del procedure, misma firma de entrada/salida; no se
  agrega, quita ni renombra parámetro ni campo de resultado).
