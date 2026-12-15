## Context

Ver `proposal.md` - Why. El control `descripcionAEA` (`TEXTAREA` nativo, `COD_TIPO_CONTROL=5`) se
renderiza en `form.html` como un `<textarea>` plano, sin `onkeydown`/atributo inline ni clase
distintiva más allá de `form-control`:

```html
<textarea name="" id="descripcionAEA" class="form-control " placeholder="" ></textarea>
```

Se revisaron los archivos propios de `misTareas` (`eventos/*.js`, `api/*.js`) buscando
`keydown`/`keypress`/`keyCode`/`which == 13` y no aparece ningún handler atado a `TEXTAREA` ni a
`.form-control` en general — los únicos `keydown` encontrados son atajos de teclado del propio IDE
(Ctrl+S/F9/Esc en `cControlesAjax.js`, `apiJKMT.js`) o de un control `SELECT AJAX` puntual
(`jkselect.js`, acotado a su propio input de búsqueda). Esto indica que la causa raíz **no está en
este formulario** sino en un punto compartido por todos los `TEXTAREA` del sistema — fuera del
checkout actual (`JK3-ADA/Forms/170421183-misTareas/`), probablemente en el runtime/framework común
que sirve todos los formularios JK3.

Como contraste, `editar-descripcion` (modal de `misTareas`) es un `<textarea>` HTML escrito a mano
dentro de un HTMLBOX (`COD_TIPO_CONTROL=29`) — no pasa por el mismo pipeline de render/inicialización
del tipo de control `TEXTAREA`, lo que explica por qué ahí Enter funciona normalmente (comportamiento
nativo del navegador, sin ninguna intervención).

## Goals / Non-Goals

**Goals:**
- Localizar el mecanismo real que intercepta Enter en los `TEXTAREA` nativos (puede no ser
  JavaScript de formulario — también puede ser un binding genérico del framework runtime, un plugin
  de terceros inicializado sobre `.form-control`, o un atributo de configuración del tipo de control
  en el esquema de controles).
  Corregirlo en ese punto único para que el fix aplique a todos los `TEXTAREA` del sistema.
- Confirmar que el valor con saltos de línea viaja intacto hasta el webservice de guardado y vuelve
  intacto al recargar.

**Non-Goals:**
- No se modifica el comportamiento de `editar-descripcion` (ya es correcto).
- No se agrega soporte de salto de línea a controles que no sean `TEXTAREA` (inputs de una sola
  línea).
- No se decide acá un rediseño del editor de descripción (ej. convertir `descripcionAEA` en un editor
  Markdown como `editar-descripcion`) — está fuera del alcance pedido en la tarea.

## Decisions

- **Dónde buscar primero**: dado que no hay handler en los archivos propios de `misTareas`, la
  investigación en `apply` debe empezar por el runtime/framework común de JK3 (fuera del checkout de
  formularios individuales) y por la config del tipo de control `TEXTAREA` en
  `skills/esquema-controles.json` / `listar_tipos_control`, antes de asumir que hay que tocar código
  de este formulario puntual.
- **Alcance de la corrección**: si el mecanismo es compartido, se corrige en ese punto único (no se
  duplica un parche por formulario) — consistente con el criterio de aceptación de la tarea ("se
  corrige ahí para que aplique a todos los textarea, no un parche puntual por pantalla").
- **Si el mecanismo resulta ser un evento de este formulario** (hipótesis descartada por la
  investigación hecha hasta ahora, pero no 100% imposible si hay algo fuera de `eventos/`/`api/`):
  se sigue el patrón estándar — evento nuevo vía `crear_evento_control`, o edición directa del `.js`
  si ya existiera uno relevante.

## Risks / Trade-offs

- [El mecanismo real está fuera del alcance de archivos visibles en este checkout (framework
  runtime no versionado en este formulario)] → la tarea de investigación debe revisar también el
  HTML/JS servido en runtime (inspección de la página real en el navegador, no solo los archivos del
  VFS), no solo los archivos de `misTareas`.
- [Corregir un mecanismo compartido puede afectar pantallas donde Enter en un `TEXTAREA` ya se usaba
  intencionalmente para otra cosa] → antes de dar el fix por terminado, confirmar (o que el
  desarrollador confirme) que ningún formulario depende hoy de que Enter en un `TEXTAREA` dispare otra
  acción distinta de insertar un salto de línea.

## Open Questions

- Ubicación exacta del mecanismo que intercepta Enter (archivo/línea) — se resuelve como primer paso
  de `apply`, no cambia el alcance ni los criterios de aceptación ya definidos.
