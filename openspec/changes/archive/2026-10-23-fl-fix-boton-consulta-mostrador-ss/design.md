## Context

Diagnóstico de la tarea #6446 sobre `llamada_dat_per` (100384994): el botón "Consulta Mostrador Serv.
Soc." no responde. Tres hallazgos de código, independientes entre sí:

1. `form.html`/`form.json`, `div.consultaMostrador`: `class="d-none consultaMostrador""` — comilla
   doble sobrante antes del `>`. Navegadores modernos lo toleran (crean un atributo booleano extra con
   nombre `"`), por lo que esto solo no explica el fallo de click, pero sigue siendo HTML inválido.
2. `eventos/100384994-10038899-DDLTIPSER_ONSELECTITEM.js:29`: el `div.consultaMostrador` solo pierde
   `d-none` cuando `ES_PREVISION == 1`. Comportamiento intencional, confirmado por código — no es un
   bug, ver proposal.md.
3. `eventos/100384994-FORM_SCRIPTS.js`, función `consultaMostrador(e)`: arma
   `/abm/ConsultaMostradorServiciosSociales?modoabm=1&codCliente=<COD_CLIENTE_SS>` y lo asigna directo
   al `src` del iframe. La función hermana `consultaCliente(e)` (botón "Consulta de Cliente", que sí
   funciona) en cambio llama `WebserviceJKMT.Sesion.guardar("NRO_DOC", nro_Documento, callback)` y
   recién en el callback setea el `src`. Hay precedente documentado en este proyecto (ver
   `playwright/` specs de sesión) de formularios JK3 que leen un valor vía
   `WebserviceJKMT.Sesion.obtener` del lado servidor y lo ignoran si llega por querystring en la URL
   de navegación.

El formulario destino `/abm/ConsultaMostradorServiciosSociales` **no está montado en este checkout**
(esquema de checkout por desarrollador, ver `CLAUDE.md`), así que no se pudo leer su `onLoad`/
`FORM_ONLOAD.js` para confirmar si lee `codCliente` de sesión o de querystring.

## Goals / Non-Goals

**Goals:**
- Dejar el botón funcionando para el caso visible (tipo de servicio Previsión).
- Corregir el HTML inválido del div, con independencia de la causa real del fallo de click.

**Non-Goals:**
- No se cambia la condición de visibilidad (`ES_PREVISION == 1`): es comportamiento intencional.
- No se modifica el formulario destino `/abm/ConsultaMostradorServiciosSociales` (fuera de este
  checkout, y fuera del alcance de la tarea #6446).

## Decisions

- **Verificar antes de tocar `consultaMostrador(e)`**: en vez de asumir la hipótesis de sesión y
  reescribir la función a ciegas, la primera task de implementación es confirmar con el desarrollador
  (o inspeccionando `/abm/ConsultaMostradorServiciosSociales` si se monta ese formulario, o con una
  prueba manual en DESARROLLO) cómo lee `codCliente` el formulario destino. Alternativa descartada:
  aplicar directamente el patrón `Sesion.guardar` sin confirmar — reescribiría una función que podría
  ya funcionar por querystring, agregando una llamada a red innecesaria y un riesgo de regresión sin
  evidencia de que resuelva algo.
- **Corregir el atributo `class` siempre, independiente del resultado de la verificación**: es HTML
  inválido confirmado por lectura directa del código, de bajo riesgo y no depende de ninguna hipótesis
  por confirmar.
- **Capability nueva en vez de modificar una existente**: no hay spec previo que documente
  `consultaMostrador`/`consultaCliente`, así que se declara `llamada_dat_per/consulta-mostrador-servicios-sociales`
  como capability nueva (ver proposal.md) en vez de forzarla dentro de
  `ocultar-botones-cliente-por-instalacion` (cubre otros controles, sin relación con este botón).

## Causa real encontrada durante la verificación manual (task 4.1)

El fix del atributo `class` (sección 2) y el descarte de la alineación a sesión (sección 3) eran
correctos, pero no alcanzaban: en la verificación manual el botón seguía sin abrir nada (fondo
oscurecido, sin modal visible, sin error en consola) — y "Consulta de Cliente" (`consultaCliente`),
que comparte el mismo `#MODAL_CLIENTE`, **también** fallaba igual. Esto descartó que el bug fuera
específico de `consultaMostrador(e)`.

Causa real: `MODAL_CLIENTE` (control `111161600`) estaba anidado como hijo de `MODALPRESTACION`
(control `11185160`, otro modal, usado por `dialogoCobertura()` para "Prestación Cobertura"), en vez
de estar al nivel raíz del formulario como el resto de los modales (`modalPlanVentaModelo`,
`modalCobertura`, `modalNuevoTitular`, todos con `COD_PROCESO_SIST_CONTROL_PADRE: 0`). Bootstrap pone
`display: none` a todo elemento con clase `modal` hasta que se abre explícitamente; `MODALPRESTACION`
nunca se abre en este flujo, así que se queda oculto — y ese `display: none` se hereda a cualquier
hijo suyo sin importar qué clases/estilos JS le agregue al hijo. El backdrop de Bootstrap sí aparece
(se cuelga aparte, directo de `<body>`), pero el diálogo de `MODAL_CLIENTE` queda atrapado invisible
dentro de su padre oculto. Es independiente del script `removeClass('modal')` generado por el
compilador (condicionado a `_cod_proceso_sistema`): ese mecanismo se aplica por igual a ambos modales
y no es la causa.

**Fix aplicado**: `mover_control(formId, controlId: 111161600, nuevoContenedorPadreId: 0)` para sacar
`MODAL_CLIENTE` de adentro de `MODALPRESTACION` y ponerlo al nivel raíz, igual que los demás modales
del formulario. Verificado en `form.json` (`PADRE: 0`) y en `form.html` (ya no anidado dentro del div
de `MODALPRESTACION`) tras recompilar.

**Hallazgo colateral, fuera de alcance**: el compilador pierde acentos (los reemplaza por el carácter
Unicode de reemplazo `�`) al generar `form.html` desde el `TEXTO` guardado en `form.json`/BD — se
confirmó tanto en el texto reescrito de `CONTROL_FORM_10038895` como en `MODALPRESTACION` (nunca
tocado), así que es un bug preexistente del motor de compilación, no de este change. Los datos en
`form.json`/BD están íntegros (solo afecta la vista HTML renderizada). No se corrige acá.

## Risks / Trade-offs

- [La verificación concluye que el endpoint sí lee por querystring] → la task de alineación a
  `Sesion.guardar` se cierra como "no aplica" sin tocar `consultaMostrador(e)`; solo queda el fix del
  atributo `class`. El spec contempla ambos escenarios de apertura (con y sin `COD_CLIENTE_SS`) sin
  comprometerse al mecanismo interno.
- [El fix del atributo `class` se hace vía `modificar_control` y no reemplaza bien el `TEXTO` del panel
  si el HTML de otros controles del mismo panel cambió entre tanto] → releer `form.json`/`form.html`
  en frío después de `compilar_y_previsualizar`, como exige el protocolo de compilación del repo, antes
  de dar la task por terminada.

## Migration Plan

No aplica (cambio de comportamiento de UI en un formulario Low-Code, sin migración de datos). Se
compila y se prueba manualmente en DESARROLLO tras aplicar los cambios, sin pasos de rollback de BD.
