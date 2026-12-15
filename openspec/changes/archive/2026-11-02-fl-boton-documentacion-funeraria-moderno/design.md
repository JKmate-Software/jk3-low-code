## Context

La plantilla "Funeraria Moderno" (`JK3-ADA/Plantillas/Funeraria Moderno/`) tiene **tres markups de
header distintos** que coexisten segun el estado de la pagina, todos dentro del mismo
`.banner-moderno`:

1. **Header estatico** (`plantilla.html`, lineas ~17-101): logo, indicadores "PreServicios activos
   hoy" / "Servicios tomados hoy", accesos a Logistica de Traslados/Hornos, y los botones "Servicios
   de Sepelio" / "Registrar nuevo PreServicio". Los iconos usan la clase `iconoBannerFun`
   (`icon-bell`, `icon-calendar`, `icon-car`, `icon-flame`) sobre fondo oscuro. Este es el markup que
   queda activo en las rutas de `rutasSinMenu` (`initFormulario()`, linea ~1625): `funeraria_inicio`,
   `consulta_serv_sepelio`, `llamada_dat_per`, `consulta_llamadas_cc`, `llamada_art`,
   `llamada_cob_paq`, `logistica_traslado`, `logistica_hornos`, `retiro_finado`,
   `salidasFuneraria`.
2. **Header dinamico** (`configurarHeaderFormulario()`, linea ~1835): para cualquier ruta que NO esta
   en `rutasSinMenu` (se esta dentro de un servicio puntual), esta funcion hace
   `header.innerHTML = ...` y **reemplaza por completo** el contenido anterior por
   `.header-formulario-wrap > .header-left` (boton "Volver a Sepelio", titulo, badges de estado),
   con fondo blanco (`.modo-formulario`). No queda ningun resto del markup estatico.
3. **Menu mobile colapsable** (`#mobileMenu`, `plantilla.html` lineas ~71-99): markup propio e
   independiente, visible solo en viewport angosto (`d-md-none`), que repite en formato lista los
   accesos del header estatico.

La plantilla "JKMTWEB3 BS5" resuelve el mismo problema (acceso a documentacion) con un unico header
estatico y con el sistema de iconos de Lucide (`data-lucide="book-open"` + `lucide.createIcons()`).
"Funeraria Moderno" **no usa ese sistema**: `lucide.createIcons()` esta comentado tanto en
`initFormulario()` como en `configurarHeaderFormulario()`, y todos los iconos del archivo usan la
convencion de clases `icon-<nombre-lucide-kebab>`.

Ver `proposal.md` - Why/What Changes para la motivacion completa.

## Goals / Non-Goals

**Goals:**
- Que el boton de documentacion este disponible y funcional en los tres markups de header descriptos
  arriba, sin que ninguno de los tres rompa a los otros dos.
- Reusar la misma logica de validacion que `ejecutarAyudaDocumentacion()` de JKMTWEB3 BS5
  (`ArticuloDocXProceso` + los tres casos de respuesta), para que el comportamiento sea identico entre
  plantillas aunque el markup visual difiera.

**Non-Goals:**
- Unificar el sistema de iconos entre plantillas (Lucide vs. clases `icon-*`): cada plantilla sigue
  con el suyo.
- Tocar `configurarHeaderFormulario()` mas alla de agregar el slot y el icono nuevo (no se refactoriza
  su logica de badges/validacion existente).
- Resolver documentacion para procesos sin articulo de HelpDesk cargado (ya cubierto por el mensaje
  de "no disponible" propio de `ArticuloDocXProceso`).

## Decisions

### 1. Una sola funcion `ejecutarAyudaDocumentacion()`, igual nombre que en JKMTWEB3 BS5

Se crea en `plantilla.js` de Funeraria Moderno una funcion con el mismo nombre y la misma firma de
llamada (sin parametros, usa `ABMForm.COD_PROCESO_SISTEMA` del scope global) que la de JKMTWEB3 BS5,
en vez de inventar un nombre nuevo. Los tres puntos de entrada (header estatico, header dinamico,
menu mobile) llaman a esta unica funcion con `onclick="ejecutarAyudaDocumentacion()"` o un listener
equivalente -- no hay tres copias de la logica de validacion.

**Alternativa descartada**: una funcion por header. Se descarta porque tri-plicaria el manejo de
errores/mensajes sin ningun beneficio (la llamada al webservice y los tres casos de respuesta son
identicos en los tres lugares).

### 2. Icono con clase `icon-book-open-text` (convencion de esta plantilla), no `data-lucide`

Se sigue la convencion ya vigente en Funeraria Moderno (`icon-bell`, `icon-calendar`, `icon-car`,
`icon-flame`) en vez de copiar el atributo `data-lucide="book-open"` de JKMTWEB3 BS5, que depende de
`lucide.createIcons()` -- deshabilitado en esta plantilla.

**Revision tras feedback del desarrollador**: en vez de `icon-book-open` en un tag `<i>`, se usa
`icon-book-open-text` en un `<div>` (pedido explicito del desarrollador) -- consistente con otros
iconos de esta misma plantilla que tambien se resuelven sobre un `<div>` (ej. `#iconoMenuFuneraria`,
clase `icon-menu`), no sobre un `<i>`.

### 3. Header dinamico: nuevo slot `.header-right` con un boton `.boton-documentacion` (texto + icono)

