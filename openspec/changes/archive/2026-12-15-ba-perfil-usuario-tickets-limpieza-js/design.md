## Context

Los 7 archivos de evento del formulario `perfil_usuario_tickets` (170771190) no comparten módulo
ni bundler: cada uno se evalúa en el navegador como un `<script>` separado, en el orden en que JK3
los inyecta (`FORM_SCRIPTS` antes que `FORM_onLoad`, que a su vez corre antes que cualquier click
del usuario). La única forma de que `PERFIL_FOTO_CLICK.js` (por ejemplo) pueda invocar una función
definida en `FORM_SCRIPTS.js` es que esa función quede accesible en un ámbito visible desde
cualquier script posterior — hoy eso se logra colgándola de `window`. Ver proposal.md - Why.

Además de las 17 funciones y el estado `window.perfilFotoEstado` ya detectados en la tarea,
`window.perfilUsuarioActual` (estado mutable, fila del perfil cargado) también está colgado de
`window` en el mismo archivo y debe migrar junto con el resto.

## Goals / Non-Goals

**Goals:**
- Un único punto de colisión posible en el scope global (un solo nombre), en vez de 18.
- Los demás eventos del formulario siguen invocando las mismas funciones sin cambiar su
  comportamiento.
- Revisar `document.getElementById`/`querySelector` del archivo contra la convención JK3 ("DOM
  exclusivamente con jQuery") y corregir lo que no tenga una razón técnica real para quedar así.

**Non-Goals:**
- No se cambia el algoritmo de recorte/zoom/arrastre del canvas ni el mecanismo de subida de
  archivo.
- No se reemplaza el uso de la API nativa de Canvas (`getContext`, `drawImage`, `clearRect`) ni de
  `FileReader`/`Image`/`event.target.files`: son APIs sin equivalente en jQuery, necesarias para
  manipular píxeles — jQuery solo puede reemplazar la *búsqueda* del elemento, no estas llamadas.

## Decisions

### Namespace único `PerfilUsuarioTickets` en vez de 18 propiedades de `window`

`FORM_SCRIPTS.js` declara `window.PerfilUsuarioTickets = { fotoEstado: {...}, perfilUsuarioActual:
null, repintarAvatar: function () {...}, ... }` (un solo objeto, con las mismas funciones que hoy
son `window.perfilFoto*`/`window.cargarPerfilUsuarioActual`/`window.perfilRepintarAvatar`/
`window.subirArchivoBase64AServidor`, más el estado `fotoEstado` y `perfilUsuarioActual`). Las
funciones internas que ya se llaman entre sí (ej. `perfilFotoRepintar` llama a
`perfilFotoDibujarEn`) pasan a invocarse como `PerfilUsuarioTickets.perfilFotoDibujarEn(ctx)`.

Los demás eventos (`FORM_ONLOAD.js`, los `*_CLICK`/`*_CHANGE`) cambian sus llamadas de
`perfilFotoAbrirModal()` a `PerfilUsuarioTickets.perfilFotoAbrirModal()` (y así con cada función
usada).

**Alternativas consideradas:**
- *IIFE con closure por archivo*: no sirve — cada archivo de evento es un `<script>` independiente
  sin módulo compartido; un closure en `FORM_SCRIPTS.js` no sería visible desde
  `PERFIL_FOTO_CLICK.js` sin volver a pasar por algún objeto compartido (sea `window` u otro).
- *Dejar cada función suelta en `window` pero renombrada con prefijo*: no reduce el riesgo real de
  colisión (sigue siendo 18 nombres en `window`), solo lo maquilla.
- *Un namespace por archivo de evento*: over-engineering para este caso — todas las funciones
  pertenecen al mismo flujo (edición de foto de perfil) y conviene un único punto de entrada.

### `document.getElementById` → `$('#ID')[0]` donde solo se usa para ubicar el elemento

Las 6 ocurrencias de `document.getElementById('PERFIL_FOTO_CANVAS')` (y la única de
`document.getElementById('PERFIL_FOTO_INPUT')` ya cubierta por jQuery en otro punto del mismo
archivo) sirven únicamente para llegar al elemento y después llamar `.getContext('2d')` o leer
`.width`/`.height` — se reemplazan por `$('#PERFIL_FOTO_CANVAS')[0]`, que cumple la convención de
"DOM exclusivamente con jQuery" para la búsqueda sin perder acceso al elemento nativo que exige la
API de Canvas. `document.createElement('canvas')` (canvas temporal off-screen en
`perfilFotoConfirmarYGuardar`) se deja como está: no hay un elemento real en el DOM que buscar, y
`$('<canvas>')[0]` no aporta nada sobre `document.createElement('canvas')` para un nodo que nunca
se inserta en la página.

## Risks / Trade-offs

- [Riesgo] Olvidar actualizar alguna llamada cruzada (`FORM_onLoad.js` referencia 6 funciones, cada
  `*_CLICK`/`*_CHANGE` una) y dejar una función colgante sin su `PerfilUsuarioTickets.` → Mitigación:
  grep de `window.perfil` y `window.cargarPerfilUsuarioActual`/`window.subirArchivoBase64AServidor`
  sobre los 7 archivos antes de compilar, para confirmar que no quede ninguna referencia vieja.
- [Riesgo] El flujo de foto de perfil es solo visible para `_usuario.ES_ADMIN === 1`
  (`FORM_ONLOAD.js`) — un error de scope ahí no se detecta navegando como usuario no-admin.
  Mitigación: verificar manualmente el flujo completo (abrir modal, elegir imagen, zoom/arrastre,
  confirmar, dejar sin foto) con un usuario admin en la vista previa, no solo compilar sin errores.

## Migration Plan

Edición directa de los 7 `.js` existentes (regla de "Escritura sobre el VFS" de `CLAUDE.md` — son
eventos ya existentes, no hace falta `crear_evento_*`), en este orden: `FORM_SCRIPTS.js` primero
(declara el namespace), después los 6 archivos que lo consumen. Al final, `compilar_y_previsualizar`
y una lectura fresca de `form.html`/`form.json` solo para confirmar que no quedó ninguna referencia
rota (no hay cambio de estructura, así que `form.json` no debería variar). Sin rollback de BD: no
hay cambios de esquema.
