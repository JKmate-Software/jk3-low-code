## 1. Investigación del mecanismo de ejecución

- [x] 1.1 Localizar en el código core de la plataforma (fuera de `JK3-ADA/Forms/`, probablemente
  shell/menú) el disparador que hoy inicializa `parent.intozz` y abre el iframe
  `frame_auyudaderecha` con `/abm/agregarayuda?tipo=EJECUCION&id=<COD_AYUDA_ASISTIDA_JK3>&nombre=<NOMBRE>`
  cuando el usuario corre una ayuda asistida desde su formulario/proceso original (ver
  `design.md` - Open Questions). Si no aparece con 1-2 búsquedas puntuales, preguntarle al
  desarrollador dónde mirar en vez de seguir explorando sin rumbo.

  Encontrado: el código core no está en este checkout de formularios sino en
  `workspace/ayudasasistidas.js` y `workspace/cABMForm.js` (el desarrollador los colocó ahí a
  pedido, editables pero con despliegue manual de su parte). El disparador real para un usuario
  normal (no admin) es el bloque en `cABMForm.js` (case "2" - insertando) que lee los query
  params `ayuda`/`step` de la URL y, si `ayuda` está presente, llama
  `ejecutarAYUDA(codAyuda); intozz.goToStep(stepIndex); mostrarDivAyudaDerecha("EJECUCION", codAyuda, nombre)`.
  El disparador F1 (`ejecutarAyudaAsis()` en `ayudasasistidas.js`) es solo para admins y opera
  sobre el proceso actual, no sirve para disparar la ayuda de OTRO proceso.

