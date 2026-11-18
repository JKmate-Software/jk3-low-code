**Tarea JKmate:** #6833 -- Ignorar "pageerror: google is not defined" en los tests de Playwright

# Proposal

## Why

El ritual smoke de Playwright cuenta como falla cualquier `pageerror`, sin el filtro de ruido que ya
se aplica a los `console.error`. La excepción `google is not defined` sale de la plataforma (el
helper de mapas `api/cMapJKMT.js` hace `new google.maps.Geocoder()` y el script de Google Maps no se
carga en el entorno de prueba), no del formulario bajo prueba, y deja tests en rojo sin un motivo
real.

## What Changes

- Se agrega a `playwright/helpers/smoke.js` una constante de ruido para el mensaje exacto
  `google is not defined`, en el mismo estilo que `RUIDO_CARGA_DE_RECURSO` y
  `RUIDO_AVISO_VERSION_CKEDITOR` (con comentario de por qué se ignora y de dónde sale).
- `observarErrores` pasa el mensaje de cada `pageerror` por el mismo filtro de ruido que hoy usa
  para `console.error` (`esErrorDeJavaScript`). Cualquier otro `pageerror`, incluido cualquier otro
  `ReferenceError`, se sigue reportando como falla.
- Se revisa `playwright/specs/saldos_favor_clientes.spec.js`, que registra sus propios `pageerror`;
  solo los usa para enriquecer el mensaje cuando no hay descarga, así que no cambia (ver design.md).
- La spec `testing/smoke-multientorno` pasa a enumerar los ruidos de plataforma que no cuentan como
  error de JavaScript: el aviso de versión de CKEditor (ya implementado, sin reflejo en la spec) y
  `google is not defined`.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `testing/smoke-multientorno`: el requirement "El ritual smoke es portable entre bases" define qué
  mensajes de plataforma no cuentan como error de JavaScript; se suma `google is not defined` como
  `pageerror` ignorado y se documenta el aviso de versión de CKEditor.

## Impact

- **Código afectado**: `playwright/helpers/smoke.js` (`observarErrores`, `esErrorDeJavaScript`,
  nueva constante de ruido). Lo usan `playwright/specs/_smoke.spec.js` y los specs puntuales que
  llaman a `smokeFormulario`/`observarErrores`. `playwright/specs/saldos_favor_clientes.spec.js`
  revisado, sin cambios.
- **Tools MCP**: ninguna. No se toca ningún formulario JK3.
- **Base de datos**: sin cambios de esquema ni de datos.
- **dependencias.json**: sin dependencias nuevas.
- **Riesgo**: un formulario que de verdad dependa de Google Maps y falle por eso deja de detectarse
  en el smoke. Se acepta: en el entorno de prueba ese script nunca carga, así que hoy tampoco es una
  señal útil.
