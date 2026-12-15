## 1. Relevamiento en `detalleTicketInterno`

- [x] 1.1 Ubicar en `detalleTicketInterno` (`170421176`) el/los evento(s) JS que hoy abren el modal de
      "vincular tarea nueva" (`#modal-vincular-tarea-nueva`, botón `#BTN_VINCULAR_TAREA_NUEVA` — no es
      un control JK3, se arma por JS dinámico, no aparece en `form.json`), confirmando el handler
      exacto a editar vía `query_database` sobre `PROCESOS_SISTEMAS_EVENTOS`/
      `PROCESOS_SIS_CONTROL_EVENTOS`. (Nota: `tomar_formulario_inspeccion` NO aplica acá — es de solo
      lectura y bloquearía cualquier escritura posterior; no hace falta "tomar" el formulario para
      editarlo con las tools de estructura/eventos.)
      **Hallazgo**: el control `#BTN_VINCULAR_TAREA_NUEVA` (evento `BTN_VINCULAR_TAREA_NUEVA_CLICK`,
      `170772557`) ya no existe en `form.html` — el botón real es `#btn-vincular-tarea-nueva-header`
      (movido al header del panel), con un handler **duplicado a mano** en `FORM_ONLOAD.js` (líneas
      ~116-139) que repite el mismo reset de campos. Se editaron ambos (mismo patrón ya usado en el
      código para `BTN_VINCULAR_TAREA_CLICK`/`btn-vincular-tarea-header`), agregando en los dos la
      llamada a una función compartida nueva `precargarDatosTicketEnVincularTareaNueva()` (en
      `FORM_SCRIPTS.js`) para no duplicar la lógica de precarga.
- [x] 1.2 Revisar `dependencias/dependencias.json` del formulario y confirmar si el webservice/
      procedure que expone `TITULO`, `PEDIDO_NORMALIZADO`, `PRIORIDAD` y el usuario asignado
      (`DET_RECLAMOS_USUARIOS.COD_USUARIO_DESTINO`) del ticket ya está linkeado o si esos datos ya
      están disponibles en variables/DOM de la pantalla. Si falta linkear alguna dependencia nueva,
      mostrar tabla con el detalle y pedir confirmación explícita al desarrollador antes de linkear
      (regla de `CLAUDE.md`, nunca automático).
      **Resultado**: `PROC_GET_INFO_TICKET_PORTAL` (ya linkeado) devuelve `TITULO_TICKET`,
      `PEDIDO_NORMALIZADO`, `PRIORIDAD` y `COD_USUARIO_ASIGNADO`/`ASIGNADO_A` (el join real es contra
      `DET_RECLAMOS_CLIENTES`, no `DET_RECLAMOS_USUARIOS` como asumía `design.md` — mismo dato de
      negocio, nombre de tabla distinto). No hace falta linkear ninguna dependencia nueva. Pero
      `COD_USUARIO_ASIGNADO` es la PK de `USUARIOS`, no de `DESARROLLADORES` (que es lo que espera el
      combo `#selDesVinc`) — no hay columna directa para ese mapeo en el SP. Se preparó un script
      aditivo (`db-scripts/detalleTicketInterno/pendientes/agregar-cod-desarrollador-asignado-proc-get-info-ticket-portal.sql`)
      para agregar `COD_DESARROLLADOR_ASIGNADO` reusando el JOIN a `USUARIOS` ya existente en el SP
      (`USUARIOS.COD_DESARROLLADOR` ya es FK a `DESARROLLADORES`) — pendiente de confirmación explícita
      del desarrollador antes de ejecutarlo (ver sección 3).

## 2. Precarga de campos en el modal de "vincular tarea nueva"

- [x] 2.1 Editar el evento JS existente (identificado en 1.1) para precargar el campo de nombre con
      `[Ticket: <NRO_TICKET>] <TITULO>` al abrir el modal, dejándolo editable. Verificación: abrir el
      modal desde un ticket con título cargado y confirmar que el nombre aparece ya armado.
      Implementado en `precargarDatosTicketEnVincularTareaNueva()` (`FORM_SCRIPTS.js`) usando
      `estadoActual.tituloTicket` (ya cargado por `cargarInformacionTicket`). Falta probar en vivo
      (task 4.2).
