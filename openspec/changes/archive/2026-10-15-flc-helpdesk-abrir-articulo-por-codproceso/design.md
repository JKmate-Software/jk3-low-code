## Context

El router del portal `helpDesk` (`initRouter`, `eventos/1125813947-FORM_SCRIPTS.js`) solo conoce tres
vistas (`home`, `categoria`, `articulo`), cada una respaldada por un contenedor fijo del `form.html`
(`homeView`, `categoriaView`, `articuloView`) — contenedores que **no se pueden agregar ni modificar
a mano**, son estructura del formulario regenerada por `compilar_y_previsualizar` a partir de
`form.json` (ver `CLAUDE.md` raíz, "Protocolo obligatorio de compilación"). `categoriaView` ya incluye
dentro suyo un bloque `#articulosList` que `cargarArticulosDeCategoria` usa para listar artículos como
tarjetas (`.articulo-item`), con o sin subcategorías visibles — es el mismo patrón visual que pide el
proposal para el caso de múltiples artículos. Ver proposal.md - Why / What Changes.

## Goals / Non-Goals

**Goals:**
- Resolver `codProcesoSistema` sin agregar controles/contenedores nuevos al formulario (evitar tocar
  `form.json`/`form.html` por una tool MCP de estructura cuando ya existe un contenedor reutilizable).
- Mantener el mecanismo de navegación existente (`construirUrl`/`initRouter`/`popstate`) sin romper
  los casos `home`/`categoria`/`articulo` ya cubiertos por `help_desk/articulo-markdown-versionado`.

**Non-Goals:**
- No se agrega un nuevo valor de `view` con su propio contenedor dedicado — el listado de N artículos
  reutiliza `categoriaView`.
- No se corrige el fallback de audiencia/versión de `HD_GET_ARTICULO_xSLUG` (ya marcado fuera de
  alcance en `help_desk/articulo-markdown-versionado`).

## Decisions

**1. Interceptar `codProcesoSistema` antes del `switch` de `view`, no como un valor nuevo de `view`.**
`initRouter` SHALL leer `codProcesoSistema` de la querystring al principio de la función y, si está
presente, saltar directo a una función `resolverPorProceso(codProcesoSistema)` en vez de entrar al
`switch(view)` existente. Alternativa descartada: agregar `case 'proceso'` — se descartó porque
combinar `view=proceso&codProcesoSistema=X` es redundante (el único dato relevante es el código de
proceso) y porque un caller externo arma menos parámetros con un único query param.

**2. Caso de un solo artículo: redirigir con `history.replaceState` a `articulo` y reusar
`cargarArticulo`.** En vez de duplicar la lógica de pintado de `articuloView`, `resolverPorProceso`
SHALL llamar `window.history.replaceState({}, '', construirUrl('articulo', { slug }))` (reemplaza la
URL en el historial, no agrega una entrada nueva) y después invocar directamente `cargarArticulo(slug)`
+ mostrar `articuloView`. Trade-off aceptado: si el usuario presiona "atrás", vuelve a la página
anterior a la navegación por proceso, no a una "vista intermedia" por proceso — no existe tal vista
intermedia en este caso, así que es el comportamiento esperado.

**3. Caso de N artículos: reusar `categoriaView` con un título genérico, sin tocar la URL.**
`resolverPorProceso` SHALL mostrar `categoriaView`, ocultar `subcategoriasList` (no hay subcategorías
en este contexto), fijar `catTitle` a un texto genérico ("Artículos relacionados") y volcar los N
artículos en `articulosList` con el mismo markup `.articulo-item` que ya usa
`cargarArticulosDeCategoria`. No se actualiza la URL visible a una forma canónica porque no hay
`view` dedicado que la represente (ver Decisión 1); `codProcesoSistema` queda en la querystring tal
cual se recibió.

**4. Caso de 0 artículos: reusar `categoriaView` con mensaje de estado vacío en `articulosList`,
mismo elemento `.alert.alert-info` que ya usa `cargarArticulosDeCategoria` cuando una categoría no
tiene artículos.**

**5. Exposición del procedure: `crear_webservice_desde_procedure` sobre `HD_GET_ARTICULOS_XPROCESO`.**
Es idempotente y linkea al formulario en la misma llamada (ver skill `jk3-javascript-conventions`) —
no hace falta un paso separado de `linkear_webservice_formulario`.

## Risks / Trade-offs

- [Reusar `categoriaView` para el listado por proceso puede confundir visualmente si en el futuro se
  navega `atrás`/`adelante` entre un listado por categoría real y uno por proceso, ambos con el mismo
  contenedor] → Mitigación: el título (`catTitle`) y el breadcrumb (`catBreadcrumb`, que
  `resolverPorProceso` SHALL limpiar o fijar a solo "Inicio") distinguen el origen; no se persigue
  bookmarkability byte-exacta de esta vista intermedia porque no la pide ningún criterio de
  aceptación.
- [`HD_GET_ARTICULOS_XPROCESO` ya filtra por `ESTADO = 'Publicado'` en la subconsulta de versión —
  confirmado con `extract_ddl`] → sin mitigación necesaria, ya es el comportamiento esperado (mismo
  criterio de visibilidad que el resto del portal).
