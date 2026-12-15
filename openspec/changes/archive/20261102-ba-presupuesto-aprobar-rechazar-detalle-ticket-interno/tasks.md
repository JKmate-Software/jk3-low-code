## 1. Dependencias del formulario

- [x] 1.1 Mostrarle al desarrollador una tabla con los webservices `PROC_APR_PRES_TICKET_PORTAL`
      (`COD_METODO_WEBSERVICE` 1704211) y `PROC_RECH_PRES_TICKET_PORTAL` (`COD_METODO_WEBSERVICE`
      1704210) — ya existentes en el catálogo del IDE JK3, usados hoy por `detalleTicket` pero no
      linkeados a `detalleTicketInterno` — y pedir confirmación explícita antes de linkearlos.
- [x] 1.2 Tras la confirmación, linkear ambos webservices a `detalleTicketInterno` (170421176) con
      `linkear_webservice_formulario` y verificar que queden reflejados en
      `dependencias/dependencias.json` del formulario.

## 2. Control modal de confirmación (estructural, vía tools MCP)

- [x] 2.1 Crear en `detalleTicketInterno` (170421176) un control modal nuevo, réplica del
      `#modal-confirmar-presu` de `detalleTicket` (170421168) — mismo markup/clases/IDs internos
      salvo el ID del control raíz si colisiona — usando `crear_control` (nunca editando
      `form.html` a mano). Registrar el `COD_PROCESO_SISTEMA_CONTROL` real que asigna la tool (no
      asumir que coincide con el de 170421168).
      → `COD_PROCESO_SISTEMA_CONTROL` real del modal: `170772633` (`ID` "modal-confirmar-presu").
      HTMLBOX interno: `170772634`. DIV de botones: `170772635`. Botón "Cancelar": `170772636`.
      Botón "Accion": `170772637` (`ID` HTML real: `CONTROL_FORM_170772637`, distinto del
      `CONTROL_FORM_17042343` de 170421168).
- [x] 2.2 Crear el control de confirmación dentro del modal (réplica de `CONTROL_FORM_17042343`) y
      su evento de click con `crear_evento_control`, con el mismo cuerpo que
      `170421168-17042343-CONTROL_FORM_17042343_CLICK.js` (leyendo `estadoActual.codPresupuesto` y
      `#accion-presupuesto` para decidir `aprobarPresupuesto(cod)` vs `rechazarPresupuesto(cod)`).
      → Evento de click creado en el control `170772637` (referencia el propio
      `#CONTROL_FORM_170772637` vía jQuery, no el de 170421168). También se replicó el evento de
      click de "Cancelar" (`170772636`, oculta el modal) análogo a
      `170421168-17042342-CONTROL_FORM_17042342_CLICK.js`.
- [x] 2.3 Ejecutar `compilar_y_previsualizar` y verificar en frío (releyendo el archivo, no el
      estado previo) que el control modal y su evento de click aparecen en el `form.json`/
      `form.html` regenerado de 170421176.
      → `crear_control` agregó los hijos en orden ORDEN distinto al de 170421168 (el DIV de
      botones quedó antes que el HTMLBOX de texto, y "Accion" antes que "Cancelar" dentro del
      DIV); corregido con `mover_control` para que el `form.html` final coincida 1:1 con el orden
      visual de `detalleTicket` (texto → Cancelar → Accion), recompilado y reverificado.

## 3. Lógica JS en FORM_SCRIPTS de detalleTicketInterno

- [x] 3.1 Editar `170421176-FORM_SCRIPTS.js` → extender `cargarPresupuesto(datos)` agregando los
      bloques `btnAprobar`/`btnRechazar` (réplica de los de `170421168-FORM_SCRIPTS.js`, línea
      ~141-150), condicionados por `pres.PUEDE_APROBAR === 1 && estadoActual.puedePresupuestar ===
      true` / `pres.PUEDE_RECHAZAR === 1 && estadoActual.puedePresupuestar === true`, sin tocar el
      layout ya existente de la tarjeta (estado, importe, descarga).
- [x] 3.2 Agregar `abrirConfirmacionPresupuesto(cod, accion)` (réplica 1:1 de
      `170421168-FORM_SCRIPTS.js` líneas 186-205, ajustando el selector del control de confirmación
      al ID real asignado en la tarea 2.2) y verificar manualmente que abre el modal con el
      título/color correctos según la acción.
      → Selector ajustado a `#CONTROL_FORM_170772637` (ID real asignado en 2.2, distinto del
      `#CONTROL_FORM_17042343` de 170421168). Verificación manual del modal queda pendiente del
      desarrollador (ver sección 5).