- [x] 2.2 Precargar el campo de descripción con `RECLAMOS.PEDIDO_NORMALIZADO`; si viene vacío/null,
      usar el primer mensaje del ticket como fallback. Verificación: probar con un ticket con pedido
      normalizado y con uno sin pedido normalizado (pero con mensajes), confirmando el fallback.
      Implementado: usa `estadoActual.pedidoNormalizado` si existe; si no, llama
      `PROC_GET_HITOS_TICKET_PORTAL` (ya linkeado, lo usa `recargarMensajes()`) y toma el primer
      hito con `TIPO_HITO === 'MENSAJE'`. Falta probar en vivo (task 4.2).
- [x] 2.3 Precargar el campo de prioridad convirtiendo `RECLAMOS.PRIORIDAD` (texto) a la escala
      numérica de `ASIGNACION_JK3.PRIORIDAD` según la tabla de equivalencia fija de `design.md`
      (`SIN ASIGNAR`→vacío, `BAJA`→1, `MEDIA`→2, `ALTA`→3, `URGENTE`→4, `CRITICA`→5). Verificación:
      probar con al menos un ticket de cada nivel de prioridad y confirmar el valor numérico
      resultante en el combo/campo de prioridad de la tarea.
      Implementado con el mapa `PRIORIDAD_TICKET_A_TAREA` (confirmado contra los valores reales en uso
      en `RECLAMOS.PRIORIDAD` y contra el dataset inline de `#selPrioridadVinc`). Falta probar en vivo
      (task 4.2).
- [x] 2.4 Precargar el campo de desarrollador con el usuario asignado vigente del ticket
      (`COD_USUARIO_DESTINO` de mayor `FECHA_ORDEN` en `DET_RECLAMOS_USUARIOS` para el
      `COD_RECLAMO` actual); si el ticket no tiene usuario asignado, dejar el campo vacío.
      Verificación: probar con un ticket con usuario asignado y con uno sin asignar.
      Script `20261030-agregar-cod-desarrollador-asignado-proc-get-info-ticket-portal.sql` confirmado
      y aplicado por el desarrollador (movido a `aplicados/`); verificado con `query_database` que
      `PROC_GET_INFO_TICKET_PORTAL` ya devuelve `COD_DESARROLLADOR_ASIGNADO`. El JS usa
      `estadoActual.codDesarrolladorAsignado` + `JKSelectInstances["selDesVinc"].selectItem(...)`.
      Falta probar en vivo con un ticket asignado y uno sin asignar (task 4.2).
- [x] 2.5 Confirmar que los 4 campos precargados siguen siendo editables antes de guardar y que
      guardar sin tocarlos ejecuta `SET_ASIGNACION_JK3` con esos valores (más `NRO_TICKET` ya fijado
      por el comportamiento existente). Verificación: guardar sin editar nada y revisar la tarea
      creada en `misTareas`/`GRID_TAREAS`.
      Confirmado en la verificación manual de 4.2: el desarrollador probó el flujo completo contra
      tickets reales y confirmó que funciona.

## 3. Compilación y verificación

- [x] 3.1 Ejecutar `compilar_y_previsualizar` tras la edición del evento y esperar `exitoso: true`
      (obligatorio aunque sea edición directa de un evento ya existente).
      Compilado (`exitoso: true`) tras la tanda de edición de `FORM_ONLOAD.js`,
      `170421176-170772557-BTN_VINCULAR_TAREA_NUEVA_CLICK.js` y `FORM_SCRIPTS.js`. Si el script de BD
      pendiente se aplica más adelante no hace falta recompilar el formulario (no toca JS), solo
      probar en vivo.
- [x] 3.2 Releer en frío el `form.json`/`form.html` de `detalleTicketInterno` buscando el ID puntual
      del control/evento modificado, para confirmar que la compilación reflejó el cambio.
      El código de los eventos de formulario (`FORM_ONLOAD`/`FORM_SCRIPTS`) no se inlinea en
      `form.html` (solo los controles/estructura) — se confirmó releyendo en frío directo contra
      `PROCESOS_SISTEMAS_EVENTOS`/`PROCESOS_SIS_CONTROL_EVENTOS` (`CODIGO_JAVASCRIPT CONTAINING
      'precargarDatosTicketEnVincularTareaNueva'`) que la última revisión de los 3 eventos ya
      contiene el cambio.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): agregar/actualizar
      `playwright/specs/detalleTicketInterno.spec.js` cubriendo los escenarios de la capability
      `detalle_ticket_interno/vinculacion-tarea-interna` que cambian: precarga de nombre/descripción/
      prioridad/desarrollador, fallback de descripción al primer mensaje, desarrollador vacío sin
      usuario asignado, y edición de los campos precargados antes de guardar.
      Se agregaron 3 tests nuevos al describe "vincular tarea nueva". De paso se corrigieron los 3
      tests ya existentes del mismo describe, que usaban el selector obsoleto `#BTN_VINCULAR_TAREA_NUEVA`
      (el control huérfano de 1.1) en vez del botón real `#btn-vincular-tarea-nueva-header` — estaban
      rotos (timeout) desde antes de este change, sin relación con la precarga. Corridos con el
      toolchain externo (`npm test -- specs/detalleTicketInterno.spec.js -g "..."`, acotado a los 6
      tests del describe): **6/6 pasaron**.
