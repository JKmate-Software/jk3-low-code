## 1. Controles de la modal "Novedades"

- [x] 1.1 Crear el control `MODAL` "Novedades" en el root de `dashboardTicketsCliente` (sin tab
  envolvente, `RESPONSIVE` `col-12`) con `crear_control`, y verificar en `form.json` (tras
  `compilar_y_previsualizar`) que aparece con su `ID` real.
- [x] 1.2 Crear, como hijos del `MODAL`, con `crear_control`: un `HTMLBOX` para el video (iframe
  YouTube, `RESPONSIVE` `col-md-12`, bordes redondeados vía clase CSS, `TEXTO` con el iframe
  apuntando a `https://youtu.be/jER88ZDGqvw?si=fG9PBnQpki3DQRZb`), un control de texto para el
  título (negrita), un control de texto para la descripción, un `HTMLBOX` (o control equivalente)
  para el indicador de 3 dots, un botón secundario "Omitir" y un botón primario "Siguiente".
  Verificar en `form.json` que los 6 controles aparecen con sus `ID` reales dentro del `MODAL`.
  (Nota de implementación: el "control de texto" para título/descripción se implementó como
  `HTMLBOX`, no `STATIC`/`PARRAFO` — esos tipos no exponen su contenido en un elemento con el `ID`
  fijado, ver design note abajo.)
- [x] 1.3 Correr `compilar_y_previsualizar` y confirmar `exitoso: true`; releer `form.html` en frío
  y verificar que el `MODAL` renderiza como diálogo Bootstrap y que el `HTMLBOX` del video renderiza
  el `<iframe>` esperado.

## 2. Lógica de apertura automática (primera vez por login)

- [x] 2.1 Crear el evento `onLoad` del formulario con `crear_evento_formulario`: si
  `sessionStorage.getItem('novedades_bienvenida_vista')` no existe, mostrar el `MODAL` en el slide 1
  (título/descripción/video/dot del slide 1); si existe, no abrir la modal. Verificar leyendo el
  `.js` generado en `eventos/` que la condición está presente.
- [x] 2.2 Verificar con `catalogo_jakemate`/inspección del flujo de logout de la instancia si
  `sessionStorage` ya se limpia al cerrar sesión (ver Risks en `design.md`); si NO se limpia, agregar
  en esta misma tarea la limpieza puntual de la clave `novedades_bienvenida_vista` en el punto de
  logout correspondiente. Si el formulario de logout queda fuera de lo que este desarrollador tiene
  tomado en esta instancia, dejarlo anotado como pendiente y preguntar al desarrollador dónde
  corresponde.
  (Nota de implementación: confirmado con el desarrollador en vivo que el bug se reproduce -- logout +
  login en la misma pestaña no reabría la modal. No existe ningún procedure `LOGOUT`/`SESION` en BD
  (`search_objects`) ni función de logout en `dashboardTicketsCliente`/`loginAtencionTickets` (los
  únicos formularios tomados en esta instancia) -- el logout no quedó identificado. En su lugar, la
  limpieza se agregó en `redireccionarHome()` de `loginAtencionTickets` [170421166], el único punto
  por el que pasa TODO login exitoso (directo o tras seleccionar cliente) antes del
  `location.href = "/home/index"` -- cubre el caso sin depender de encontrar el código de logout.)

## 3. Navegación entre slides y cierre

- [x] 3.1 Crear el evento `onClick` del botón "Siguiente" con `crear_evento_control`: en slides 1 y 2,
  avanza al slide siguiente actualizando título/descripción/video/dot activo y, al llegar al slide 3,
  cambia el texto del botón a "Finalizar"; en slide 3, al hacer click, cierra el `MODAL` y setea
  `sessionStorage.setItem('novedades_bienvenida_vista', '1')`. Verificar manualmente que el texto del
  botón cambia correctamente en cada transición.
- [x] 3.2 Crear el evento `onClick` del botón "Omitir" con `crear_evento_control`: cierra el `MODAL`
  desde cualquier slide y setea `sessionStorage.setItem('novedades_bienvenida_vista', '1')`.
