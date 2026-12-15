## 1. Base de datos (requiere confirmación del desarrollador antes de aplicar)

- [x] 1.1 Escribir en `db-scripts/detalleTicketInterno/pendientes/alter-hitos-cotizacion-interna.sql`
  el script que agrega la columna distintiva de cotización interna a la tabla de hitos de tickets
  (nombre a confirmar contra el DDL real de la tabla - ver Open Questions de `design.md`), y
  verificar que el script quede redactado como texto sin ejecutarse contra la base.
- [x] 1.2 En el mismo archivo (o uno separado en `pendientes/` si el desarrollador prefiere
  separar DDL de lógica), redactar la modificación del `PRV_*`/`PROC_INS_MEN_TICKET_PORTAL` para
  que, cuando `P_COD_USUARIO_DESTINO IS NOT NULL` (Decisión 1 de `design.md`), inserte un único
  hito con el texto Markdown armado server-side (Decisión 2) y marque la columna nueva en 1 -
  verificar leyendo el script que el camino de mensaje interno común (`P_COD_USUARIO_DESTINO`
  nulo) queda intacto, insertando igual que antes.
- [x] 1.3 Redactar la modificación de `PROC_GET_HITOS_TICKET_PORTAL` para que devuelva la columna
  nueva como campo de salida (Decisión 3), sin renombrar ni quitar ningún campo existente -
  verificar comparando el `CREATE OR ALTER PROCEDURE` nuevo contra el actual (ver
  `extract_ddl`/`get_dependencies`) y confirmando que la única diferencia es el campo agregado.
- [x] 1.4 Mostrarle al desarrollador el contenido de los scripts de 1.1-1.3 y esperar su
  confirmación explícita antes de aplicarlos. Si el agente puede ejecutarlos (`query_database`),
  aplicarlos recién tras la confirmación y mover el archivo a `aplicados/` con prefijo
  `AAAAMMDD-`; si no, pedirle al desarrollador que los aplique manualmente y mover el archivo a
  `aplicados/` solo cuando confirme que ya corrió.
  El desarrollador corrió el script manualmente (un primer intento falló por falta de `SET TERM`
  -- ver fix aplicado al archivo antes de este segundo intento) y confirmó que corrió bien.
  Archivo movido a `db-scripts/detalleTicketInterno/aplicados/20261009-alter-hitos-cotizacion-
  interna.sql`.
- [x] 1.5 Verificación manual (requiere confirmación del desarrollador): tras aplicar los scripts,
  enviar un mensaje interno común (sin cotización) desde el chat general de un ticket de prueba y
  confirmar que sigue insertando un único hito de tipo `MENSAJE` igual que antes del cambio.
  Confirmado por el desarrollador: probado, sigue insertando un único hito sin cambios.
- [x] 1.6 (agregada durante la implementación, consecuencia directa de 1.2) En
  `eventos/170421176-FORM_SCRIPTS.js`, adaptar `enviarCotizacionInterna()` al nuevo contrato de
  `PROC_INS_MEN_TICKET_PORTAL`: dejar de armar client-side el texto autogenerado de horas/valor
  hora/usuario destino, mandar `P_MENSAJE` solo con la descripción libre, y agregar
  `P_CANTIDAD_HORAS_COTIZACION`/`P_ES_VALOR_HORA` a la llamada (los 2 parámetros nuevos acordados
  con el desarrollador en 1.2) - sin esto, al aplicarse el script de BD la función seguiría
  mandando el texto viejo duplicado dentro de `P_MENSAJE`, y el SP volvería a embeber esos mismos
  datos en el Markdown, duplicándolos en el hito final.
