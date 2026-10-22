## 1. Ocultar botones de alta de cliente/solicitante

- [x] 1.1 En `JK3-ADA/Forms/100384994-llamada_dat_per/eventos/100384994-FORM_ONLOAD.js`, agregar un
      bloque `if (existePrecompilador("PRJ_PLENITUD")) { ... }` que oculte `btnNuevoSolicitante` y
      `btnNuevoCliente` (`.hide()` sobre cada control, o sobre su contenedor padre si el `.hide()`
      directo deja un espacio vacío notorio en el layout -- confirmar en el paso 3.2).

## 2. Ocultar el botón de edición del cliente del difunto sin reactivarlo

- [x] 2.1 En el mismo bloque de `eventos/100384994-FORM_ONLOAD.js` del punto 1.1, no hace falta
      agregar nada para `divModDifunto` -- ya arranca oculto por el `addClass('d-none')` existente
      (línea 11); verificar que ese comportamiento se mantiene intacto.
- [x] 2.2 En `eventos/100384994-10038922-CONTROL_FORM_10038922_CLICK.js` (línea 77), envolver el
      `$("#divModDifunto").removeClass("d-none");` existente con
      `if (!existePrecompilador("PRJ_PLENITUD")) { ... }`.
- [x] 2.3 En `eventos/100384994-FORM_SCRIPTS.js` (línea 552, dentro del callback de
      `BrowsersJKMT.Iniciar('buscarClienteBrow', ...)`), envolver el mismo
      `$("#divModDifunto").removeClass("d-none");` con el mismo guard
      `if (!existePrecompilador("PRJ_PLENITUD")) { ... }`.
- [x] 2.4 Volver a buscar `divModDifunto` dentro de `eventos/` del formulario para confirmar que no
      quedó ningún otro `removeClass("d-none")` sin el guard (riesgo anotado en design.md).

## 3. Compilación y verificación

- [x] 3.1 Llamar a `compilar_y_previsualizar` para el formulario `llamada_dat_per`
      (`COD_PROCESO_SISTEMA` 100384994) y esperar `exitoso: true` -- aunque esta tarea no toca ningún
      control vía tools MCP, el repo exige recompilar tras editar JS de eventos para que la vista
      previa sirva el código actualizado.
- [x] 3.2 La instancia PLENITEST no tiene `DesignerBaseUrl` configurado (no se puede usar
      `capturar_vista_previa_formulario`/`abrir_vista_previa_formulario`); el desarrollador lo validó
      manualmente en la instalación real y confirmó que queda correcto, sin hueco de layout notorio.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): agregado a `playwright/specs/llamada_dat_per.spec.js`
      (el spec ya existente del formulario, no uno nuevo) un test que fuerza PRJ_PLENITUD y confirma
      que `btnNuevoSolicitante`, `btnNuevoCliente` y `divModDifunto` quedan ocultos, incluso tras
      confirmar un cliente para el difunto. No se agregó el escenario inverso ("otra instalación
      mantiene los botones visibles"): el servidor de QA (PLENITEST) corre de verdad con
      PRJ_PLENITUD en su `_PRECOMPILADORES` real, y el truco de override usado para simular otra
      instalación en los tests de PRJ_HONDURAS (que solo agregan un precompilador, nunca niegan uno
      real) no llega a tiempo al chequeo síncrono de `FORM_ONLOAD.js` para negar PRJ_PLENITUD -- queda
      documentado como comentario en el spec. El comportamiento sin cambios para otras instalaciones
      queda cubierto por inspección de código (el bloque agregado es aditivo, gateado por
      `existePrecompilador("PRJ_PLENITUD")`, y no toca ninguna rama existente de otra instalación) y
      por los tests de PRJ_HONDURAS ya existentes, que siguen pasando sin modificación.
- [x] 4.2 Verificación manual: el desarrollador confirmó en la instalación PRJ_PLENITUD real que los
      tres controles quedan ocultos sin romper el resto del flujo de datos del difunto.