`.header-formulario-wrap` ya es `display: flex; justify-content: space-between` y hoy solo tiene
`.header-left`. Se agrega un `.header-right` sin tocar el contenido ni la logica de `.header-left`
(titulo, boton volver, badges). Esto evita reordenar o envolver el markup existente: el browser ya
distribuye ambos lados con el `justify-content` actual.

**Revision tras feedback del desarrollador (1)**: la primera version usaba un icono suelto dentro de
`.header-right`, y quedaba "volando" sin contexto visual en un header con bastante espacio libre. Se
cambia a un boton `.boton-documentacion` con texto "Documentacion" + `icon-book-open-text`, con el mismo
estilo de chip que ya usa `.boton-volver` (fondo claro, borde, texto oscuro) -- consistente con que
este header ya tiene un boton con ese mismo lenguaje visual del lado izquierdo.

**Revision tras feedback del desarrollador (2)**: con el boton ya agregado, en la practica quedaba
pegado al badge de estado del servicio en vez de ir al borde derecho real de la pantalla. Causa: el
`<header>` (`.banner-moderno`) sigue siendo `display:flex` con un unico hijo despues de
`configurarHeaderFormulario()` (`.header-formulario-wrap`), y ese hijo no tenia ancho explicito --
por defecto un flex item se encoge a su contenido, asi que el `justify-content: space-between`
*interno* de `.header-formulario-wrap` no tenia margen real para separar `.header-left` de
`.header-right`. Se agrega `width: 100%` a `.header-formulario-wrap` para que ocupe todo el ancho del
header y el `space-between` empuje `.header-right` al extremo derecho real de la pantalla.

### 4. Header estatico: boton con texto en el grupo de botones de accion, no en el grupo de Logistica

El icono original se agrego dentro de `.d-flex.gap-3.border.rounded.p-1` (el grupo visual de
Logistica de Traslados/Hornos), pero Documentacion no tiene relacion con Logistica -- quedaba
mezclado con accesos que no le corresponden. Se mueve a un boton propio en el grupo de "Botones
desktop" (`plantilla.html` lineas ~50-61), despues de "Servicios de Sepelio" / "Registrar nuevo
PreServicio" -- el extremo derecho real del header, antes del toggle de menu mobile.

**Revision tras feedback del desarrollador (1)**: la primera version usaba `btn btn-outline-light`,
que en este header (junto a los CTA solidos `btn-secondary`/`btn-primary`) se veia como un tercer
boton "sin terminar" -- mismo tamano y caja que los otros dos, pero sin color.

**Revision tras feedback del desarrollador (2, version final)**: el desarrollador trajo un mockup
("Opcion 2: solo icono + divisor") y pidio ese patron en vez de un boton con texto: una linea
divisoria vertical despues de "Registrar nuevo PreServicio", y despues un boton cuadrado solo con el
icono (`icon-book-open-text`, sin texto) y tooltip nativo (`title="Documentacion"`) al pasar el mouse. Se
implementa con dos clases nuevas:
- `.divisor-header-funeraria`: linea vertical de 1px, semitransparente sobre el fondo oscuro.
- `.btn-icono-documentacion`: boton cuadrado (2.5rem x 2.5rem) con borde sutil, sin fondo, que se
  resalta levemente en `:hover` -- mismo lenguaje visual que el mockup, sin agregar texto.

Se descarta el texto "Documentacion" que se habia agregado en la Decision inicial: el divisor + icono
+ tooltip ya comunica la funcion sin ocupar el espacio de un boton con label, y es el patron que pidio
el desarrollador al ver el resultado real en pantalla.

En el menu mobile colapsable se mantiene como fila icono + texto (ver Decision 5): ahi no hace falta
el estilo de boton porque ya es una lista vertical de accesos, no una fila de botones de accion.

### 5. Menu mobile: fila nueva junto a Traslados/Hornos

Se agrega la fila de Documentacion en `#mobileMenu` siguiendo el mismo patron que las filas de
Traslados/Hornos existentes (icono + texto, mismo `role="button"`), en vez de meterla dentro de los
botones "Servicios de Sepelio"/"Registrar nuevo PreServicio" (que son acciones de navegacion, no
accesos utilitarios).

## Risks / Trade-offs

- [El header dinamico se regenera por `innerHTML`, no por manipulacion incremental del DOM] → el
  icono de documentacion debe ir **dentro del template literal** de `configurarHeaderFormulario()`;
  si a futuro alguien agrega una cuarta forma de armar el header sin pasar por esa funcion, el icono
  quedaria afuera otra vez. Mitigacion: dejarlo documentado en el `Purpose` de la spec para que
  cualquier cambio futuro al header lo tenga en cuenta.
- [Plantilla compartida por todos los formularios funerarios que la usan] → un error de sintaxis en
  el template literal de `configurarHeaderFormulario()` rompe el header de todos ellos. Mitigacion:
  probar manualmente los tres estados (rutasSinMenu, dentro de un servicio, mobile) antes de dar la
  tarea por terminada, como ya pide `proposal.md` - Impact.
- [`ABMForm.COD_PROCESO_SISTEMA` no esta verificado en runtime dentro del flujo de
  `configurarHeaderFormulario()`] → si por algun motivo no estuviera disponible en ese momento
  especifico (aunque si lo esta en el resto de la pagina, por compartir el mismo documento con
  `[HTML_FORM]`), `ejecutarAyudaDocumentacion()` fallaria silenciosamente al armar el parametro.
  Mitigacion: validarlo explicitamente al implementar (`tasks.md`) con una prueba manual dentro de un
  servicio real antes de cerrar la tarea.
