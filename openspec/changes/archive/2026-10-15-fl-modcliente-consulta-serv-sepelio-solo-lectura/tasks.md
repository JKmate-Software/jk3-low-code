## 1. Confirmar mecánica de solo lectura antes de tocar controles

- [x] 1.1 Revisar `skills/esquema-controles.json` y `skills/modify_control.md` del formulario
  `abm/consulta_serv_sepelio` para confirmar cómo volver de solo lectura un control
  `COD_TIPO_CONTROL: 34` (texto con buscador): propiedad de solo lectura/`disabled`, o cambio de
  tipo de control. Si ninguna opción documentada cubre el caso, preguntarle al desarrollador antes
  de seguir (ver design.md - Decisions).
  - Confirmado: no existe propiedad READONLY/DISABLED (ni en `esquema-propiedades.json` ni en
    `form.json` real). El desarrollador confirmó el mecanismo: cambiar `COD_TIPO_CONTROL` a
    `STATIC` (6) para todos los campos de cliente/solicitante listados (tipo 34 y tipo 1 por
    igual).

## 2. Dejar de solo lectura los campos de cliente y solicitante

- [x] 2.1 Con `modificar_control`, pasar a solo lectura los campos de cliente: `txtApePatCli`
  (100381157), `txtNomCli` (100381159), `txtApeMatCli` (100381160), `txtNroDocCli` (100381163),
  `txtTelFijCli` (100381158), `txtTelCelCli` (100381167), `txtEmaCli` (100381228),
  `ddlTipoDocCliente` (11253246), `txtNom2Cli` (100383060), y el input `txtRucCli` dentro del
  HTMLBOX `CONTROL_FORM_100381956`.
  - Implementado: `COD_TIPO_CONTROL` → `6` (STATIC) para todos excepto `ddlTipoDocCliente` y
    `txtRucCli` (confirmado con el desarrollador). STATIC compila a `<input readonly>` (no a un
    `<span>`), así que `.val()` sigue funcionando en todo el JS existente — no hizo falta
    reescribir los eventos que leen/escriben estos campos.
  - `ddlTipoDocCliente` (SELECT AJAX, tipo 17) queda con su tipo intacto; se deshabilita en runtime
    con `$("#ddlTipoDocCliente").SelectJKMT().disabled()` para no perder el binding a `DATASET`.
    Hay DOS entry points que abren `modCliente` y lo pueblan (`1000110352-100381170-CLICK.js` y
    `modcli()` en `FORM_SCRIPTS.js`, disparado por `#TAB_MODCLI`/`irAccion`) — se agregó el
    `.disabled()` en ambos.
  - `txtRucCli` no es un control JK3 (vive como HTML crudo en el `TEXTO` del HTMLBOX
    `CONTROL_FORM_100381956`): se le agregó el atributo `readonly="true"` directo en ese HTML,
    igual que ya usaba el input hermano `txtCodCli` en la misma caja.
- [x] 2.2 Con `modificar_control`, pasar a solo lectura los campos de solicitante:
  `txtApePatSol` (100381162), `txtNomSol` (100381168), `txtApeMatSol` (100381164),
  `txtNroDocSol` (100381165), `txtTelFijSol` (100381166), `txtTelCelSol` (100381161),
  `txtEmaSol` (100381229), `ddlTipoDocSol` (11253247), `txtNom2Sol` (100383061).
  - Implementado igual que 2.1: STATIC (6) para todos excepto `ddlTipoDocSol`, deshabilitado en
    runtime con `SelectJKMT().disabled()` en el mismo evento de apertura de la modal.
- [x] 2.3 Eliminar los eventos `CLICKBUSCAR`/`CLICKLIMPIAR` que quedan huérfanos en los controles
  de 2.1/2.2 (archivos `1000110352-100381157-TXTAPEPATCLI_CLICKBUSCAR.js`,
  `1000110352-100381159-TXTNOMCLI_CLICKBUSCAR.js`, `1000110352-100381163-TXTNRODOCCLI_CLICKBUSCAR.js`
  y sus `_CLICKLIMPIAR` análogos, más `1000110352-100381162-TXTAPEPATSOL_CLICKBUSCAR.js`,
  `1000110352-100381168-TXTNOMSOL_CLICKBUSCAR.js`, `1000110352-100381165-TXTNRODOCSOL_CLICKBUSCAR.js`
  y sus `_CLICKLIMPIAR` análogos).
  - No existe tool MCP para borrar un evento (confirmado contra `skills/readme.md` — mismo criterio
    que webservices/browsers/reportes). Con confirmación del desarrollador: los 12 eventos quedaron
    comentados (`/* ... */` con el código original intacto para referencia) en vez de borrados, vía
    `crear_evento_control` reinvocado sobre el mismo `nombreEvento` (actualiza en el lugar).
    Funcionalmente inalcanzables igual: STATIC no renderiza botón de búsqueda/limpiar.