- [x] 1.2 Confirmar con esa investigación si hace falta abrir primero
  `COD_PROCESO_SISTEMA_INICIO` (dato que ya devuelve el webservice `Get_Ayuda_ASIS_xCOD`) antes
  de poder ejecutar la ayuda, o si existe una función/ruta que ya encapsula ambos pasos.

  Confirmado: sí hace falta navegar primero al proceso destino -- los pasos del wizard buscan
  controles por `data-cod_proceso_sistema_control` en el DOM de la página actual, así que la
  ayuda solo puede ejecutarse estando en la página del proceso al que pertenece. Mecanismo
  reconstruido con el desarrollador y verificado en BD:
  1. `Get_Ayuda_ASIS_xCOD` (`COD_AYUDA_ASISTIDA_JK3`) -> `COD_PROCESO_SISTEMA_INICIO`.
  2. `PROC_GET_PROCESO_SISTEMA` (`COD_PROCESO_SISTEMA`) -> `PROCESO` (ruta, ej.
     `abm/agenda_eventos`; confirmado contra `PROCESOS_SISTEMAS` para `misManuales` y
     `agregarayuda`).
  3. Navegar a `/[PROCESO]?ayuda=[COD_AYUDA_ASISTIDA_JK3]&step=0&estado=2` -- en pestaña nueva
     (`window.open`, decisión confirmada con el desarrollador para no perder el estado de "Mis
     Manuales"). `cABMForm.js` hace el resto al cargar esa página.
  No existía ninguna función/ruta que encapsulara los 3 pasos -- se implementan los 3 desde
  `abrirAyudaAsistida()` en el cliente (ver tarea 2.3).

## 2. Cliente - Mis Manuales

- [x] 2.1 En `1125813953-FORM_SCRIPTS.js`, propagar `COD_AYUDA_ASISTIDA_JK3` desde
  `agruparManualesConModulosYAyudas()` hasta el objeto de ayuda que consume `armarHtmlAyuda()`.
- [x] 2.2 En `armarHtmlAyuda()`, agregar `data-cod-ayuda-asistida="[COD_AYUDA_ASISTIDA_JK3]"` al
  `<span class="mm-ayuda-accion">` (texto "Abrir"/"Repasar").
- [x] 2.3 Agregar en `cargarMisManuales()` (o función dedicada llamada desde ahí) un manejador de
  click con jQuery sobre `.mm-ayuda-accion` que lea `data-cod-ayuda-asistida` del elemento
  clickeado y dispare la ejecución de la ayuda asistida real reutilizando el mecanismo
  encontrado en la tarea 1.1 -- nunca `fetch`/`XMLHttpRequest`/`$.ajax` directos, solo
  `WebserviceJKMT.Ejecutar()` si hace falta alguna consulta adicional.

  Implementado como `abrirAyudaAsistida(codAyudaAsistida)`: encadena
  `WebserviceJKMT.Ejecutar("Get_Ayuda_ASIS_xCOD", ...)` ->
  `WebserviceJKMT.Ejecutar("PROC_GET_PROCESO_SISTEMA", ...)` -> `window.open(...)`. Ambos
  webservices se linkearon a `1125813953-misManuales` con confirmación explícita del
  desarrollador (`Get_Ayuda_ASIS_xCOD` cod 100395207, `PROC_GET_PROCESO_SISTEMA` cod 1600171).

- [x] 2.4 Editar el archivo `.js` del evento existente directamente (es una modificación de
  código de evento ya existente, no un evento nuevo) -- no usar `crear_evento_formulario`.
- [x] 2.5 Correr `compilar_y_previsualizar` sobre `1125813953-misManuales` y verificar en frío
  (releyendo `form.html`) que el texto de acción sigue renderizando igual visualmente y que el
  atributo `data-cod-ayuda-asistida` aparece en el HTML compilado.

  `compilar_y_previsualizar` devolvió `exitoso: true`. Ajuste de verificación: el listado de
  ayudas (`#htmlMisManuales`) se genera enteramente client-side por `FORM_SCRIPTS.js`
  (`armarHtmlManuales`/`armarHtmlAyuda`) -- `form.html` solo contiene el contenedor vacío
  (`<div id="htmlMisManuales" data-COD_PROCESO_SISTEMA_CONTROL="11258216">`, sin cambios), así
  que `data-cod-ayuda-asistida` nunca va a aparecer ahí literalmente. Se verificó en su lugar,
  releyendo en frío `eventos/1125813953-FORM_SCRIPTS.js` tras compilar, que persisten los 5
  cambios: el atributo `data-cod-ayuda-asistida="[COD_AYUDA_ASISTIDA_JK3]"` en la plantilla de
  `armarHtmlAyuda`, la propagación de `codAyudaAsistida` en `agruparManualesConModulosYAyudas`,
  el binding de click y la función `abrirAyudaAsistida`. La verificación visual real del render
  queda cubierta por la task 3 (Playwright) y la 4.1 (verificación manual con el desarrollador).

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar/crear `playwright/specs/misManuales.spec.js`: caso donde un click en el
  texto "Abrir" de una ayuda pendiente dispara la ejecución de la ayuda asistida real (verificar
  navegación/apertura resultante, según el mecanismo confirmado en la tarea 1.1).

  El spec real de este formulario ya existía con otro nombre (`playwright/specs/mis_manuales.spec.js`,
  no `misManuales.spec.js`) -- se actualizó ese archivo en vez de crear uno nuevo duplicado. Caso
  agregado: click en "Abrir" de la ayuda "Tipo Servicio" (COD_AYUDA_ASISTIDA_JK3=11174398, del
  mismo módulo "Configuración Inicial" que la ayuda ya usada por el spec) captura el evento
  `popup` de Playwright y verifica que la URL de la pestaña nueva es
  `/abm/tipo_servicio?ayuda=11174398&step=0&estado=2`. Se usó una ayuda distinta a
  `COD_AYUDA_CB_SUCURSAL` porque esa queda "Completada" de forma permanente en la base apenas
  corre el test de "marcar como completada" (no hay forma de desmarcarla).

- [x] 3.2 Caso equivalente con "Repasar" sobre una ayuda ya completada.

  Agregado sobre `COD_AYUDA_CB_SUCURSAL` (ya completable/completada en el spec existente):
  mismo patrón de captura de `popup`, mismo formato de URL esperada.

- [x] 3.3 Caso de regresión: click en cualquier otra parte de la fila de ayuda (título, badge,
  círculo) sigue sin disparar ninguna acción.

  Agregado: click en `.mm-ayuda-titulo`, `[data-estado-badge]` y `.mm-ayuda-circulo` de una fila,
  verifica que no se dispara el evento `popup` y que la URL de la página actual sigue siendo la
  de "Mis Manuales".

  Corrido con el toolchain externo (nunca `npm install` sobre `Z:\`, ver
  `playwright/README.md`) desde el path real de DESARROLLO (`C:\Users\Usuario\Desktop\JAKEMATE\
  repos\jk3-low-code\jk3-low-code`, único lugar con el toolchain instalado -- ver memoria de
  sesión "playwright-toolchain-real-path"), copiando el spec editado ahí antes de correr:
  `npm test -- specs/mis_manuales.spec.js` -- **7/7 tests pasaron** (los 4 preexistentes +
  los 3 nuevos de este change) contra la instancia PLENITEST real.

## 4. Verificación manual

- [x] 4.1 Confirmar con el desarrollador (captura o descripción explícita) que la ayuda asistida
  que se abre desde "Abrir"/"Repasar" es la misma experiencia visual que la que se obtiene hoy
  ejecutándola desde su formulario/proceso original.

  Confirmado explícitamente por el desarrollador en la instancia real. Primera pasada: "se ve
  bien, pero el hover de los botones no es clickable" -- se agregó `cursor:pointer` y subrayado
  en hover a `.mm-ayuda-accion` (ver `eventos/1125813953-FORM_SCRIPTS.js`), se recompiló
  (`exitoso: true`) y el desarrollador confirmó "si esta correcto".
