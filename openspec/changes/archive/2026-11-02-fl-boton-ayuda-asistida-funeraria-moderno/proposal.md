**Tarea JKmate:** #6564 -- Agregar boton de Ayuda Asistida en plantilla Funeraria Moderno

## Why

La plantilla "JKMTWEB3 BS5" ya tiene un boton "Ayuda" en el header (icono `circle-question-mark`,
`onclick="ejecutarAyudaAsis()"`) ubicado junto al boton "Documentacion". La plantilla "Funeraria
Moderno" -- usada por los formularios del modulo funerario -- tiene el boton de Documentacion (change
`fl-boton-documentacion-funeraria-moderno`, archivado 2026-11-02) pero no el de Ayuda Asistida: quedo
fuera de alcance de ese change para no demorarlo.

## What Changes

- Agregar en los tres markups de header de `JK3-ADA/Plantillas/Funeraria Moderno/` (header estatico de
  `plantilla.html`, header dinamico de `configurarHeaderFormulario()` en `plantilla.js`, y menu mobile
  `#mobileMenu`) un icono/boton "Ayuda" **antes** del boton "Documentacion" existente en cada uno,
  replicando exactamente el patron visual ya resuelto para Documentacion (icono solo + tooltip en
  header estatico/mobile oscuro, icono + texto en header dinamico de fondo blanco), con la convencion
  de iconos de esta plantilla (clase `icon-<nombre-kebab>`, no `data-lucide`).
- El click llama a `ejecutarAyudaAsis()` -- misma funcion y firma que ya referencia JKMTWEB3 BS5 en su
  header (`JK3-ADA/Plantillas/JKMTWEB3 BS5/plantilla.html`, linea 77). **No se implementa esa funcion
  en este change**: el desarrollador la referencia desde otra libreria, fuera de este alcance.

## Capabilities

### New Capabilities
- `plantilla_funeraria_moderno/boton-ayuda-asistida`: acceso a la Ayuda Asistida del proceso actual
  desde el header de la plantilla Funeraria Moderno, en cualquiera de sus estados visuales.

### Modified Capabilities

(ninguna: no cambia el comportamiento de `plantilla_funeraria_moderno/boton-documentacion`, solo
convive con el boton nuevo)

## Impact

- **Codigo/plantilla afectada**:
  - `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.html` -- nuevo icono en el header estatico (junto
    al divisor + icono de Documentacion, grupo de "Botones desktop") y nueva fila en `#mobileMenu`.
  - `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.js` -- `configurarHeaderFormulario()`: nuevo boton
    en `.header-right`, antes de `.boton-documentacion`.
  - `JK3-ADA/Plantillas/Funeraria Moderno/plantilla.css` -- clases de estilo para el icono/boton nuevo,
    analogas a `.btn-icono-documentacion` / `.boton-documentacion` (mismo lenguaje visual, clase
    distinta para poder estilarlos por separado si hiciera falta).
  - Referencia, sin modificar: `JK3-ADA/Plantillas/JKMTWEB3 BS5/plantilla.html` (linea 77, precedente
    del boton "Ayuda" y de la llamada a `ejecutarAyudaAsis()`).
- **Tools MCP**: ninguna -- las plantillas no son formularios Low-Code (no tienen `form.json`
  regenerado por `crear_control`/`compilar_y_previsualizar`); el cambio es edicion directa de los tres
  archivos de la plantilla.
- **Cambios de BD**: sin cambios de esquema. No se crea ni modifica ningun objeto de base: la funcion
  `ejecutarAyudaAsis()` que dispara el boton queda fuera de este alcance (la referencia el
  desarrollador desde otra libreria).
- **Dependencias nuevas**: ninguna -- no hay `dependencias/dependencias.json` para una plantilla (ese
  mecanismo es por formulario).
- **Riesgo**: la plantilla "Funeraria Moderno" es compartida por todos los formularios del modulo
  funerario que la usan como wrapper -- cualquier error en `configurarHeaderFormulario()` o en el
  header estatico afecta a todos ellos simultaneamente. Mismo riesgo ya identificado y mitigado en
  `fl-boton-documentacion-funeraria-moderno`: validar manualmente los tres estados de header antes de
  dar por cerrado el cambio. Riesgo adicional propio de este change: `ejecutarAyudaAsis()` no existe
  todavia en ningun `plantilla.js` de este checkout (solo esta referenciada en el `onclick` de
  JKMTWEB3/JKMTWEB3 BS5) -- si la libreria externa que el desarrollador va a referenciar no esta
  disponible en tiempo de ejecucion cuando se pruebe este change, el click en el icono nuevo fallara en
  consola (`ejecutarAyudaAsis is not defined`) sin romper el resto del header.