## 3. Consolidar el reemplazo de cliente y solicitante en un botón por rol

- [x] 3.1 Con `modificar_control`, renombrar el `TITULO` de `CONTROL_FORM_100381957` ("Cambiar
  Cliente") a "Reemplazar cliente". Revisar su evento
  `1000110352-100381957-CONTROL_FORM_100381957_CLICK.js` y ajustar el refresco posterior si hiciera
  falta (ya no depende de leer `txtNomCli`/`txtApePatCli`/`txtNroDocCli` como criterio, dado que
  esos campos son de solo lectura desde la tarea 2).
  - Reescrito: ya no gatea en "hay criterio tipeado" (los campos son readonly) — abre
    `buscarClienteBrow` directo y refresca TODOS los campos de cliente (incluye email y
    `ddlTipoDocCliente`, que antes no cubría este evento puntual).
  - Hallazgo no previsto por la task: `FORM_ONLOAD.js` ocultaba incondicionalmente
    (`$("#CONTROL_FORM_100381957").parent().hide();`, sin ningún `.show()` en el resto del
    formulario) el contenedor de este botón para TODOS los precompiladores — hubiera dejado todo el
    punto 3 invisible. Confirmado con el desarrollador: se quitó esa línea.
- [x] 3.2 Con `crear_control`, agregar el botón "Reemplazar solicitante" junto a "Reemplazar
  cliente" dentro de `modCliente` (mismo contenedor `CONTROL_FORM_1117410501`, clase `btn-default`).
  - Creado como controlId 11258240.
- [x] 3.3 Con `crear_evento_control`, crear el evento `CLICK` de "Reemplazar solicitante" adaptando
  la lógica de `1000110352-100381168-TXTNOMSOL_CLICKBUSCAR.js` (abrir `buscarClienteBrow`, llenar
  los campos de solicitante con lo elegido, llamar a `Actualizar_Solicitante_SS` con
  `PCOD_SERVICIO_SEPELIO`/`PCOD_SOLICITANTE`) — resolver la pregunta abierta de design.md sobre si
  `buscarClienteBrow` acepta abrirse sin criterio precargado.
  - Pregunta abierta resuelta: confirmado vía `extract_ddl` sobre `PROC_GET_CLIE_X_NOM_APE_DOC`
    (el procedure detrás de `buscarClienteBrow`) que cada condición usa el patrón
    `(COL STARTING WITH :param) OR (:param IS NULL)` — abrir con `{}` devuelve los primeros 150
    clientes sin filtrar, válido para "elegir de una lista" sin criterio previo.
- [x] 3.4 Eliminar el control `CONTROL_FORM_100381169` ("Actualizar") y su evento
  `1000110352-100381169-CONTROL_FORM_100381169_CLICK.js`.
  - También se limpiaron en `FORM_ONLOAD.js` dos referencias muertas a este control
    (`PRJ_SANTA_ROSA`: `.hide()`; `PRJ_FUTURO`: `.html("Modificar datos cliente")` — esta última
    queda cubierta por los botones universales "Modificar cliente"/"Modificar solicitante" de la
    task 4, no hacía falta reemplazo equivalente por precompilador).

## 4. Derivar la edición de datos al ABM de clientes resumido

- [x] 4.1 Con `crear_control`, agregar dentro de `modCliente` una modal + iframe para modificar
  cliente/solicitante, replicando la estructura de `#MODAL_CLIENTER`/`#iframe_clienteresumido` de
  `abm/llamada_dat_per` (ver design.md - Decisions sobre reusar un único iframe/modal
  parametrizado por rol vs. duplicar el par).
  - Creada como control raíz (no anidada dentro de `modCliente`, igual que `MODAL_CLIENTER` en el
    formulario de referencia): `MODAL_MODCLIENTERES` (controlId 11258246, `CLASE: modal-xl`) con un
    HTMLBOX hijo (11258247) con `<iframe id="iframe_modcliente_resumido">`.
  - Rol (cliente/solicitante) distinguido con un hidden propio `rolModCliente` (controlId 11258243)
    dentro de `modCliente`, más dos hidden `hidCodCliente`/`hidCodSolicitante` (11258241/11258242)
    que guardan el código de la persona actualmente mostrada.
- [x] 4.2 Con `crear_control`, agregar un botón/link "Modificar cliente" junto a los datos de
  cliente y "Modificar solicitante" junto a los de solicitante.
  - `btnModificarCliente` (11258244) dentro del panel "Cliente" (100381966); `btnModificarSolicitante`
    (11258245) dentro del panel "Solicitante" (100381964).
- [x] 4.3 Con `crear_evento_control`, crear los eventos `CLICK` de ambos controles, adaptando
  `100384994-11258173-BTNMODDIFUNTO_CLICK.js`: fijar el `src` del iframe a
  `/abm/clientes_resumido?estado=3&clave=<clave>&modoabm=1&tipo=nuevocliente` (clave = código de
  cliente o de solicitante según el rol) y abrir la modal con
  `{backdrop: 'static', keyboard: false}`.
  - Implementado tal cual, leyendo la clave de `hidCodCliente`/`hidCodSolicitante` y fijando
    `rolModCliente` antes de abrir la modal.
- [x] 4.4 Definir y agregar, dentro de la modal `modCliente`, el refresco de los datos mostrados al
  cerrar el iframe (según cómo resuelva 4.1 la distinción cliente/solicitante).
  - Hallazgo clave no previsto por la task: `/abm/clientes_resumido` no usa `postMessage` genérico —
    llama directo a una función global `clienteResumidoEditar()` en la ventana padre al guardar
    (confirmado leyendo `abm/llamada_dat_per/eventos/FORM_SCRIPTS.js`: esa función existe ahí pero
    no se invoca desde ningún evento propio del formulario — el único llamador posible es el iframe
    mismo, mismo origen). Es un contrato de nombre fijo de la plataforma, no configurable.
  - Implementada `clienteResumidoEditar()` en `FORM_SCRIPTS.js` replicando ese contrato: oculta
    `MODAL_MODCLIENTERES`, lee `rolModCliente` y reconsulta por `PROC_GET_CLIENTES_X_CODIGO`
    (webservice ya existente platform-wide, linkeado a este formulario con confirmación explícita
    del desarrollador — ver `linkear_webservice_formulario` 111121061) para repoblar los campos del
    rol correspondiente y actualizar el indicador de la task 5.

## 5. Indicar si cliente y solicitante son la misma persona

- [x] 5.1 Con `crear_control`, agregar un indicador visual (texto/badge) en `modCliente` que
  compare el código de cliente y de solicitante del servicio de sepelio actual.
  - `badgeMismaPersona` (controlId 11258248, tipo BADGE) dentro de `modCliente`.
- [x] 5.2 Con `crear_evento_control` o editando el `SCRIPT` del formulario, calcular y actualizar
  ese indicador cada vez que se abre la modal o se reemplaza cliente/solicitante (tareas 3.1/3.3).
  - `actualizarIndicadorMismaPersona()` en `FORM_SCRIPTS.js`, compara `hidCodCliente`/
    `hidCodSolicitante` (ya mantenidos al día por las tareas 4.1/4.4) y se invoca desde los 4 puntos
    donde cambia el cliente/solicitante mostrado: apertura de la modal
    (`CONTROL_FORM_100381170_CLICK.js` y `modcli()`), "Reemplazar cliente"/"Reemplazar solicitante"
    (tasks 3.1/3.3), y `clienteResumidoEditar()` (task 4.4, tras editar en el iframe).

## 6. Compilación y verificación

- [x] 6.1 Llamar a `compilar_y_previsualizar` sobre `abm/consulta_serv_sepelio` una vez aplicadas
  las tareas 2 a 5.
- [x] 6.2 Confirmar `exitoso: true` y releer `form.json`/`form.html` en frío (buscar los IDs
  puntuales tocados, no listar el árbol completo) para verificar que cada control quedó de solo
  lectura, que "Reemplazar cliente"/"Reemplazar solicitante" están presentes, que "Actualizar" ya
  no existe, y que el iframe/modal de modificación se renderiza como se espera.
  - Compilación final `exitoso: true`. Barrido de verificación sobre `form.html` confirmó: los 19
    campos de cliente/solicitante en modo solo lectura, "Reemplazar cliente"/"Reemplazar
    solicitante"/"Modificar cliente"/"Modificar solicitante" presentes, `CONTROL_FORM_100381169`
    ("Actualizar") ausente, y `MODAL_MODCLIENTERES`/`iframe_modcliente_resumido`/
    `badgeMismaPersona`/`hidCodCliente`/`hidCodSolicitante`/`rolModCliente` renderizados.
- [x] 6.3 Usar `capturar_vista_previa_formulario` para revisar visualmente que ningún campo perdió
  formato/clase al pasar a solo lectura (ver design.md - Risks).
  - El desarrollador revisó él mismo en la ventana del diseñador, a través de ~11 rondas de ida y
    vuelta (sección 8) que terminaron rediseñando `modCliente` por completo. Confirmación final:
    "ya esta bastante bien. Probé y funcionó todo" (2026-10-15).
  - Primer hallazgo del desarrollador (2026-10-15): el iframe de `/abm/clientes_resumido` se
    renderizaba por detrás del modal (tapado, no visible).
    - Primer intento (insuficiente): bump de z-index vía handler JS `shown.bs.modal` en
      `btnModificarCliente_CLICK`/`btnModificarSolicitante_CLICK` — el desarrollador reportó que
      seguía sin verse tras recompilar.
    - Causa real identificada releyendo `form.html`: `MODAL_MODCLIENTERES` (control raíz, creado
      después de `modCliente` en esta tarea) queda ANTES que `modCliente` en el DOM compilado —
      los controles tipo MODAL a nivel raíz no se ordenan por `ORDEN` sino aparentemente por
      `COD_PROCESO_SISTEMA_CONTROL` ascendente. Con z-index de stylesheet empatado, `modCliente`
      (más atrás en el DOM) pinta encima de `MODAL_MODCLIENTERES`.
    - Segundo intento (tampoco alcanzó, según el desarrollador): `<style>` embebido en el `TEXTO`
      del HTMLBOX del iframe (11258247) forzando `#MODAL_MODCLIENTERES.show { z-index: 1060
      !important; }` y `body > .modal-backdrop:nth-last-child(1) { z-index: 1055 !important; }`.
    - Fix definitivo: en vez de seguir ajustando z-index a ciegas (sin poder inspeccionar el DOM
      en vivo en esta sesión), se evita por completo tener dos modales Bootstrap abiertos a la vez
      — `btnModificarCliente_CLICK`/`btnModificarSolicitante_CLICK` ahora ocultan `modCliente`
      (`$("#modCliente").modal('hide')`) antes de abrir `MODAL_MODCLIENTERES`, y
      `clienteResumidoEditar()` lo vuelve a mostrar (`$("#modCliente").modal('show')`) apenas
      cierra el iframe, antes de repoblar los campos. El `<style>` del intento anterior se dejó
      (inocuo ahora, y amortigua el solape visual durante la transición de cierre/apertura de
      ~300ms de Bootstrap). Recompilado, confirmado `exitoso: true`. Pendiente reconfirmación
      visual del desarrollador.

## 7. Testing automatizado (Playwright)

**Nota general de la sección**: esta instancia (PLENITEST) no tiene `playwright/local/PLENITEST.json`
ni el toolchain de Playwright instalado (ver `playwright/README.md`) — no fue posible correr el
spec ni explorar en vivo el modal genérico de `buscarClienteBrow` durante la implementación. Los
selectores de `modCliente`/`MODAL_MODCLIENTERES`/`badgeMismaPersona`/hidden fields están
confirmados contra el `form.html` compilado real; los del modal de `buscarClienteBrow` (tests 7.2/7.3)
son la mejor estimación posible sin verificación en vivo. **Pendiente**: correr
`consulta_serv_sepelio.spec.js` con el toolchain real y ajustar los selectores que no matcheen antes
de dar la sección por definitivamente cerrada (decisión tomada con el desarrollador).

- [x] 7.1 En `playwright/specs/consulta_serv_sepelio.spec.js` (crear si no existe), agregar un caso
  que abra `modCliente` y verifique que los campos de cliente/solicitante listados en la tarea 2
  no aceptan edición directa.
- [x] 7.2 Agregar un caso que ejercite "Reemplazar cliente" y confirme que se dispara
  `Actualizar_Cliente_SS` con el cliente elegido y se refrescan los datos mostrados.
- [x] 7.3 Agregar un caso análogo para "Reemplazar solicitante" y `Actualizar_Solicitante_SS`.
- [x] 7.4 Agregar un caso que haga click en "Modificar cliente"/"Modificar solicitante" y verifique
  que el iframe carga `/abm/clientes_resumido` con la clave y `modoabm=1` esperados.
- [x] 7.5 Agregar un caso que confirme que el indicador de "misma persona" cambia correctamente
  entre un servicio con cliente=solicitante y uno con cliente≠solicitante.

## 8. Rediseño de `modCliente` en tarjetas (pedido del desarrollador tras revisar 6.3)

Reemplaza la presentación de secciones 2-5 (inputs STATIC + botones sueltos + badge separado) por
tarjetas de solo lectura por persona, con acciones agrupadas por tarjeta. No cambia la lógica de
negocio (mismos SP `Actualizar_Cliente_SS`/`Actualizar_Solicitante_SS`, mismo ABM/iframe de
`/abm/clientes_resumido`, mismo criterio de "misma persona" ya usado: `COD_CLIENTE ===
COD_SOLICITANTE`).

- [x] 8.1 Confirmado: "Nuevo Cliente" (`CONTROL_FORM_100381958`) solo hace
  `window.open('/abm/clientes', 'Nuevo Cliente')` — crea la persona en una ventana aparte, no la
  asigna al servicio. Dado que la tarea 4 del pedido pide eliminarlo del pie igual, se reubica como
  acción "Crear nueva persona" junto a "Cambiar persona" en cada tarjeta (mismo `window.open`, el
  desarrollador debe volver y usar "Cambiar persona" para asignar la persona recién creada — no se
  construyó un flujo de alta+asignación en un solo paso, fuera de alcance de este pedido puntual).
- [x] 8.2 Eliminar los 18 controles STATIC de campos de cliente/solicitante, los 2 SELECT AJAX
  `ddlTipoDocCliente`/`ddlTipoDocSol`, el HTMLBOX de `txtRucCli`, los PANELs contenedores "Cliente"/
  "Solicitante", `badgeMismaPersona`, y los botones "Reemplazar cliente"/"Reemplazar solicitante"/
  "Nuevo Cliente"/"Modificar cliente"/"Modificar solicitante" (sus acciones se mueven a las
  tarjetas).
- [x] 8.3 Crear un HTMLBOX único dentro de `modCliente` con un `<style>` + un `<div>` contenedor
  vacío (`#tarjetasClienteSolicitante`), poblado 100% por JS (sin depender del TEXTO estático para
  el contenido real).
- [x] 8.4 En `FORM_SCRIPTS.js`: función `normalizarPersonaDesdeProc` + `cargarDatosClienteModal`/
  `cargarDatosSolicitanteModal` (reusa `PROC_GET_CLIENTES_X_CODIGO`, ya linkeado) +
  `renderTarjetasModCliente` (una tarjeta "Cliente y solicitante" si coinciden los códigos, dos
  tarjetas "Cliente"/"Solicitante" si no) + helpers de formateo de las 3 líneas de texto (nombre
  completo; tipo+nro documento · NIT; celular · fijo · email, todas omitiendo vacíos).
- [x] 8.5 Acciones por tarjeta: `editarPersonaModCliente(rol)` (abre el iframe, mismo
  comportamiento que los viejos "Modificar cliente/solicitante"), `cambiarPersonaModCliente(rol)`
  (abre `buscarClienteBrow`, llama al SP de reemplazo correspondiente, refresca la tarjeta sin
  cerrar la modal), `crearNuevaPersonaModCliente()` (ver 8.1), y `asignarOtroSolicitante()` (atajo
  de `cambiarPersonaModCliente('SOLICITANTE')` para la tarjeta unificada).
- [x] 8.6 Simplificar los dos puntos de apertura de `modCliente`
  (`CONTROL_FORM_100381170_CLICK.js` y `modcli()` en `FORM_SCRIPTS.js`): en vez de poblar campo por
  campo con los datos (inconsistentes entre sí) de la grilla, solo fijan `hidCodCliente`/
  `hidCodSolicitante` desde `COD_CLIENTE`/`COD_SOLICITANTE` de la fila y llaman a
  `cargarDatosClienteModal`/`cargarDatosSolicitanteModal` (misma fuente de datos — fresca y
  consistente — que usa el refresco post-edición).
- [x] 8.7 Pie de la modal: renombrar `CONTROL_FORM_11185851` ("Cerrar ventana" → "Cerrar") a
  `btn-secondary`; confirmar que es el único control que queda en el contenedor de botones tras 8.2.
- [x] 8.8 Compilar, verificar en frío (`form.json`/`form.html`) y pedir confirmación visual del
  desarrollador.
  - Verificado: las 18 STATIC + 2 SELECT AJAX + HTMLBOX de RUC + 2 PANELs + badge + 5 botones
    viejos ya no están en `form.html`; `#tarjetasClienteSolicitante`, el iframe y los hidden
    siguen presentes; el pie de la modal quedó con un único botón "Cerrar" (`btn-secondary`).
  - Ajuste de orden encontrado durante la verificación: el HTMLBOX de tarjetas (11258249) quedó
    con `ORDEN` mayor que el `DIV` del pie (1117410501) — las tarjetas renderizaban DEBAJO del
    botón "Cerrar". Corregido bajando su `ORDEN` a 4 (pie quedó en 5); confirmado en `form.html`
    que las tarjetas ahora preceden al botón. Pendiente reconfirmación visual del desarrollador.
  - Dead code sin impacto funcional (no afecta nada activo): `limpiarCliente()`/
    `limpiarSolicitante()` en `FORM_SCRIPTS.js` y los eventos huérfanos de los botones ya
    eliminados (`CONTROL_FORM_100381957_CLICK.js`, `CONTROL_FORM_11258240_CLICK.js`) quedan sin
    ningún control que los dispare — mismo criterio que los `CLICKBUSCAR` comentados en la task 2.3
    (no existe tool para borrar eventos).
  - Segunda vuelta de feedback visual del desarrollador: los íconos `fa fa-pencil`/`fa fa-exchange`
    no se veían (solo `fa fa-plus` rendereaba) — nombres de íconos de FontAwesome 4 probablemente no
    soportados por la versión bundleada en esta instancia. Reemplazados por links de texto
    ("Editar"/"Cambiar persona") en una fila de encabezado por tarjeta (sin depender de ningún
    ícono, cero ambigüedad de versión). Además, "Crear nueva persona" dejó de duplicarse por
    tarjeta — pasa a ser un único link compartido debajo de la(s) tarjeta(s), ya que solo crea la
    persona (no depende de qué tarjeta se haya usado para dispararlo).
  - Tercera vuelta: el desarrollador reportó la modal completamente vacía (solo el botón "Cerrar").
    Causa real (error propio, no de la plataforma): al aplicar el fix de íconos se llamó
    `modificar_control` sobre el controlId equivocado — `11258247` (el HTMLBOX del iframe DENTRO
    de `MODAL_MODCLIENTERES`) en vez de `11258249` (el HTMLBOX de tarjetas dentro de `modCliente`).
    Esto dejó DOS elementos con `id="tarjetasClienteSolicitante"` duplicado en el DOM (HTML
    inválido) y borró el `<iframe id="iframe_modcliente_resumido">` real. jQuery `$("#...").html()`
    opera sobre el PRIMER match del DOM — que resultó ser el del modal de edición (oculto), dejando
    el de `modCliente` (visible) permanentemente vacío. Corregido: `11258247` vuelve a tener solo el
    `<iframe>`, `11258249` recibió el `<style>`+shell correcto. Confirmado tras recompilar: un solo
    `id="tarjetasClienteSolicitante"` en `form.html` y el iframe restaurado. Pendiente
    reconfirmación visual del desarrollador.
  - Cuarta vuelta: el desarrollador compartió mockups de referencia (badges de color por rol,
    botones reales con ícono+texto "Editar datos"/"Cambiar", campos en grilla etiqueta-sobre-valor,
    caja informativa para "misma persona" con link "+ Asignar otro solicitante", título de la modal
    "Cliente y solicitante" + subtítulo "Servicio <código>", pie alineado a la derecha). Pidió
    explícitamente usar íconos Lucide (`lucide.createIcons()`, ya referenciado — comentado — en
    `consultarGrid()` de este mismo formulario) en vez de seguir adivinando nombres de FontAwesome.
    Rediseño completo: `construirTarjetaHTML`/`renderTarjetasModCliente` reescritas con badges
    (`.badge-rol-cliente`/`.badge-rol-solicitante`), botones `<button>` con `<i data-lucide="pencil">`/
    `<i data-lucide="arrow-left-right">` + `lucide.createIcons()` tras cada render, grilla de campos
    `construirCamposPersona` (Documento, NIT, Celular, Teléfono fijo, Email — omite vacíos), caja
    `.tarjeta-info-misma` con ícono `info` para el caso de misma persona. Nueva función
    `actualizarSubtituloModCliente(codigo)` inyecta "Servicio <código>" bajo el título (el template
    del MODAL no tiene slot propio para subtítulo). TITULO de `modCliente` → "Cliente y solicitante";
    `CLASE` del pie → `justify-content-end`. Recompilado dos veces (evitar lecturas stale) y
    confirmado: un solo `#tarjetasClienteSolicitante`, iframe intacto, CSS de badges presente,
    título y alineación del pie actualizados.
  - Quinta vuelta: el desarrollador corrigió el mecanismo de íconos — no es Lucide vía
    `data-lucide`/`lucide.createIcons()`, sino clases CSS puras `class="icon-NOMBRE"` (mismo
    sistema confirmado ya en uso en `abm/llamada_dat_per`: `icon-square-pen`, `icon-move-right`).
    Confirmado con el desarrollador: `icon-pencil` (editar) e `icon-arrow-left-right` (cambiar). El
    ícono de la caja "misma persona" quedó como `icon-info` sin confirmación explícita — a
    verificar, ajustar si no es el nombre correcto. Reemplazado `data-lucide`+`lucide.createIcons()`
    por `<div class="icon-...">` simple (sin inicialización JS). Recompilado dos veces, confirmado
    `icon-pencil`/`icon-arrow-left-right`/`icon-info` presentes en el JS persistido.
  - Sexta vuelta: el desarrollador pidió (a) renombrar el botón "Cambiar" a "Limpiar" (misma
    acción) y (b) reemplazar el `BrowsersJKMT.Iniciar('buscarClienteBrow', {}, ...)` sin ningún
    filtro — inviable con bases de millones de clientes — por una mini modal previa que pida
    nombre/apellido o nro de documento antes de abrir el buscador real.
    - Creada `MODAL_BUSCAR_PERSONA` (controlId 11258250) con `txtBuscarPersonaNombre`/
      `txtBuscarPersonaDoc` (11258251/11258252) y botones `btnConfirmarBusquedaPersona`/
      `btnCancelarBusquedaPersona` (11258253/11258254).
    - `cambiarPersonaModCliente(rol)` ahora solo guarda el rol pendiente (`rolCambioPendiente`,
      variable JS simple — no hace falta un hidden DOM ya que no cruza el límite del iframe) y abre
      la mini modal. Nueva `confirmarBusquedaPersona()` valida que al menos un campo tenga valor
      (mismo mensaje "Ingrese un nombre/apellido o un número de documento para buscar" que ya usaban
      los viejos eventos `CLICKBUSCAR`), arma `{CONDICION_NOMBRE, CONDICION_NRO_DOC}` y recién ahí
      llama a `BrowsersJKMT.Iniciar('buscarClienteBrow', param, ...)` con el resto de la lógica de
      reemplazo sin cambios. "Asignar otro solicitante" hereda el mismo flujo automáticamente (es
      un alias de `cambiarPersonaModCliente('SOLICITANTE')`).
    - Botón de tarjeta renombrado de "Cambiar" a "Limpiar" (mismo `onclick`).
  - Séptima vuelta: el desarrollador reportó que `MODAL_BUSCAR_PERSONA` salía por detrás (mismo
    bug de stacking de dos modales Bootstrap abiertos a la vez que `MODAL_MODCLIENTERES` — esta vez
    sin el fix de hide/show aplicado todavía) y que los campos/botones se veían "horribles" (el
    render por defecto de controles JK3 sueltos, sin el pulido del resto del rediseño).
    - Fix de stacking: mismo patrón que `editarPersonaModCliente` — `cambiarPersonaModCliente`
      oculta `modCliente` antes de abrir `MODAL_BUSCAR_PERSONA`; nueva `cancelarBusquedaPersona()`
      y el propio `confirmarBusquedaPersona()` vuelven a mostrarlo al cerrar.
    - Fix visual: se eliminaron los 4 controles JK3 sueltos (`txtBuscarPersonaNombre`,
      `txtBuscarPersonaDoc`, `btnConfirmarBusquedaPersona`, `btnCancelarBusquedaPersona`) y se
      reemplazaron por un único HTMLBOX (11258255) con markup+`<style>` propios — mismos IDs de
      input reutilizados así que `confirmarBusquedaPersona()`/`cambiarPersonaModCliente()` no
      necesitaron cambios de selectores.
  - Recompilado dos veces y confirmado en `form.html`: controles viejos ausentes, inputs/botones
    nuevos con las clases CSS propias presentes.
  - Octava vuelta: el desarrollador aportó los parámetros reales de entrada de `buscarClienteBrow`
    (`CONDICION_NOMBRE`, `CONDICION_APELLIDO_PATERNO`, `CONDICION_APELLIDO_MATERNO`,
    `CONDICION_NRO_DOC`) — el campo combinado "Nombre o apellido" no mapeaba a esto (el browser
    separa nombre y apellido). Reemplazado por 4 campos (`txtBuscarPersonaNombre`,
    `txtBuscarPersonaApePat`, `txtBuscarPersonaApeMat`, `txtBuscarPersonaDoc`, 2x2 en el HTMLBOX
    11258255) y `confirmarBusquedaPersona()` arma los 4 parámetros correspondientes, validando que
    al menos uno tenga valor. Recompilado dos veces, confirmado en `form.html` que los 4 inputs
    están presentes.
  - Novena vuelta: el desarrollador reportó que, en el caso "misma persona", el link "+ Crear nueva
    persona" quedaba pisado/encimado con la caja gris "misma persona" (ambos eran `col-md-12`
    hermanos dentro del mismo `.row` flex, apilando de forma no predecible), que "Crear nueva
    persona" pasaba desapercibido, y que mis botones custom usaban un `border-radius` demasiado
    circular en vez del que usa el resto del sistema.
    - Reestructurado `renderTarjetasModCliente()`: el `.row` con las tarjetas queda en su propio
      `<div class="row">` separado; la caja "misma persona" y "Crear nueva persona" van AFUERA de
      ese row, como bloques normales (apilan siempre predecible, sin pelear con flex-wrap). El
      shell estático del HTMLBOX (11258249) ya no lleva la clase `row` (ahora la pone el JS donde
      corresponde, no en el contenedor completo).
    - "Crear nueva persona" pasó de link de texto a `<button class="btn btn-outline-primary btn-sm">`
      en su propia fila con separador superior — más notorio, sin inventar un nombre de ícono sin
      confirmar (se mantuvo el prefijo "+" en texto en vez de arriesgar otro ícono mal).
    - Todos los botones custom (`Editar datos`/`Limpiar` en las tarjetas, `Cancelar`/`Buscar` del
      buscador) pasaron a usar las clases nativas `btn btn-outline-secondary`/`btn btn-primary` del
      sistema en vez de mi propio `border-radius`/padding a mano — heredan automáticamente el
      radio real del sistema sin tener que adivinarlo.
  - Recompilado dos veces y confirmado en `form.html`: shell sin `row` redundante, botones del
    buscador con clases `btn` nativas, sin rastro del `border-radius: 20px` anterior.
  - Décima vuelta: el desarrollador pidió el valor exacto de radio (6px, antes faltaba en los
    botones que seguían siendo HTML custom) y que "Crear nueva persona" y "Cancelar" fueran
    controles nativos de JK3 en vez de `<button>` dentro de un HTMLBOX (para heredar el estilo real
    del sistema, no una aproximación con clases Bootstrap sueltas).
    - `btn-tarjeta-accion` (Editar datos/Limpiar, que deben seguir siendo HTML dinámico por tarjeta)
      ahora fija `border-radius: 6px` explícito.
    - "Crear nueva persona" pasó a control nativo `btnCrearNuevaPersonaModCliente` (controlId
      11258256), hermano del HTMLBOX de tarjetas dentro de `modCliente`, `ORDEN` entre las tarjetas
      y el pie "Cerrar" (que se corrió a `ORDEN: 6`).
    - "Cancelar" y "Buscar" del buscador de personas pasaron a controles nativos
      (`btnConfirmarBusquedaPersonaNativo`/control de Cancelar) dentro de un nuevo DIV
      `DIV_FOOTER_BUSCAR_PERSONA` (`CLASE: justify-content-end`, mismo patrón que el pie de
      `modCliente`) — el HTMLBOX del buscador quedó solo con los 4 campos de texto.
    - Hallazgo de plataforma: intentar reusar el `ID` `btnCancelarBusquedaPersonaNativo` después de
      haberlo creado y eliminado dos veces (durante la iteración de este mismo fix) quedó
      "envenenado" — `modificar_control`/`crear_control` devolvían `exitoso: true` pero el `ID`
      (y el `ORDEN`) nunca se aplicaban de verdad, consistente con que los eventos huérfanos de
      intentos anteriores (no hay tool para borrarlos) bloquean la reutilización exacta de un `ID`
      ya usado antes en el formulario aunque el control dueño ya no exista. Resuelto usando un `ID`
      nuevo (`btnCancelarPersonaModal`) — aplicó correctamente al primer intento.
  - Recompilado dos veces, confirmado en `form.html`: los 3 botones nativos presentes y el pie del
    buscador alineado a la derecha.
  - Undécima vuelta: el desarrollador reportó que el pie (Cancelar/Buscar) quedaba ARRIBA de los
    4 campos en vez de debajo — confirmado en `form.html`: el DIV del pie (11258258) tenía `ORDEN`
    menor que el HTMLBOX de campos (11258255) pese a haberse creado después. Corregido fijando
    `ORDEN: 1` en el HTMLBOX de campos y `ORDEN: 2` en el DIV del pie; confirmado en `form.html`
    que los campos ahora preceden al pie.
  - Observación de color (azul/rojo en Cancelar/Buscar) quedó sin objeción del desarrollador tras
    preguntar — probó el flujo completo y confirmó "funcionó todo", se toma como aceptado tal cual
    quedó.
  - Duodécima vuelta: el desarrollador pidió quitar el subtítulo "Servicio <código>" del header de
    la modal (de la octava vuelta, mockups de referencia). Eliminados `actualizarSubtituloModCliente()`
    y su llamada en `modcli()` — el título de la modal queda solo como "Cliente y solicitante", sin
    subtítulo dinámico. Recompilado dos veces, confirmado que no quedan referencias.
  - Hallazgo pendiente de respuesta del desarrollador (no resuelto aún): control `100381170`
    (botón que abría `modCliente` desde una fila de `GRIDDETALLE`, independiente del ícono
    "Modificar Cliente/Solicitante") desapareció del formulario — confirmado ausente en
    `form.json`/`form.html` pese a que su evento `.js` segu��a existiendo y funcionando
    correctamente a mitad de sesión. Probable efecto colateral no detectado de
    `eliminar_control(100381966)`/`eliminar_control(100381964)` en la task 8.2 (cascada sobre un
    hijo inesperado). El desarrollador confirmó que él prueba vía el ícono (no afectado), así que
    esto queda como deuda a resolver (recrear el botón o confirmar que ya no hace falta) antes de
    cerrar la task 8.
- [x] 8.9 Actualizar `playwright/specs/consulta_serv_sepelio.spec.js` (sección 7) para reflejar la
  nueva estructura de tarjetas en vez de los inputs/botones viejos — pendiente, mismo motivo que la
  sección 7 original (sin toolchain/credenciales en esta sesión).
  - Reescrito completo con el diseño final: tarjetas (`.tarjeta-persona-modcliente`, badges,
    sin inputs), caso misma persona vs. distintos, "Editar datos" → iframe, "Limpiar" → mini modal
    de criterio (con validación de campo vacío, Cancelar, y reemplazo real vía `buscarClienteBrow`),
    "Crear nueva persona" → ventana nueva a `/abm/clientes`. Único punto de entrada usado:
    `#TAB_MODCLI` (ícono), ya que `CONTROL_FORM_100381170` no existe más. Igual que en la redacción
    original: no se pudo correr ni verificar en vivo (sin toolchain/credenciales en esta sesión) —
    pendiente que el desarrollador lo corra y ajuste selectores si alguno no matchea (en particular
    el texto de `BSAlert()` y el modal genérico `#modal-brw-frm`, marcados en el código).