- [x] 3.3 Correr `compilar_y_previsualizar` y confirmar `exitoso: true` tras esta tanda de eventos.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar casos en `playwright/specs/dashboardTicketsCliente.spec.js` (crear el archivo si no
  existe, siguiendo la config de `playwright/local/<Instancia>.json`):
  - Login inicial → la modal "Novedades" se abre automáticamente mostrando el slide 1.
  - Click en "Siguiente" dos veces → título/descripción/dot avanzan a slide 2 y luego a slide 3, y el
    botón pasa a decir "Finalizar".
  - Click en "Finalizar" en el slide 3 → la modal se cierra.
  - Recargar/reingresar a `dashboardTicketsCliente` sin volver a loguearse → la modal NO se abre
    automáticamente.
  - Click en "Omitir" en el slide 1 → la modal se cierra sin pasar por los otros slides.
  - Correr la spec y confirmar que todos los casos quedan en verde.
  (Nota de implementación: la spec ya existía de una sesión anterior con los 5 casos escritos, pero
  tenía un bug de tilde ("Como cargar"/"Como consultar" sin acento vs. "Cómo" real en
  `FORM_SCRIPTS.js`) que la hacía fallar. Al correrla se detectaron además 2 bugs preexistentes en el
  helper compartido `playwright/helpers/login.js` (afectan a cualquier spec que use `abrirFormulario`,
  no solo a este): (1) con un override `credenciales.loginPath` (Portal de Tickets cliente), el login
  colgaba por timeout -- el login genérico en `/` ya autentica también para `loginPath` y dispara su
  propio redirect a `/home/index`; repetir el submit de login en `loginPath` hacía que ese redirect
  abortara el `goto` (`net::ERR_ABORTED`); se corrigió para no repetir el login, solo esperar el
  redirect del primero. (2) el `goto` final usaba `waitUntil: 'networkidle'`, que nunca se cumple
  cuando el formulario destino embebe contenido de terceros con actividad de red continua -- en este
  caso, el iframe de YouTube de la propia modal "Novedades", que se abre automáticamente en el onLoad;
  se cambió a `waitUntil: 'load'`. Ambos fixes están documentados con comentarios en `login.js`. Los 5
  casos de este spec corren en verde tras los 3 fixes (tilde + 2 de login.js) -- confirmado con
  `playwright/run-tests.js specs/dashboardTicketsCliente.spec.js -g
  "Novedades|Siguiente|Finalizar|Omitir|reingresar"`. Pendiente, fuera del alcance de esta task: correr
  también `misTickets`/`detalleTicket`/`loginAtencionTickets`/`dashboardTicketsInterno`.spec.js para
  confirmar que los 2 fixes de `login.js` no rompieron nada en esos specs -- no se corrieron en esta
  sesión. Además, 2 tests preexistentes de otro change en el mismo archivo (líneas 46 y 63: "el bloque
  Qué querés hacer..." y "la card NUEVO TICKET...") seguían fallando en la corrida completa de 17
  tests por una causa sin diagnosticar, ajena al alcance de este change -- reportado al desarrollador,
  no investigado.)

## 5. Verificación manual

- [x] 5.1 Verificar visualmente (captura o descripción explícita al desarrollador) que el `HTMLBOX`
  del video ocupa el 100% del ancho del contenedor y tiene bordes redondeados, y que los 3 dots se
  distinguen visualmente entre activo/inactivo — layout que Playwright no valida de forma confiable.
  (Confirmado explícitamente por el desarrollador.)
- [x] 5.2 Verificar manualmente, contra la instancia real, el comportamiento de logout + nuevo login
  en la misma pestaña (la modal debe reaparecer) — depende del comportamiento real del framework de
  logout de esta instancia (ver tarea 2.2), no cubierto por la spec de Playwright de la tarea 4.1.
  (Confirmado explícitamente por el desarrollador.)
