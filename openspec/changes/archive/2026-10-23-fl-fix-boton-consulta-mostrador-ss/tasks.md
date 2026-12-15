## 1. Verificación previa

- [x] 1.1 Confirmar con el desarrollador (o inspeccionando `/abm/ConsultaMostradorServiciosSociales`
      si se monta ese formulario en algún checkout) si lee `codCliente` desde sesión
      (`WebserviceJKMT.Sesion.obtener`) o desde querystring. Define si la task 3 aplica o se descarta.
      **Confirmado por inspección directa**: el formulario `1000010134-ConsultaMostradorServiciosSociales`
      ya se tomó en este checkout. Su `eventos/1000010134-FORM_ONLOAD.js:84-92` lee `codCliente` vía
      `RequestJKMT.Query.get("codCliente")` (querystring), con comentario explícito "recibe el
      codCliente desde llamada_dat_per en tipos de servicio de prevision". La task 3 se descarta
      (ver 3.2).

## 2. Corrección del HTML malformado

- [x] 2.1 Corregir con `modificar_control` el atributo `class` del panel/div que contiene
      `div.consultaMostrador` en `100384994-llamada_dat_per`, quitando la comilla doble sobrante
      (`class="d-none consultaMostrador""` → `class="d-none consultaMostrador"`).
- [x] 2.2 `compilar_y_previsualizar` y releer `form.json`/`form.html` en frío (buscar el control
      puntual, no listar todo el árbol) para confirmar que el atributo quedó bien formado.
      Confirmado: `form.html:50` quedó `class="d-none consultaMostrador"` sin la comilla sobrante.

## 3. Alineación de `consultaMostrador(e)` a sesión (solo si la task 1.1 confirma que aplica)

- [~] 3.1 **No aplicable** (ver 1.1): `/abm/ConsultaMostradorServiciosSociales` lee `codCliente` por
      querystring, no por sesión. No se toca `consultaMostrador(e)`.
- [x] 3.2 La task 1.1 descartó la hipótesis de sesión → esta task se marca no aplicable sin tocar
      `consultaMostrador(e)`. Constancia dejada en el comentario de la tarea JKmate #6446 (posteado,
      confirmado por el desarrollador).

## 2.3 Causa real adicional (encontrada en la verificación manual, ver design.md)

- [x] 2.3 `MODAL_CLIENTE` (111161600) estaba anidado dentro de otro modal (`MODALPRESTACION`,
      11185160), que nunca se abre en este flujo y por eso queda `display:none` — heredado por
      `MODAL_CLIENTE` sin importar qué clases JS se le agreguen. Corregido con
      `mover_control(formId: 100384994, controlId: 111161600, nuevoContenedorPadreId: 0)` para
      sacarlo a la raíz, igual que `modalPlanVentaModelo`/`modalCobertura`/`modalNuevoTitular`.
      Compilado y verificado: `form.json` (`PADRE: 0`) y `form.html` (ya no anidado dentro de
      `MODALPRESTACION`).

## 4. Testing

- [x] 4.1 Verificación manual en DESARROLLO: seleccionar un tipo de servicio de Previsión en
      `DDLTIPSER`, confirmar que el botón "Consulta Mostrador Serv. Soc." se muestra, presionarlo con
      y sin un cliente ya buscado (`COD_CLIENTE_SS > 0` y `= 0`), y confirmar que el modal
      `#MODAL_CLIENTE` abre con el iframe cargando `/abm/ConsultaMostradorServiciosSociales`.
      Confirmado por el desarrollador ("ya funca correcto") tras el fix de la task 2.3.
- [x] 4.2 Confirmar que el botón "Consulta de Cliente" (`consultaCliente`) sigue funcionando igual que
      antes, sin regresión (caso de comparación usado en el diagnóstico original de la tarea #6446).
      Confirmado por el desarrollador junto con 4.1.
- [ ] 4.3 Testing automatizado (Playwright): `100384994-llamada_dat_per` ya está cubierto por el smoke
      genérico (`playwright/specs/_smoke.spec.js` vía `playwright/formularios.json`) si figura ahí —
      no se necesita un spec puntual, ya que no hace falta un paso previo (abrir solapa, atravesar otro
      modal) que el genérico no pueda inferir. Correr con
      `npm test -- -g "llamada_dat_per"` desde el checkout con el toolchain instalado.
