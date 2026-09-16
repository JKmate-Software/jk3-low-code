## Why

En `abm/ingreso_reclamo`, cuando una subcategoría de reclamo tiene `MACRO_FORMULARIO` configurado,
`mostrarOpcionesCatMensaje` dispara `FRAMEFORMGEN_cargarItemsFormulario` y muestra `#info_reclamos`
con los campos dinámicos de esa categoría, pero sin mover el scroll del usuario. En mobile, donde ya
se venía navegando categorías más abajo en la página, esos campos quedan fuera de la vista visible y
el usuario no se entera de que hay algo nuevo para completar.

## What Changes

- En `mostrarOpcionesCatMensaje` (`eventos/1002011566-FORM_SCRIPTS.js`), después de mostrar
  `#info_reclamos` con los campos generados por `FRAMEFORMGEN_cargarItemsFormulario`, agregar un
  desplazamiento suave (`scrollIntoView({behavior: 'smooth', block: 'start'})`) hacia el inicio de
  ese contenedor.
- El desplazamiento se aplica **solo en mobile** (breakpoint responsive existente del formulario, no
  user-agent) — en desktop el comportamiento actual ya es aceptable y no se toca.
- El scroll se dispara una vez que los campos dinámicos ya están insertados en el DOM (no
  inmediatamente al hacer `.show()`), para no calcular la posición sobre un contenedor todavía
  vacío o más chico de lo que va a quedar tras cargar los campos.

## Capabilities

### New Capabilities
- `ingreso_reclamo/scroll-campos-formulario-dinamico`: al mostrarse los campos dinámicos de una
  subcategoría (`MACRO_FORMULARIO`), la vista se desplaza automáticamente hacia el inicio de esos
  campos en mobile.

### Modified Capabilities
(ninguna — no cambia el comportamiento de ninguna capability existente de `ingreso_reclamo`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011566-ingreso_reclamo/eventos/1002011566-FORM_SCRIPTS.js`,
  función `mostrarOpcionesCatMensaje` (evento ya existente — se edita el `.js` directamente, sin tools MCP).
- **Tools MCP**: ninguna — no se crean/modifican controles, columnas ni eventos nuevos; es una
  edición de código de un evento ya existente.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna (`FRAMEFORMGEN_*`, `WebserviceJKMT` y el resto de las librerías
  cliente usadas ya están disponibles globalmente; no hay webservice/browser/reporte nuevo que
  declarar en `dependencias/dependencias.json`).
