**Tarea JKmate:** #6555 -- Agregar boton de documentacion en plantilla Funeraria Moderno

## Why

La plantilla "JKMTWEB3 BS5" ya permite que el usuario abra, con un click, la documentacion de
HelpDesk del proceso que esta usando (icono "Documentacion" en el header, funcion
`ejecutarAyudaDocumentacion()`). La plantilla "Funeraria Moderno" -- usada por los formularios del
modulo funerario -- no tiene ese acceso: hoy el usuario no tiene forma de llegar a la documentacion
de un proceso funerario sin salir del sistema y buscarla a mano.

## What Changes

- Agregar en `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.js` una funcion equivalente a
  `ejecutarAyudaDocumentacion()` (JKMTWEB3 BS5) que valide con `ArticuloDocXProceso` si el proceso
  actual tiene documentacion y, si la tiene, la abra en una pestana nueva de HelpDesk.
- Agregar un icono/boton "Documentacion" que dispare esa funcion, replicado en **los tres markups de
  header** que coexisten en esta plantilla (ver Impact): el header estatico de
  `plantilla.html` (rutas de `rutasSinMenu`), el header dinamico generado por
  `configurarHeaderFormulario()` (dentro de un servicio puntual), y el menu mobile colapsable
  (`#mobileMenu`).
- Agregar en `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.css` una variante de estilo para el
  icono en el header de `configurarHeaderFormulario()` (fondo blanco), ya que la clase existente
  `iconoBannerFun` esta pensada para el header oscuro y no es legible sobre fondo blanco.

## Capabilities

### New Capabilities
- `plantilla_funeraria_moderno/boton-documentacion`: acceso a la documentacion del proceso actual
  desde el header de la plantilla Funeraria Moderno, en cualquiera de sus estados visuales.

### Modified Capabilities

(ninguna: no existe spec previa para esta plantilla en `openspec/specs/`)

## Impact

- **Codigo/plantilla afectada**:
  - `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.js` -- nueva funcion de documentacion; el header
    dinamico lo genera `configurarHeaderFormulario()` (linea ~1835), que hoy arma
    `.header-formulario-wrap` solo con `.header-left` -- hay que sumar un slot a la derecha.
  - `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.html` -- nuevo icono junto a los indicadores del
    header (fondo oscuro) y en el menu mobile colapsable.
  - `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.css` -- variante de color/estilo del icono para
    fondo blanco (`.modo-formulario`).
  - Referencia, sin modificar: `JK3-ADA/Plantillas/JKMTWEB3 BS5/plantilla.js` (lineas ~323-339) y
    `plantilla.html` (lineas ~80-82).
- **Tools MCP**: ninguna -- las plantillas no son formularios Low-Code (no tienen `form.json`
  regenerado por `crear_control`/`compilar_y_previsualizar`); el cambio es edicion directa de los
  tres archivos de la plantilla.
- **Cambios de BD**: sin cambios de esquema. Se reutiliza el webservice externo
  `ArticuloDocXProceso` (`WebserviceJKMT.FuncionExterna`) ya existente y usado por JKMTWEB3 BS5.
- **Dependencias nuevas**: ninguna -- no hay `dependencias/dependencias.json` para una plantilla (ese
  mecanismo es por formulario); `ArticuloDocXProceso` ya esta operativo para JKMTWEB3 BS5.
- **Riesgo**: la plantilla "Funeraria Moderno" es compartida por todos los formularios del modulo
  funerario que la usan como wrapper -- cualquier error en `configurarHeaderFormulario()` o en el
  header estatico afecta a todos ellos simultaneamente. Validar manualmente los tres estados de
  header (rutasSinMenu, dentro de un servicio, menu mobile) antes de dar por cerrado el cambio.