- [x] 3.3 Agregar `aprobarPresupuesto(cod)` y `rechazarPresupuesto(cod)` (réplica 1:1 de
      `170421168-FORM_SCRIPTS.js` líneas 209-257: mismos webservices `PROC_APR_PRES_TICKET_PORTAL`/
      `PROC_RECH_PRES_TICKET_PORTAL`, mismos parámetros salvo `P_COD_USUARIO_APROBO`/
      `P_COD_USUARIO_RECHAZO = _usuario.COD_USUARIO` del usuario interno logueado) y, en el
      callback de éxito, llamar a `recargarMensajes()`, `recargarInfoTicket()`,
      `recargarPresupuesto()` ya existentes en este formulario.
- [x] 3.4 Agregar un comentario de cabecera en las tres funciones nuevas señalando que son réplica
      de sus pares en `170421168-FORM_SCRIPTS.js` (para que un cambio futuro en una salte a la
      vista de revisar la otra — ver Riesgo en `design.md`).
- [x] 3.5 Tras guardar el `.js`, igual ejecutar `compilar_y_previsualizar` (editar un evento ya
      existente no exime del protocolo de compilación) y confirmar `exitoso: true`.

## 3b. Hallazgo durante implementación: fix de BD en PROC_APR/RECH_PRES_TICKET_PORTAL

- [x] 3b.1 Al probar manualmente, `PROC_APR_PRES_TICKET_PORTAL`/`PROC_RECH_PRES_TICKET_PORTAL`
      devolvían `ERROR_MSG = 'El usuario no esta asociado al cliente del ticket.'` para cualquier
      usuario interno: ambos procedures validan contra `CLIENTES_USUARIOS` (lógica de portal de
      clientes), donde un usuario interno nunca figura. Esto invalida el supuesto de design.md de
      que los procedures se reutilizaban sin modificar su lógica — ver design.md, Decisión
      "Hallazgo durante implementación".
- [x] 3b.2 Redactado el `ALTER PROCEDURE` de ambos (fallback a
      `USUARIOS.PUEDE_PRESUPUESTAR = 1` cuando el usuario no está en `CLIENTES_USUARIOS`, sin
      tocar la firma de ninguno de los dos) en
      `db-scripts/detalleTicketInterno/pendientes/permitir-usuario-interno-aprobar-rechazar-presupuesto.sql`,
      mostrado y confirmado explícitamente por el desarrollador antes de ejecutarlo.
- [x] 3b.3 Ejecutado por el desarrollador manualmente; verificado contra `RDB$PROCEDURES` que el
      fallback quedó aplicado en ambos procedures, y movido el script a
      `db-scripts/detalleTicketInterno/aplicados/20261102-permitir-usuario-interno-aprobar-rechazar-presupuesto.sql`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/detalleTicketInterno.spec.js` con un caso: usuario
      interno con `PUEDE_PRESUPUESTAR = 1` abre un ticket con presupuesto pendiente y ve los
      botones "Aprobar"/"Rechazar/Consultar".
- [x] 4.2 Agregar caso: click en "Aprobar" abre el modal de confirmación con el título/texto
      esperado, y confirmar ejecuta la aprobación (el estado de la tarjeta pasa a "Aprobado").
- [x] 4.3 Agregar caso: click en "Rechazar/Consultar" abre el modal, y confirmar ejecuta el
      rechazo (el estado de la tarjeta pasa a "Rechazado").
- [x] 4.4 Agregar caso: usuario interno sin `PUEDE_PRESUPUESTAR` no ve ningún botón de
      aprobar/rechazar presupuesto, aunque haya un presupuesto pendiente.
      → Este caso expuso una condición de carrera real (no solo del test): `cargarPresupuesto()`
      casi siempre renderiza antes de que `PROC_GET_USUARIOS_PRESUPUESTAN` resuelva el permiso
      real, dejando los botones visibles permanentemente para un usuario sin permiso — ver
      design.md, "Hallazgo durante implementación: condición de carrera...". Corregido cacheando
      `estadoActual.ultimoPresupuestoRaw` en `cargarPresupuesto` y re-renderizando desde el
      callback de permiso. Los 6 tests de esta sección (incluidos dos extra no listados
      originalmente: presupuesto ya resuelto sin botones, y cerrar el modal sin confirmar) corren
      en verde con `npm test -- specs/detalleTicketInterno.spec.js --grep "aprobar/rechazar
      presupuesto"` (solo el describe nuevo, no la suite completa).

## 5. Verificación manual

- [x] 5.1 Con un usuario `PUEDE_PRESUPUESTAR = 1` en la instancia local, confirmar visualmente
      (captura) que el estilo de los botones y el modal en `detalleTicketInterno` es idéntico al
      de `detalleTicket` para el mismo ticket/presupuesto.
      → Confirmado por el desarrollador tras aplicar el fix de la condición de carrera y el
      ALTER PROCEDURE de la sección 3b.
