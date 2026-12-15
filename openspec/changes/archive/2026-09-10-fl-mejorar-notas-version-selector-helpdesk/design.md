## Context

Ver `proposal.md` - Why. El markup actual (`form.html`, ~línea 53-56) es:

```html
<div id="versionSelectorWrapper" class="mb-3" style="display:none;">
    <label for="versionSelector" class="form-label small fw-semibold text-muted mb-1">Versión</label>
    <select id="versionSelector" class="form-select form-select-sm" style="max-width: 22rem;"></select>
</div>
```

`cargarVersiones` (`eventos/1125813947-FORM_SCRIPTS.js`, línea ~322) arma el `innerHTML` de
`#versionSelector` concatenando `NOTAS_VERSION` dentro de cada `<option>`, fija
`select.value = nroVersionActual` y muestra/oculta `#versionSelectorWrapper` según la cantidad de
filas. Un listener de `change` sobre `#versionSelector` (línea ~461) empuja el nuevo `version` a la
URL y llama `initRouter()`, que termina re-disparando `cargarArticulo` → `cargarVersiones` con el
`nroVersionActual` actualizado — es decir, cambiar de versión ya re-ejecuta `cargarVersiones` de
punta a punta, sin necesitar un handler nuevo.

`escaparAtributoHtml` (línea ~80) ya escapa `&`, `"`, `<`, `>` de forma genérica — sirve tanto para
el atributo `title` como para contenido de texto insertado con `innerHTML`.

## Goals / Non-Goals

**Goals:**
- Agregar un área de texto que muestre `NOTAS_VERSION` completa de la versión seleccionada, sin
  wrap forzado por el ancho del `<select>`.
- Mantener `cargarVersiones` como único punto que puebla tanto el selector como la nueva área (no
  agregar un webservice ni un evento nuevo).

**Non-Goals:**
- No se cambia el badge "Borrador" (`renderBadgesArticulo`, línea ~385) ni su `title` con
  `NOTAS_VERSION` del artículo actual — sigue igual, es información redundante pero inofensiva con
  la nueva área (que muestra la nota de la versión seleccionada en el `<select>`, no
  necesariamente la misma fila que `renderBadgesArticulo` usa).
- No se renderiza `NOTAS_VERSION` como Markdown/HTML enriquecido (fuera de alcance según la tarea).
- No se toca `HD_GET_VERSIONES_xART` ni el contrato de `NOTAS_VERSION`.

## Decisions

**Control nuevo: `#versionNotaWrapper`, `<div>` vacío, debajo de `#versionSelectorWrapper`.**
Corrección tras inspeccionar `form.json`: `helpDesk` **no tiene árbol de controles individuales**
para este bloque — todo `#articuloView` (incluido `#versionSelectorWrapper`, `#articulo-container` y
`#articulo-badges`) es HTML literal dentro de la propiedad `TEXTO` de un único control `HTMLBOX 1`
(`CONTROL_FORM_1125891`, `COD_TIPO_CONTROL` 29). No existe ningún control con `ID` propio para esos
elementos — `crear_control` no puede insertarlo como hermano real en el HTML (crearía un control
nuevo en otro punto del árbol, no anidado dentro del `TEXTO` existente).

En su lugar, `#versionNotaWrapper` se agrega editando directamente el `TEXTO` de `CONTROL_FORM_1125891`
vía `modificar_control` — mismo mecanismo que ya usa la decisión de abajo para el CSS del control
`CSSBOX 1` (`CONTROL_FORM_1125890`). Se inserta como `<div id="versionNotaWrapper" class="mb-3"
style="display:none;"></div>` vacío, hermano de `#versionSelectorWrapper` (inmediatamente después de
su `</div>` de cierre), siguiendo el mismo patrón de wrapper oculto por defecto que éste. El contenido
interno (ícono + recuadro) se arma 100% desde JS vía `innerHTML`, igual que `#articulo-container`.
Alternativa descartada: agregar la nota como segundo `<option>` o `optgroup` — no es viable, HTML no
permite texto con wrap dentro de un `<option>`.