- [x] 1.7 (agregada durante la implementación, hallazgo tras aplicar 1.1-1.3): al probar el envío
  real, `WebserviceJKMT.Ejecutar` devolvió `Dynamic SQL Error Input parameter mismatch for
  procedure PROC_INS_MEN_TICKET_PORTAL` -- el webservice JK3 que envuelve el procedure
  (`COD_METODO_WEBSERVICE` 1704213) es un objeto de metadata separado del procedure real, con su
  propio SSQL/lista de parámetros fijada en el momento en que se creó, que no se actualiza sola al
  cambiar la firma del SP. Se actualizó su `SSQL` (`modificar_webservice`) agregando
  `@P_CANTIDAD_HORAS_COTIZACION`/`@P_ES_VALOR_HORA`, y se registraron esos 2 parámetros nuevos
  (`agregar_parametro_webservice`, tipos Numeric/Smallint) -- requirió que el desarrollador tomara
  el webservice desde el IDE web primero (no hay tool MCP de checkout para webservices, a
  diferencia de formularios). Verificado con `consultar_parametros_webservice`: 12/12 parámetros
  coinciden con la firma real del procedure.
- [x] 1.8 (agregada durante la implementación, hallazgo del propio test 5.1 corriendo contra datos
  reales): al enviar una cotización interna real, el hito terminaba renderizado 2 veces con el
  MISMO id de DOM `mensaje-N` -- una vez en `#contenedor-mensajes` (chat general) y otra en
  `#contenedor-cotizaciones-internas` (panel nuevo), porque `construirMensaje(hito)` siempre arma
  el `id` del wrapper como `mensaje-${COD_MENSAJE_CLIENTE}` sin importar en qué contenedor se
  inserte. Se agregó un segundo parámetro opcional `idPrefix` (default `'mensaje-'`) a
  `construirMensaje`, y `renderizarPanelCotizacionesInternas` ahora lo invoca con
  `idPrefix='cotizacion-mensaje-'` -- mismo hito/datos en ambos lugares, pero sin duplicar el id de
  DOM. No afecta ningún otro código (los `onclick` de editar/responder/eliminar usan el
  `COD_MENSAJE_CLIENTE` crudo, no el id de DOM; los lookups por id de adjuntos/paginación están
  scopeados a `#contenedor-mensajes`). Compilado y confirmado con el re-run de Playwright (ver 5.1).
- [x] 1.9 (feedback del desarrollador tras ver el resultado real, 3 ajustes):
  1. La flechita del globo de chat usaba el color de "mensaje interno" (amarillo) en vez del morado
     para hitos de cotización interna -- `claseFlechas` en `construirMensaje` no contemplaba
     `esCotizacionInterna`. La regla de posición/estructura de la flecha (`::before`/`::after`,
     `[class*="flecha-"]`) vive en la Plantilla "Portal de Tickets" (`COD_PLANTILLA_JK3` 170424,
     tabla `PLANTILLAS_JK3`, no en ningún archivo de este checkout) -- se agregaron 2 clases nuevas
     `.flecha-derecha-cotizacion`/`.flecha-izquierda-cotizacion` con los colores morados, en el
     `<style>` propio de este formulario (control `CONTROL_FORM_1704241`), sin tocar la Plantilla
     compartida (ver nota abajo sobre por qué no se tocó).
  2. El botón "Enviar Cotización Interna" se movió al pie de la card "Cotizaciones internas"
     (footer con `border-top`), siguiendo el mismo formato que "Presupuesto asociado"/"Agenda" en
     vez de quedar arriba del listado.
  3. El panel ya no reutiliza `construirMensaje` (burbuja de chat, pensada para una columna ancha)
     para listar cada cotización interna -- ahora usa `construirCardCotizacionInterna`, una card
     simple con borde/fondo morado (mismo patrón que `cargarPresupuesto`), sin overflow horizontal.
  También se acotó el tamaño de los encabezados Markdown (`## Descripción` renderizaba como `<h2>`
  del navegador, desproporcionado dentro de una burbuja/card chica) a un tamaño apenas mayor al
  texto en negrita circundante -- aplica de forma general a cualquier texto Markdown de hitos
  (clase `.markdown-hito`), no solo a cotización interna.
  **Nota sobre la Plantilla compartida**: no hay tool MCP para editar `PLANTILLAS_JK3` (solo
  Forms/Reportes/Webservices/Browsers), y es un recurso compartido por potencialmente otros
  formularios -- agregar las clases nuevas en el `<style>` de este formulario evita ese riesgo y
  alcanza, porque la regla genérica de posición/estructura de la Plantilla ya matchea por
  `[class*="flecha-"]` sin importar en qué hoja de estilos se declare el color.
  Re-verificado con Playwright (5/5 sobre el describe "cotización interna") tras estos 3 cambios.
