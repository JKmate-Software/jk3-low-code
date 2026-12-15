## Context

Ver `proposal.md` — Why. Puntos de partida técnicos relevantes para el "cómo":

- El esqueleto HTML completo del portal (`#homeView`, `#categoriaView`, `#articuloView`,
  `#articulo-container`, breadcrumbs, el `<script>` CDN de `edjsHTML`, el CSS `.edjs-*`) vive dentro
  de un único control HTMLBOX (`CONTROL_FORM_1125891`, "HTMLBOX 1", `COD_TIPO_CONTROL: 29`) del
  formulario `helpDesk`. `form.json`/`form.html` son de solo lectura — todo cambio a ese markup pasa
  por `modificar_control`.
- La lógica de negocio del portal vive en el evento ya existente
  `eventos/1125813947-FORM_SCRIPTS.js`, editable directo como archivo (regla del proyecto: eventos
  existentes se tocan por archivo, no hace falta `crear_evento_formulario`).
- `HD_GET_ARTICULO_xSLUG` y `HD_GET_ARTICULOS_REL_xCOD` ya se usan en el código actual pero no
  figuran en `dependencias/dependencias.json` de `helpDesk` — dependencia faltante detectada, a
  confirmar/linkear con el usuario antes de sumar `HD_GET_VERSIONES_xART`.
- En `articulosHelpdesk`, el editor de contenido (`EditorJS` + `CustomImageTool`) vive en el evento
  ya existente `eventos/1125813945-FORM_SCRIPTS.js`; el control de estado y el contenedor del editor
  visual son controles JK3 a eliminar vía `eliminar_control`.
- El esquema de BD (`ARTICULOS_HELPDESK_VERSIONES`, procedures `HD_*`) ya fue entregado por una tarea
  previa y se asume desplegado en la base de trabajo — no forma parte de este change.

## Goals / Non-Goals

**Goals:**
- Renderizar Markdown en el portal sin romper el TOC, breadcrumbs, buscador (Fuse.js) ni
  relacionados/FAQ existentes.
- Agregar selección de versión sin introducir un mecanismo de routing/estado paralelo al que ya
  existe (`initRouter`/`pushState`/`construirUrl`).
- Dejar el ABM `articulosHelpdesk` coherente con el nuevo header de `ARTICULOS_HELPDESK` (sin
  `CONTENIDO`/`ESTADO`), sin dejar controles ni JS muerto apuntando a columnas que ya no existen.

**Non-Goals:**
- No se construye ninguna pantalla de gestión de versiones (listar, editar, publicar) — publicar
  sigue siendo correr `HD_PUBLICAR_VERSION` a mano, ya decidido en la tarea de origen.
- No se toca `catArticulosHelpdesk`.
- No se despliega ni valida el esquema SQL (`ARTICULOS_HELPDESK_VERSIONES`/procedures `HD_*`) — se
  asume ya aplicado.
- No se corrige ningún otro uso de `alert`/`$.ajax` directo en el sistema fuera de
  `CustomImageTool` (se retira porque se elimina esa clase entera, no como limpieza general).

## Decisions

### El combo de versiones se agrega dentro del HTMLBOX existente, no como control JK3 nativo
Todo el portal ya se puebla 100% a mano vía `.innerHTML` desde `FORM_SCRIPTS.js`, sin ningún control
de datos JK3 nativo involucrado en la vista de artículo. Un `SELECT` nativo se ataría al modelo de
binding de datasets/browsers del low-code, que no aplica acá (las opciones se arman dinámicamente
según la respuesta de `HD_GET_VERSIONES_xART`, no desde un dataset fijo). Agregar
`<select id="versionSelector">` al markup del HTMLBOX (una edición puntual vía `modificar_control`)
y poblarlo/controlarlo desde `FORM_SCRIPTS.js` sigue el patrón ya establecido en el resto del portal.
**Alternativa descartada**: crear un control `SELECT` JK3 aparte, posicionado sobre `#articuloView`
— se descartó por pelear contra el binding nativo sin beneficio real, y por la complejidad extra de
posicionar un control JK3 dentro de una zona que hoy es HTML libre.

### `CustomImageTool` se elimina entera, no se corrige su `alert`/`$.ajax`
Esa clase es la herramienta de imágenes de Editor.js, que se retira por completo en este change (el
contenido pasa a ser Markdown, sin editor visual de bloques). Verificado que no se usa en ningún otro
lugar del formulario (`Grep` sobre `articulosHelpdesk` no encuentra otro uso). Corregir el
`alert()`/`$.ajax` sería trabajo sobre código que va a desaparecer igual.
**Alternativa descartada**: arreglar el diálogo nativo y el `$.ajax` antes de borrar la clase — se
descartó por ser esfuerzo sobre código muerto en el mismo change.

### Renderer de Markdown: confirmar antes de sumar una librería nueva
El plan de origen sugiere `marked` por CDN como opción más simple. Antes de implementar, la tarea de
aplicación debe confirmar si el sistema ya usa alguna librería de Markdown en otro formulario/portal
(evitar sumar una segunda dependencia para lo mismo). Si no hay ninguna, usar `marked`.
**Alternativa considerada**: `markdown-it` (más extensible vía plugins) — se prefiere `marked` por
simplicidad salvo que la tarea de aplicación encuentre una razón concreta para necesitar plugins.

## Risks / Trade-offs

- **[Riesgo]** El HTMLBOX es un solo bloque de texto grande; una edición manual mal armada del
  `<script>` CDN o del `<select>` puede romper todo el portal de una sola vez (no hay aislamiento por
  control). → **Mitigación**: seguir el protocolo de compilación del formulario
  (`compilar_y_previsualizar` + relectura fresca de `form.html`) después de cada cambio al HTMLBOX,
  y revisar visualmente con `capturar_vista_previa_formulario` antes de dar por terminada la tarea.
- **[Riesgo]** `HD_GET_ARTICULO_xSLUG`/`HD_GET_ARTICULOS_REL_xCOD` no están declaradas en
  `dependencias/dependencias.json` de `helpDesk` — si se ignora, la dependencia nueva
  (`HD_GET_VERSIONES_xART`) se linkearía sin dejar registro de las que ya faltan. → **Mitigación**:
  mostrarle al usuario la tabla de dependencias faltantes detectadas y pedir confirmación antes de
  linkear, como indica `skills/detectar_dependencias_faltantes.md`.
- **[Riesgo]** El esquema SQL se asume ya desplegado en la base de trabajo; si no lo está al momento
  de aplicar este change, el portal queda roto en producción (llamadas a procedures/columnas
  inexistentes). → **Mitigación**: la tarea de aplicación debe verificar contra la base real
  (`search_objects`/`extract_ddl` sobre `ARTICULOS_HELPDESK_VERSIONES` y `HD_GET_VERSIONES_xART`)
  antes de compilar, no asumirlo ciegamente.

## Migration Plan

No aplica migración de datos ni rollback especial — es un cambio de UI/lógica de presentación sobre
un esquema de BD ya migrado por una tarea previa. El único paso secuencial obligatorio es: primero
confirmar que el esquema SQL está desplegado en la base contra la que se implementa, recién después
tocar los formularios (si se compila `helpDesk` contra columnas/procedures inexistentes, el portal
queda roto hasta revertir).