**Poblado: dentro de `cargarVersiones`, no en un handler nuevo.**
Tras construir `select.innerHTML` y fijar `select.value = nroVersionActual`, `cargarVersiones` busca
en el array `versiones` la fila cuyo `NRO_VERSION == nroVersionActual` y puebla
`#versionNotaWrapper` con su `NOTAS_VERSION` (escapada con `escaparAtributoHtml`), o lo oculta
(`display:none`) si esa fila no tiene nota. Como el listener de `change` de `#versionSelector` ya
dispara `initRouter()` → `cargarArticulo()` → `cargarVersiones()`, no hace falta ningún listener
nuevo: cambiar de versión siempre vuelve a ejecutar este mismo bloque.
Alternativa descartada: un listener de `change` propio que solo actualice la nota sin recargar el
artículo — se descarta porque duplicaría la lógica de búsqueda de la fila seleccionada y porque hoy
cambiar de versión ya implica recargar todo el artículo (`initRouter`), no solo la nota.

**Presentación de `#versionNotaWrapper`: recuadro informativo con ícono, mismo patrón que
`.articulo-warning`.**
El formulario ya tiene un callout visual para `[!WARNING]` en el contenido Markdown
(`crearWarningDiv`, `eventos/1125813947-FORM_SCRIPTS.js` línea ~97; CSS `.articulo-warning*` en el
control CSSBOX `CONTROL_FORM_1125890`, `form.html` línea ~510-549). `#versionNotaWrapper` reutiliza
esa misma estructura visual (ícono a la izquierda + cuerpo con título y texto) en variante "info":

```html
<div class="articulo-info-nota-version">
  <svg class="articulo-info-nota-version-icon">...</svg>
  <div class="articulo-info-nota-version-body">
    <strong class="articulo-info-nota-version-title">Nota de esta versión</strong>
    <p>...NOTAS_VERSION escapada...</p>
  </div>
</div>
```

La paleta "info" no se inventa: el formulario ya define `.alert-info` (mismo CSSBOX,
`background-color: #eff6ff; border-color: #bfdbfe; color: #1e40af;`) para otros usos — la nueva
clase reutiliza esos tres valores en vez de introducir un color nuevo.

Se arma como un único `innerHTML` dentro de `cargarVersiones` (igual que hoy), no como controles
hijos separados — evita una segunda llamada a `crear_control` para el ícono/título.
Alternativa descartada: reusar directamente la clase `.articulo-warning` cambiándole el color por
CSS inline — se descarta porque mezclaría semántica (advertencia) con presentación (info) en la
misma clase, dificultando tocar una sin afectar la otra a futuro.

**CSS nueva: agregar a `CONTROL_FORM_1125890` (CSSBOX 1), no crear un CSSBOX nuevo.** (Mismo
mecanismo — `modificar_control` sobre el `TEXTO` de un control existente — que la decisión de arriba
usa para el HTML de `#versionNotaWrapper`.)
Todo el CSS del formulario ya vive en un único control CSSBOX (`CONTROL_FORM_1125890`, título
"CSSBOX 1") dentro de `form.html`. Se le agrega el bloque `.articulo-info-nota-version*` al final de
su `TEXTO` actual vía `modificar_control`, con un comentario `/* Nota de versión seleccionada
(HelpDesk) */` como ya usa el resto del CSS para delimitar secciones. No se crea un segundo CSSBOX:
mantiene un único punto de verdad para el CSS del formulario, igual que hoy.

## Risks / Trade-offs

- [`NOTAS_VERSION` con contenido muy largo] → el DIV crece verticalmente sin límite; es el
  comportamiento buscado (legibilidad completa), pero puede desplazar el contenido del artículo más
  abajo. Aceptado: no hay criterio de aceptación que pida truncar ni scroll interno.
- [Badge "Borrador" y `#versionNotaWrapper` pueden mostrar notas de versiones distintas] → el badge
  usa `articulo.NOTAS_VERSION` (versión cargada actualmente), mientras que `#versionNotaWrapper` usa
  la nota de la fila seleccionada en `#versionSelector` — en el caso normal ambas son la misma
  versión (el `<select>` se inicializa con `nroVersionActual`), así que no diverge en el flujo
  estándar.