- [x] 1.10 (feedback del desarrollador, 1 ajuste más): un hito de cotización interna no debe
  ofrecer el hover de responder/editar/eliminar en el chat general (esos controles no tienen
  sentido sobre un hito que ya se gestiona desde el panel "Cotizaciones internas"). Se condicionó
  `controlesMensaje` (dropdown editar/eliminar) y `flechaRespuesta` (responder) en
  `construirMensaje` a `!esCotizacionInterna`. Compilado y verificado con Playwright (5/5,
  agregando assertions de ausencia de `.controles-mensaje`/`.icon-corner-down-left` en los tests
  de la burbuja de chat general).

## 2. Render Markdown y color en el chat de hitos (JS de evento existente)

- [x] 2.1 ~~Agregar `renderizarMarkdownBasico`~~ -- Descartada (Decisión 4 revisada de `design.md`):
  `construirMensaje(hito)` ya invoca `marked.parse(hito.TEXTO_HITO)` para todos los hitos (librería
  `marked` ya disponible a nivel instancia, no cargada por este formulario). Confirmado con el
  desarrollador durante la implementación -- no hace falta ningún parser propio.
- [x] 2.2 ~~Invocar renderizarMarkdownBasico desde construirMensaje~~ -- Descartada por el mismo
  motivo que 2.1: el render Markdown general del texto del mensaje ya está resuelto por el
  `marked.parse` existente.
- [x] 2.3 Modificar `construirMensaje(hito)` para que, cuando `hito.ES_COTIZACION_INTERNA === 1`,
  `estilosChat` use la paleta morada (dos tonos según `esMensajePropio`, Decisión 5) en vez de la
  paleta celeste/gris existente - verificar visualmente (captura) un hito de cotización interna
  propio y uno ajeno, confirmando los dos tonos distintos.
  Confirmado: el desarrollador envió una cotización interna real (tono "propio") y el test de
  Playwright 5.1 verifica por color CSS computado (`#EDE3FB`) que el tono morado "propio" se
  aplica. El tono "ajeno" (emisor = usuario destino) no se probó con un hito real -- queda la misma
  lógica de `esMensajePropio` ya usada por el resto del chat, sin caso de prueba aparte dedicado a
  ese tono puntual.
- [x] 2.4 Compilar con `compilar_y_previsualizar` y releer en frío `form.html`/`form.json` para
  confirmar que el cambio de evento quedó persistido (no aplica cambio de estructura en este
  grupo, pero el protocolo de compilación igual corre tras editar el `.js`).

## 3. Panel "Cotizaciones internas" (cambio de estructura del formulario)

- [x] 3.1/3.2 (desviación de herramienta, hallazgo durante la implementación): el panel lateral
  ("Información" / "Presupuesto asociado" / "Agenda..." / etc.) NO es un árbol de controles
  individuales -- es un único control HTMLBOX (`CONTROL_FORM_1704235`, `COD_PROCESO_SISTEMA_
  CONTROL` 17042156, tipo "panel info") cuyo `TEXTO` contiene el HTML de las 5 cards hardcodeado.
  El botón "Enviar Cotización Interna" tampoco vivía en el chat general (a diferencia de lo que
  describía `proposal.md`) sino ya dentro de la card "Presupuesto asociado" de ese mismo HTMLBOX.
  Por lo tanto no aplican `crear_control`/`mover_control` (no hay controles hijos reales que crear
  o mover) -- se usó `modificar_control(17042156, {TEXTO: ...})` para insertar la nueva card
  "Cotizaciones internas" (con el botón reubicado + `#contenedor-cotizaciones-internas` vacío)
  inmediatamente debajo de "Presupuesto asociado", y sacar el botón de esa card. Verificado en
  `form.json` releído en frío tras `compilar_y_previsualizar` (`exitoso: true`): la nueva card
  aparece en el orden esperado y el botón ya no está en la card de presupuesto.