- [x] 4.2 Verificación manual: ejercitar el flujo completo contra un ticket real con pedido
      normalizado, prioridad y usuario asignado (y otro sin alguno de esos datos), con confirmación
      explícita del desarrollador (captura o descripción de lo visto) antes de dar la tarea por
      terminada.
      Confirmado por el desarrollador: todo funciona. Se detectó en esta verificación un alcance
      adicional no contemplado en el proposal/design original -- el campo **Empresa**
      (`#selEmpresaVinc`) también debía precargarse, con `COD_CLIENTE_TICKET`/`NOMBRE_CLIENTE_TICKET`
      del ticket (ya expuestos por `PROC_GET_INFO_TICKET_PORTAL`, sin necesidad de otro script de BD).
      Se implementó, se compiló (`exitoso: true`, verificado en frío contra la base) y se actualizaron
      `spec.md` (nuevo campo + scenario de empresa vacía) y los tests de Playwright de 4.1 para
      cubrirlo -- 3/3 tests de precarga vueltos a correr, pasan.

      Segundo alcance adicional pedido por el desarrollador tras la verificación: los campos
      obligatorios del modal (asterisco) tenían que coincidir con `abm/misTareas`
      (`#modal-agregar-tarea`) y usar asterisco rojo. `misTareas` solo exige Nombre, Descripción,
      Desarrollador y Tipo de tarea (`validacionesIniciales()`); `detalleTicketInterno` exigía además
      Responsable, Prioridad y Horas estimadas, con asterisco plano (no rojo). Se corrigieron los 7
      `TITULO` de controles vía `modificar_control` (rojo en los 4 obligatorios, sin asterisco en los
      3 que dejan de serlo) y se reescribió la validación de
      `170421176-170772572-BTN_GUARDAR_VINCULAR_TAREA_NUEVA_CLICK.js` para solo bloquear el guardado
      por esos mismos 4 campos (Responsable/Prioridad/Horas estimadas pasan a enviarse como opcionales,
      igual que en `misTareas` -- confirmado que `SET_ASIGNACION_JK3` acepta esos parámetros `NULL`).
      Compilado (`exitoso: true`) y verificado en frío. `spec.md` y los tests de Playwright
      actualizados (nuevo test "mismos campos obligatorios que misTareas") -- pasa.

      Tercer alcance adicional pedido por el desarrollador: reordenar los campos del modal
      (Nombre, Descripción, Desarrollador, Responsable, Proceso sistema, Prioridad, Empresa, Tipo
      tarea, Horas estimadas, Fecha de compromiso -- mismo orden relativo que
      `abm/misTareas#modal-agregar-tarea`) y sacar el botón "Guardar" de la fila de selects.
      `mover_control` sin `nuevoContenedorPadreId` no reordena hermanos (confirmado -- ver
      `skills/move_control.md`: es solo para re-parentar, el parámetro de posición es poco
      confiable); se usó `modificar_control` + `ORDEN` para reordenar, y se creó un control DIV
      nuevo (`col-md-12`, ID `170772630`) como contenedor del botón, calcado del mismo patrón que
      usa `misTareas` para su propio botón "Guardar" (`CONTROL_FORM_170422482`): el botón queda en su
      propia fila de ancho completo, alineado a la derecha (`col-auto ms-auto`) dentro de ese div --
      el desarrollador había dicho "a la izquierda" pero el ejemplo que pidió seguir (misTareas) lo
      tiene a la derecha; se replicó ese patrón tal cual por consistencia, a confirmar si prefiere
      cambiarlo. Compilado (`exitoso: true`), verificado en frío contra `form.html`, y corridos los 7
      tests del describe "vincular tarea nueva" -- 7/7 pasan (la reorganización no rompió ningún
      locator, todos referencian IDs).
