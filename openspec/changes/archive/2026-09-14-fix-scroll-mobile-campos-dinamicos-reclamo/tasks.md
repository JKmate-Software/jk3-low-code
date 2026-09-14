## 1. Implementación

- [x] 1.1 En `eventos/1002011566-FORM_SCRIPTS.js`, dentro de `mostrarOpcionesCatMensaje`, en la rama
      donde `categoria.MACRO_FORMULARIO` está seteado: antes de invocar
      `FRAMEFORMGEN_cargarItemsFormulario(categoria.MACRO_FORMULARIO)`, instalar un `MutationObserver`
      sobre el nodo `document.getElementById('formulariogen')` que, solo si `window.matchMedia`
      indica viewport por debajo del breakpoint `md` (768px) de Bootstrap, dispare
      `document.getElementById('formulariogen').scrollIntoView({behavior: 'smooth', block: 'start'})`
      en la primera mutación con hijos agregados y se desconecte inmediatamente después. Verificar
      leyendo el diff del archivo que la lógica quedó dentro de esa rama y no afecta el resto de
      `mostrarOpcionesCatMensaje`. Implementado como helper `scrollCamposFormularioDinamicoEnMobile()`,
      llamado justo antes de `FRAMEFORMGEN_cargarItemsFormulario(...)`.
      **Corrección post-implementación**: el desarrollador probó en un navegador real y confirmó por
      consola que `document.getElementById('formulariogen')` da `null` — ese ID es vestigial (el
      `$("#formulariogen").show("")` preexistente en el código ya era un no-op) y nunca existió en el
      DOM real. El contenedor real es `#info_reclamos` (el mismo que `mostrarOpcionesCatMensaje` ya
      oculta/muestra con `$("#info_reclamos").hide()/.show()`). Corregido el selector del helper y
      recompilado — ver `design.md` para el detalle.
- [x] 1.2 Confirmar (lectura del código) que en viewport desktop (`matchMedia` no matchea) el
      observer no dispara ningún scroll, y que en subcategorías sin `MACRO_FORMULARIO` no se instala
      ningún observer. Confirmado: `scrollCamposFormularioDinamicoEnMobile()` retorna antes de crear
      el `MutationObserver` si `matchMedia` no matchea, y solo se llama dentro de la rama
      `MACRO_FORMULARIO`.

## 2. Compilación y verificación

- [x] 2.1 Llamar a `compilar_y_previsualizar` para el formulario `1002011566-ingreso_reclamo`,
      esperar `exitoso: true`, y releer en frío el bloque de `mostrarOpcionesCatMensaje` en el
      `form.html`/preview compilado para confirmar que el JS editado quedó incluido tal cual.
      **Ajuste sobre lo previsto**: `form.html`/`form.json` no incluyen el código de ningún evento
      (ni de este ni de los ya existentes — confirmado buscando funciones de otros eventos del mismo
      formulario, ausentes también) — solo controles y metadata del evento (`COD_TIPO_EVENTO`,
      `NOMBRE_FUNCION`). El código de un evento existente se persiste directo a la BD al guardar el
      `.js` (fuente de verdad, por `CLAUDE.md`), así que la verificación en frío real es releer
      `eventos/1002011566-FORM_SCRIPTS.js` después de compilar — hecho, la función helper y su
      llamado quedaron persistidos tal cual. `compilar_y_previsualizar` devolvió `exitoso: true`.

## 3. Testing automatizado (Playwright)

> **Nota de la sesión de implementación**: se intentó una verificación empírica rápida en DESARROLLO
> contra la subcategoría real con `MACRO_FORMULARIO` (`COD_CATEGORIA_MENSAJE=1073741863`, "Mi
> formulario", bajo `COD_TIPO_CATEGORIA_MENSAJE=1`) para confirmar el selector real del contenedor
> antes de escribir los specs. Tanto ese intento como una corrida del spec ya existente
> `ingreso_reclamo.spec.js` (sin tocar) fallaron por un problema de entorno ajeno a este change — el
> desarrollador confirmó que **DESARROLLO no tiene datos/sesión utilizables para este flujo** y pidió
> frenar el testing automatizado ahí, validando en cambio manualmente en otro entorno (ver 4.1/5.1).
> Las tasks 3.1/3.2 quedan **sin implementar, a pedido explícito del desarrollador** — no por un
> bloqueo técnico — como posible mejora futura de cobertura automatizada, no como pendiente de este
> change.

- [ ] 3.1 En `playwright/specs/ingreso_reclamo.spec.js` (crear si no existe), agregar un caso con
      viewport mobile que navegue hasta una subcategoría con `MACRO_FORMULARIO` configurado y
      verifique que, tras la carga de campos dinámicos, `#info_reclamos` queda dentro del viewport
      visible (`boundingBox` o `isIntersectingViewport`) sin scroll manual del test.
- [ ] 3.2 En el mismo spec, agregar un caso con viewport desktop para la misma subcategoría y
      verificar que la posición de scroll de la página no cambia automáticamente al mostrarse los
      campos (comportamiento actual preservado).

## 4. Testing con Claude in Chrome

- [x] 4.1 Contra la instancia real, con viewport mobile emulado, navegar el asistente de reclamos
      hasta una subcategoría real con `MACRO_FORMULARIO` configurado y confirmar visualmente que los
      campos dinámicos quedan a la vista sin scroll manual, prestando atención al riesgo anotado en
      `design.md` (que el observer no dispare el scroll en una mutación intermedia antes de que estén
      todos los campos). Hecho por el desarrollador directamente (no vía la tool de Claude in Chrome):
      probó en modo responsive de Firefox — lo cual además fue lo que permitió detectar y corregir el
      bug de selector (`#formulariogen` → `#info_reclamos`, ver 1.1) — y confirmó que el
      comportamiento final anda bien.

## 5. Verificación manual

- [x] 5.1 Pedir al desarrollador que confirme (idealmente con captura de pantalla) el comportamiento
      en un dispositivo mobile real (no solo emulación), dado que timing de red/render puede diferir
      del entorno emulado. **Confirmado por el desarrollador** (dispositivo mobile real, sin captura
      adjunta — confirmación explícita por texto: "el testing quedo bien").