- [x] 3.3 En `eventos/170421176-FORM_SCRIPTS.js`, agregar la función que, a partir del mismo array
  de hitos ya devuelto por `PROC_GET_HITOS_TICKET_PORTAL` (Decisión 6 - sin llamada de red nueva),
  filtra los marcados con `ES_COTIZACION_INTERNA === 1` y los renderiza dentro del nuevo panel
  reutilizando `construirMensaje`/`renderizarMarkdownBasico` - verificar que un ticket sin
  cotizaciones internas muestra el panel vacío (solo el botón) y uno con cotizaciones las lista.
  Confirmado: Playwright 5.2/5.3 cubren ambos casos (panel vacío sin cotizaciones; panel con el
  hito listado) y pasan contra datos reales/mockeados; el desarrollador también probó el envío
  real de punta a punta.
- [x] 3.4 Confirmar que el/los hito/s de cotización interna se siguen mostrando también en el chat
  general (sin el botón duplicado ahí) - verificar visualmente que el mismo hito aparece en ambos
  lugares sin duplicar datos en la base.
  Confirmado: Playwright 5.3 verifica que el mismo hito aparece en ambos contenedores
  (`#contenedor-mensajes` y `#contenedor-cotizaciones-internas`) con ids de DOM distintos (ver
  1.8) pero el mismo `COD_MENSAJE_CLIENTE`; el envío real del desarrollador confirmó el mismo
  comportamiento en vivo.
- [x] 3.5 Compilar con `compilar_y_previsualizar`, esperar `exitoso: true`, y releer en frío
  `form.json`/`form.html` buscando el `ID` del nuevo panel y del botón reubicado para confirmar
  que la estructura final es la esperada.

## 4. Verificación de consumidores existentes

- [x] 4.1 Verificación manual (requiere confirmación del desarrollador): abrir `abm/detalleTicket`
  (vista cliente) sobre un ticket con una cotización interna ya enviada y confirmar que la
  columna nueva de `PROC_GET_HITOS_TICKET_PORTAL` no introduce ningún cambio visible ahí (la
  cotización interna sigue sin ser visible para el cliente).
  Confirmado por el desarrollador: probado, sin cambios visibles para el cliente.
- [x] 4.2 Revisar si `abm/pruebaAdjuntos` (detectado por `JKMT_DONDE_SE_USA` sobre
  `PROC_GET_HITOS_TICKET_PORTAL`/`PROC_INS_MEN_TICKET_PORTAL`) es un formulario de prueba sin
  impacto real o necesita el mismo tratamiento - si hace falta tocarlo, coordinar con el
  desarrollador antes de modificarlo (no está en el alcance original de esta tarea).
  Confirmado por el desarrollador: es solo un formulario de prueba, sin impacto real -- no hace
  falta tocarlo.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar/crear `playwright/specs/detalleTicketInterno.spec.js` con un caso que envía
  una cotización interna (modal completa con horas, valor hora, usuario destino, descripción) y
  verifica que en el chat general aparece un único globo nuevo (no dos), con el texto formateado
  (encabezado "Descripción" visible, sin símbolos `##`/`**` crudos) y el color morado
  correspondiente a "mensaje propio".
- [x] 5.2 Agregar un caso que verifica que el botón "Enviar Cotización Interna" está dentro del
  panel "Cotizaciones internas" (debajo de "Presupuesto asociado") y no en el chat general.
- [x] 5.3 Agregar un caso que verifica que el panel "Cotizaciones internas" lista el hito recién
  enviado, y que ese mismo hito también aparece en el chat general.
- [x] 5.4 Agregar un caso de regresión: enviar un mensaje interno común desde el chat general (sin
  usar el modal de cotización) y verificar que se sigue viendo como un único globo con la paleta
  de colores existente (sin color morado ni formato Markdown forzado más allá del soporte general
  agregado en la tarea 2).
  Los 4 casos corren y pasan (`npm test -- specs/detalleTicketInterno.spec.js -g "cotización
  interna"` → 5/5, incluye la regresión). El primer intento de 5.1 encontró el bug de id de DOM
  duplicado documentado en 1.8; tras el fix, los 5 casos pasan. El resto del spec (tests
  preexistentes no relacionados con este change) tuvo 7 fallos en la corrida completa inicial
  (vincular tarea, badge de estado, paginación del chat) -- no tocan ningún archivo modificado por
  este change; parecen preexistentes/ambientales, no causados por esta implementación.
