## Context

Ver `proposal.md` - Why/What Changes para la motivacion completa. Resumen tecnico necesario para las
decisiones de abajo:

La plantilla "Funeraria Moderno" (`JK3-ADA/Plantillas/Funeraria Moderno/`) ya tiene, desde el change
`fl-boton-documentacion-funeraria-moderno` (archivado), un boton de Documentacion replicado en sus tres
markups de header (estatico, dinamico via `configurarHeaderFormulario()`, y menu mobile), con sus
propias clases (`.btn-icono-documentacion`, `.boton-documentacion`, `.divisor-header-funeraria`) y la
convencion de iconos de esta plantilla (`icon-<nombre-lucide-kebab>` sobre un `<div>`, no
`data-lucide` + `lucide.createIcons()`, que esta deshabilitado aqui).

La plantilla "JKMTWEB3 BS5" tiene un boton "Ayuda" ya en produccion
(`JK3-ADA/Plantillas/JKMTWEB3 BS5/plantilla.html`, linea 76-78) inmediatamente antes del boton
"Documentacion", con icono `data-lucide="circle-question-mark"` y `onclick="ejecutarAyudaAsis()"`.
Esa funcion **no esta definida en ningun `plantilla.js` de este checkout** (ni en JKMTWEB3 BS5 ni en
JKMTWEB3) -- confirmado por busqueda en `JK3-ADA/Plantillas/`. El desarrollador confirmo
explicitamente que la va a referenciar desde otra libreria, fuera del alcance de este change: esta
capability solo agrega el punto de entrada (markup + `onclick`), replicando el mismo patron de
Documentacion.

## Goals / Non-Goals

**Goals:**
- Que el boton/icono "Ayuda" este disponible en los tres markups de header de Funeraria Moderno, en el
  mismo orden que ya tiene JKMTWEB3 BS5 (Ayuda antes de Documentacion), sin romper el boton de
  Documentacion ya existente ni ningun otro elemento del header.
- Reusar exactamente el mismo patron visual/estructural ya resuelto para Documentacion (mismo tipo de
  elemento HTML, misma logica de posicionamiento) para que ambos iconos convivan consistentemente.

**Non-Goals:**
- Implementar `ejecutarAyudaAsis()`: queda fuera de este change, la referencia el desarrollador desde
  otra libreria (confirmado explicitamente).
- Cualquier cambio al boton/funcion de Documentacion ya implementado.
- Resolver el mecanismo de backend de la Ayuda Asistida (tabla `AYUDAS_ASISTIDAS_JK3`, procedures
  `PROC_GET_AYUDAS_ASIS`/`PROC_GET_DET_AYUDAS_ASIS`): no aplica a este change, la funcion que los usara
  es responsabilidad de la libreria externa mencionada arriba.

## Decisions

### 1. Mismo patron que Documentacion: una sola funcion externa, tres puntos de entrada

Los tres puntos de entrada (header estatico, header dinamico, menu mobile) llaman todos a
`ejecutarAyudaAsis()` con `onclick="ejecutarAyudaAsis()"` (o listener equivalente), sin logica propia
en el markup -- igual que `ejecutarAyudaDocumentacion()`. No hay convencion documentada en
`jk3-javascript-conventions` sobre dejar un `onclick` apuntando a una funcion no definida todavia en
el `plantilla.js` del checkout; se sigue el precedente ya en produccion de JKMTWEB3 BS5 (mismo caso:
`ejecutarAyudaAsis()` referenciada ahi tampoco esta definida en ese `plantilla.js`).

**Alternativa descartada**: agregar un stub/placeholder de `ejecutarAyudaAsis()` en `plantilla.js` de
Funeraria Moderno para evitar el error de consola `ejecutarAyudaAsis is not defined` mientras la
libreria externa no este cargada. Se descarta porque el desarrollador va a reemplazar esa referencia
por su cuenta y un stub silencioso podria enmascarar que la libreria externa no se cargo en un entorno
puntual.

### 2. Icono con clase `icon-circle-question-mark`, mismo markup que el icono de Documentacion

Se sigue la misma convencion ya aplicada a `icon-book-open-text` (Decision 2 de
`fl-boton-documentacion-funeraria-moderno`): se traduce el `data-lucide="circle-question-mark"` de
JKMTWEB3 BS5 a la clase `icon-circle-question-mark` sobre un `<div>` (no un `<i>`), consistente con el
resto de iconos de esta plantilla.

### 3. Clases CSS nuevas y especificas (`.btn-icono-ayuda-asis`, `.boton-ayuda-asis`), no reuso de las de Documentacion

`jk3-javascript-conventions` no fija una convencion de naming CSS para este caso. Se decide **no**
reusar literalmente `.btn-icono-documentacion`/`.boton-documentacion` para el icono nuevo (aunque el
estilo visual sea identico) sino declarar clases paralelas (`.btn-icono-ayuda-asis` para el header
estatico/mobile, `.boton-ayuda-asis` para el header dinamico), reglas CSS identicas a las de
Documentacion. Mismo criterio de naming ya usado en esta plantilla: `<tipo-de-elemento>-<concepto>`,
sufijo `ayuda-asis` (no `ayuda-asistida`) para que coincida exactamente con el nombre de la funcion
`ejecutarAyudaAsis()` y sea facil de ubicar por grep.

**Alternativa descartada**: reusar las clases de Documentacion para ambos iconos (`class="btn-icono-documentacion btn-icono-ayuda-asis"` o directamente sin clase nueva). Se descarta porque
acoplaria el estilo de ambos botones -- un ajuste visual futuro a Documentacion (como los tres ya
ocurridos en su change) modificaria sin querer tambien el de Ayuda.

### 4. Posicion: inmediatamente antes de Documentacion, mismo grupo/divisor

En los tres estados, el icono/boton "Ayuda" se agrega **antes** del de Documentacion, dentro del mismo
grupo visual ya existente (mismo `.divisor-header-funeraria` en el header estatico, mismo
`.header-right` en el header dinamico, misma lista en `#mobileMenu`) -- no se crea un grupo ni un
divisor nuevo. Replica el orden ya establecido en JKMTWEB3 BS5 (Ayuda, luego Documentacion).

## Risks / Trade-offs

- [`ejecutarAyudaAsis()` no existe todavia en ningun `plantilla.js` de este checkout] → hasta que el
  desarrollador agregue la libreria externa que la define, el click en el icono nuevo va a fallar en
  consola (`ejecutarAyudaAsis is not defined`) sin romper el resto del header. Mitigacion: dejarlo
  explicito en el resumen de la tarea y en la verificacion manual (`tasks.md`), para que no se
  confunda con una regresion del change.
- [Mismos riesgos ya identificados en `fl-boton-documentacion-funeraria-moderno`] → la plantilla es
  compartida por todos los formularios funerarios que la usan; el header dinamico se regenera por
  `innerHTML`. Mitigacion: la misma -- probar manualmente los tres estados antes de cerrar la tarea.
