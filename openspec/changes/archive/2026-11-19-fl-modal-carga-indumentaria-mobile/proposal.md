**Tarea JKmate:** #6851 -- Modal para carga de indumentaria en observacionesRetiroExtinto (mobile)

## Why

La mayoria de los usuarios de `observacionesRetiroExtinto` son personas mayores que abren el
formulario desde el celular. La carga de indumentaria hoy se hace editando una fila inline dentro
de la grilla `INDUMENTARIAS`, con varias columnas angostas una al lado de la otra: en pantalla de
celular obliga a scroll horizontal y es dificil de usar para ese perfil de usuario. Hace falta un
flujo de alta pensado para mobile.

## What Changes

- Se agrega un boton "Agregar indumentaria" en el panel `PANEL_INDUMENTARIA` que abre un control
  `MODAL` (tipo nativo JK3, `COD_TIPO_CONTROL` 33) con los campos de alta: busqueda de articulo
  (reutiliza el browser `BrowserIndumentariaFormIndumentaria` ya usado hoy por
  `CONTROL_GRID_11258300_2`), Cant. Recibida, Entregado por y Observacion.
- Un boton "Agregar" dentro de la modal valida los datos, agrega la fila a la grilla `INDUMENTARIAS`
  (misma funcion `FuncionesGrillas.agregarFilaInline` que usa hoy `agregarFilaIndumentaria()`) y
  cierra la modal.
- **BREAKING (UX):** se elimina la edicion inline de fila en la grilla `INDUMENTARIAS` -- el boton
  `BTN_AGREGAR_INDUMENTARIA` actual (que hoy agrega una fila editable vacia) se reemplaza por el
  boton que abre la modal. A partir de este cambio, el unico camino para cargar un item de
  indumentaria (en cualquier dispositivo) es la modal; la grilla pasa a ser de solo
  lectura/listado de lo ya cargado (conserva la columna Eliminar).
- El guardado final (`BTN_GUARDAR_INDUMENTARIA` / `guardarIndumentaria()`) no cambia.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `observaciones_retiro_extinto/registro-indumentaria-retiro`: el requirement "Alta de indumentaria
  recibida" cambia el mecanismo de carga -- de edicion inline en la grilla a un flujo de modal
  (boton "Agregar indumentaria" -> modal con busqueda de articulo + cantidad + entregado por +
  observacion -> boton "Agregar" dentro de la modal). Los requirements de edicion/baja antes de
  guardar y de consulta de lo ya registrado no cambian en su comportamiento observable.

## Impact

- **Formulario:** `JK3-ADA/Forms/1125813958-observacionesRetiroExtinto/` (observacionesRetiroExtinto,
  codProceso 1125813958).
- **Controles afectados (tools MCP):**
  - Nuevo control `MODAL` (y sus controles hijos: buscador de articulo, Cant. Recibida, Entregado
    por, Observacion, boton "Agregar" interno) via `crear_control`.
  - Nuevo boton "Agregar indumentaria" que dispara la apertura de la modal via `crear_control` +
    `crear_evento_control`.
  - `BTN_AGREGAR_INDUMENTARIA` (11258301): se reemplaza su evento actual
    (`agregarFilaIndumentaria()`, que agregaba fila inline) o se elimina el control si la modal lo
    reemplaza visualmente -- a definir en `design.md`.
  - Columna `CONTROL_GRID_11258300_2` (DESCRIPCION, con su `CLICKBUSCAR` actual) y las columnas
    editables de la grilla `INDUMENTARIAS` (11258300) dejan de ser editables inline -- a ajustar con
    `modificar_columna_grilla`.
- **Eventos JS:** `eventos/1125813958-FORM_SCRIPTS.js` (nuevas funciones de apertura/confirmacion de
  la modal, reutilizando `FuncionesGrillas.agregarFilaInline` y `BrowsersJKMT.Iniciar`), nuevo
  `eventos/1125813958-<cod>-BTN_AGREGAR_INDUMENTARIA_CLICK.js` (o el que corresponda al boton nuevo).
- **Base de datos:** sin cambios de esquema -- no se tocan `SERVICIOS_SEPELIOS_INDUMENTA` ni los
  webservices `grabarDevolSemiFormIndum`/`grabarServSepIndumentaria`/`getProximoCodGenerador`.
- **Dependencias:** no se agregan webservices/browsers nuevos -- se reutiliza
  `BrowserIndumentariaFormIndumentaria`, ya linkeado (ver `dependencias/dependencias.json` del
  formulario).
- **Playwright:** sin spec puntual nuevo -- el formulario ya esta cubierto por el smoke generico
  (`playwright/specs/_smoke.spec.js` via `playwright/formularios.json`); evaluar si el flujo de
  modal requiere un paso previo (abrir la modal) que el generico no pueda inferir.
