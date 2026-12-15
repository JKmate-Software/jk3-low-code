## 1. Scripts de BD (preguntar ubicación antes de escribirlos)

Estos 9 procedures son consumidos cada uno por más de un formulario (ver `proposal.md` -- Impact),
por lo que la ubicación en `db-scripts/<NombreFormulario>/pendientes/` es ambigua (caso contemplado
en `db-scripts/README.md`). Antes de escribir cualquier script de este grupo, preguntarle al
desarrollador en qué carpeta de `db-scripts/` ubicarlos (una carpeta común, o repetir el script en
la carpeta de cada formulario consumidor) -- no asumir.

- [x] 1.1 Confirmar con el desarrollador la ubicación de los scripts de este grupo en `db-scripts/`
      y verificar que la carpeta elegida exista (o crearla) -- confirmado: `db-scripts/USUARIOS/pendientes/`
      (carpeta ya existente, usada antes para scripts de color de perfil)
- [x] 1.2 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_HITOS_TICKET_PORTAL` agregando
      `FOTO_USUARIO VARCHAR(500)` al final del `RETURNS` y `U.FOTO_USUARIO` al final de la
      proyección del `SELECT`/`INTO` existente, y verificar que el script compila mentalmente
      contra el DDL actual (sin reordenar columnas existentes) -- `db-scripts/USUARIOS/pendientes/foto-usuario-hitos-ticket-portal.sql`
- [x] 1.3 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_USUARIOS_COLOR_PERFIL` agregando
      `FOTO_USUARIO` al final del `RETURNS`, mismo criterio que 1.2 -- `db-scripts/USUARIOS/pendientes/foto-usuario-usuarios-color-perfil.sql`
- [x] 1.4 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_USUARIO_JK3` agregando `FOTO_USUARIO` al
      final del `RETURNS` (sin consumidor JS detectado, se agrega por consistencia de contrato) -- `db-scripts/USUARIOS/pendientes/foto-usuario-usuario-jk3.sql`
- [x] 1.5 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_AGENDAS_TICKET_ADMIN` agregando
      `FOTO_USUARIO` al final del `RETURNS`, mismo criterio que 1.2 -- `db-scripts/USUARIOS/pendientes/foto-usuario-agendas-ticket-admin.sql`
      (incluye `FOTO_USUARIO = NULL` en la rama "sin agenda", mismo patrón que `COLOR_PERFIL_JK`)
- [x] 1.6 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_DESARROLLADORES` agregando
      `FOTO_USUARIO` al final del `RETURNS`, mismo criterio que 1.2 -- `db-scripts/USUARIOS/pendientes/foto-usuario-desarrolladores.sql`
      (proyecta `U.FOTO_USUARIO` del join a `USUARIOS` ya existente vía `COD_DESARROLLADOR`)
- [x] 1.7 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_MENSAJES_ASIGNACION` agregando
      `FOTO_USUARIO` al final del `RETURNS`, mismo criterio que 1.2 -- `db-scripts/USUARIOS/pendientes/foto-usuario-mensajes-asignacion.sql`
      (COLOR_PERFIL_JK sale de DESARROLLADORES, no de USUARIOS directo -- confirmado con el
      desarrollador agregar una subquery correlacionada a USUARIOS por COD_DESARROLLADOR, ver
      comentario en el script)
- [x] 1.8 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_TAREAS_ASOCIADAS` agregando
      `FOTO_USUARIO` al final del `RETURNS`, mismo criterio que 1.2 -- `db-scripts/USUARIOS/pendientes/foto-usuario-tareas-asociadas.sql`
      (mismo caso que 1.7: subquery correlacionada adicional, confirmada con el desarrollador)
- [x] 1.9 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_COLOR_PERFIL_USUARIO` agregando
      `FOTO_USUARIO` al final del `RETURNS` (sin consumidor JS detectado, se agrega por
      consistencia de contrato) -- `db-scripts/USUARIOS/pendientes/foto-usuario-color-perfil-usuario.sql`
- [x] 1.10 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_PEND_X_RESP` agregando `FOTO_USUARIO`
      al final del `RETURNS`, mismo criterio que 1.2 -- `db-scripts/USUARIOS/pendientes/foto-usuario-pend-x-resp.sql`
      (se agrega `UD.FOTO_USUARIO` también al `GROUP BY`)
- [x] 1.11 Mostrarle al desarrollador los 9 scripts completos y esperar confirmación explícita
      antes de ejecutar ninguno (ningún DDL se corre sin esa confirmación) -- confirmado
- [x] 1.12 Tras la confirmación, ejecutar cada script vía `query_database` y mover el archivo a
      `aplicados/` con prefijo `AAAAMMDD-` (o, si el agente no puede ejecutarlo, pedirle al
      desarrollador que lo corra y mover el archivo recién cuando confirme que lo aplicó) --
      `query_database` rechaza DDL directo (tool-level); el desarrollador los corrió manualmente y
      confirmó. Verificado contra `RDB$PROCEDURE_PARAMETERS`: los 9 procedures tienen `FOTO_USUARIO`
      como última columna del `RETURNS`. Los 9 scripts se movieron a
      `db-scripts/USUARIOS/aplicados/20261211-*.sql`

## 2. JS consumidor -- agendaEventoTickets

- [x] 2.1 **NO APLICA** -- auditado `eventos/170421186-FORM_SCRIPTS.js`: el único uso de
      `PROC_GET_HITOS_TICKET_PORTAL` en este formulario es para extraer `TEXTO_HITO` del primer
      mensaje de cliente y completar `descripcionTicket` (línea ~892), sin renderizar ningún
      avatar/color/iniciales. No existe ningún `COLOR_PERFIL_JK`/`avatar`/`getIniciales` en todo el
      formulario (`eventos/`, `dependencias.json`). La capability
      `agendaEventoTickets/avatar-foto-perfil-hitos-ticket` no tiene código real que modificar --
      confirmado con el desarrollador, se marca como no aplicable (ver nota en `proposal.md` y en
      el spec de la capability)

## 3. JS consumidor -- detalleTicket

- [x] 3.1 En los eventos `FORM_ONLOAD`/`FORM_SCRIPTS` de `abm/detalleTicket`, actualizar el chat de
      mensajes para invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a
      `COLOR_PERFIL_JK`) -- `eventos/170421168-FORM_SCRIPTS.js`, función `construirMensaje`, avatar
      del chat. `construirAvatarUsuario(2, ...)` reproduce exactamente el mismo diseño de 38px que
      ya tenía (tamaño 2 = chat de detalleTicket, por diseño de la función). Se eliminó
      `obtenerIniciales` (quedó sin usos tras este cambio, `construirAvatarUsuario` calcula las
      iniciales internamente).
- [x] 3.2 En el evento `FORM_SCRIPTS` de `abm/detalleTicket`, actualizar el panel de agendas para
      invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a `COLOR_PERFIL_JK`) --
      función `cargarInformacionAgenda`. El círculo original medía 26px (sin tamaño predefinido
      equivalente en `construirAvatarUsuario`) -- se usó tamaño 1 (30px), el más cercano; diferencia
      de 4px, cambio cosmético menor

## 4. JS consumidor -- detalleTicketInterno

- [x] 4.1 En los eventos `FORM_ONLOAD`/`FORM_SCRIPTS` de `abm/detalleTicketInterno`, actualizar el
      chat de mensajes para invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a
      `COLOR_PERFIL_JK`) -- `eventos/170421176-FORM_SCRIPTS.js`, función `construirMensaje`.
      `construirAvatarUsuario(2, ...)`, se eliminó `obtenerIniciales` (sin otros usos)
- [x] 4.2 **NO APLICA** -- auditado `eventos/170421176-FORM_ONLOAD.js:42-49`: el único uso de
      `PROC_GET_USUARIOS_COLOR_PERFIL` en este formulario es extraer el `COLOR_PERFIL_JK` del
      propio usuario logueado para `window.chatTicketColorActual` (color del indicador "escribiendo"
      en vivo vía socket), sin renderizar ningún selector/listado de usuarios. No existe ningún
      `<select>` ni listado con avatar que consuma este procedure. Mismo criterio ya confirmado para
      la task 2.1 -- se marca como no aplicable (ver nota en `proposal.md` y en el spec de la
      capability)
- [x] 4.3 En el evento `FORM_SCRIPTS` de `abm/detalleTicketInterno`, actualizar el panel de agendas
      para invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a `COLOR_PERFIL_JK`) --
      función `cargarInformacionAgenda`, mismo criterio que detalleTicket 3.2 (tamaño 1, 30px en vez
      de los 24px originales)
- [x] 4.4 **NO APLICA** -- auditado `eventos/170421176-FORM_SCRIPTS.js`, función `recargarTareas`
      (~línea 1574): las tareas asociadas se pintan con `FuncionesGrillas.llenarGrilla("GRID_TAREAS",
      resultados)`, una grilla con columna `RESPONSABLE` de solo texto (`form.json`), sin columna de
      avatar/color ni evento `ONPINTARCELDA`. No hay ningún avatar que actualizar. Mismo criterio ya
      confirmado para 2.1/4.2 -- se marca como no aplicable

## 5. JS consumidor -- misTareas

- [x] 5.1 **NO APLICA** -- auditado `form.json`/`form.html`: `CONTROL_FORM_17042369`,
      `CONTROL_FORM_17042370` y `selDesDerivar` son `<select>` nativos (`COD_TIPO_CONTROL` 17/2)
      poblados directo por `DATASET` (`SELECT * FROM PROC_GET_DESARROLLADORES`, `CAMPO_CLAVE_DATASET`/
      `CAMPO_DESC_DATASET`), sin ningún JS de renderizado propio -- no hay evento que pintar.
      `api/jkselect.js` tampoco soporta templates HTML custom por opción (sin `<img>`/avatar posible
      en un `<option>` nativo). Mismo criterio ya confirmado para 2.1/4.2/4.4 -- se marca como no
      aplicable
- [x] 5.2 En el evento `FORM_SCRIPTS` de `abm/misTareas`, actualizar el panel de agendas para
      invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a `COLOR_PERFIL_JK`) --
      función `cargarInformacionAgenda`, tamaño 1 (30px en vez de 26px original)
- [x] 5.3 En el evento `FORM_SCRIPTS` de `abm/misTareas`, actualizar los mensajes de asignación
      para invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a `COLOR_PERFIL_JK`) --
      función `recargarMensajes`, tamaño 2 (38px, igual). Se pierde el detalle cosmético
      `outline:3px solid #f8f9fa` del círculo original (no soportado por `construirAvatarUsuario`)
- [x] 5.4 En el evento `FORM_SCRIPTS` de `abm/misTareas`, actualizar las tareas asociadas para
      invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a `COLOR_PERFIL_JK`) --
      función `cargarPendientes`, tamaño 2 (38px, igual)

## 6. JS consumidor -- altaDesarrolladores, dashboardDetallexDesarrollador, Mensajes_Asignacion

- [ ] 6.1 En el evento `FORM_SCRIPTS` de `abm/altaDesarrolladores`, actualizar el listado de
      desarrolladores para invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a
      `COLOR_PERFIL_JK`)
- [x] 6.2 **NO APLICA** -- auditado `form.json`/`form.html`: `COMBO_DESARROLLADOR`
      (`COD_PROCESO_SISTEMA_CONTROL` 170772709) es un `<select>` nativo (`SELECT AJAX`) poblado por
      `DATASET` directo a `PROC_GET_DESARROLLADORES`, sin JS de renderizado propio -- mismo caso que
      5.1 en `misTareas`. Se marca como no aplicable
- [ ] 6.3 En el evento `FORM_SCRIPTS` de `abm/Mensajes_Asignacion`, actualizar el listado de
      mensajes para invocar `construirAvatarUsuario` pasando `FOTO_USUARIO` (fallback a
      `COLOR_PERFIL_JK`)

## 7. JS consumidor -- dashboardTicketsInterno (MODIFIED)

- [x] 7.1 En `eventos/170421174-FORM_SCRIPTS.js`, función `pendientesPorResponsable(datos)`,
      priorizar `FOTO_USUARIO` sobre `COLOR_PERFIL_JK` + iniciales -- **corregido a pedido explícito
      del desarrollador**: se reemplazó la implementación manual (y la función local
      `getIniciales`, eliminada por quedar sin uso) por `construirAvatarUsuario(1, ...)`, el
      componente compartido de la Plantilla. Efecto secundario aceptado: el caso "sin asignar" ya
      no muestra `"-"`, muestra iniciales genéricas (ver nota en el spec de la capability)

## 8. JS consumidor -- pruebaAdjuntos (sin capability, por consistencia)

- [x] 8.1 **NO APLICA** -- auditado todo `eventos/*.js` de `abm/pruebaAdjuntos` en este checkout: la
      única llamada a webservice en todo el formulario es `PROC_INS_MENSAJE_CHAT_PRUEBA` (insert, no
      relacionado). Ninguno de los 5 procedures mencionados (`PROC_GET_HITOS_TICKET_PORTAL`,
      `PROC_GET_USUARIOS_COLOR_PERFIL`, `PROC_GET_AGENDAS_TICKET_ADMIN`, `PROC_GET_DESARROLLADORES`,
      `PROC_GET_TAREAS_ASOCIADAS`) se invoca realmente -- están declarados en `dependencias.json`
      pero no wireados a ningún evento. El color de perfil que sí se usa (chat de prueba) sale
      directo de `_usuario.COLOR_PERFIL_JK` (sesión), no de estos procs. Los eventos
      `PERFIL_FOTO_*` (subida de foto propia) existen pero están vacíos en este checkout. Se marca
      como no aplicable, sin cambio de código asociado

## 11. Indicador "escribiendo" en vivo -- detalleTicket/detalleTicketInterno (pedido explícito
    durante la implementación, fuera del alcance original)

- [x] 11.1 En `detalleTicket` y `detalleTicketInterno`, agregar `window.chatTicketFotoActual` junto
      a `window.chatTicketColorActual` (resuelto en `FORM_ONLOAD` desde `PROC_GET_USUARIOS_COLOR_PERFIL`
      en `detalleTicketInterno`; `null` fijo en `detalleTicket` -- los clientes no tienen
      `FOTO_USUARIO`, ese campo es de `USUARIOS`)
- [x] 11.2 Agregar el campo `foto` al payload de los 3 puntos de envío del socket "escribiendo"
      (`BLUR`, `KEYUP`, `FORM_SCRIPTS`) en ambos formularios
- [x] 11.3 En `chatTicketActualizarListaEscribiendo`/`chatTicketActualizarIndicadorEscribiendo`
      (duplicadas en cada formulario, sin mecanismo de import entre eventos JS), priorizar `foto`
      sobre color+iniciales del primer usuario activo, igual criterio que el resto del change
- [x] 11.4 Compilar y verificar ambos formularios (`170421168`, `170421176`) -- `exitoso: true`

## 12. Tarjetas del kanban -- misTareas (pedido explícito durante la implementación, fuera del
    alcance original)

- [x] 12.1 Auditar `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` -- ambos obtienen
      `COLOR_PERFIL_JK_ACTUAL`/`COLOR_PERFIL_JK_RESP` de `DESARROLLADORES` (no de `USUARIOS`
      directo), igual caso que `PROC_GET_MENSAJES_ASIGNACION`/`PROC_GET_TAREAS_ASOCIADAS`: se agregan
      `FOTO_USUARIO_ACTUAL`/`FOTO_USUARIO_RESP` vía subquery correlacionada a `USUARIOS` por
      `COD_DESARROLLADOR`, mismo patrón que ya usan esos procs para el nombre. En `GET_ACTUAL_HORARIOS_DES`
      no se detectó consumidor visual real en `misTareas` (solo lógica de negocio: contador de tareas
      activas, timer) -- se agrega igual por consistencia de contrato, a pedido explícito del
      desarrollador
- [x] 12.2 Escrito en `db-scripts/USUARIOS/pendientes/` (misma carpeta común que el resto del
      change, no `db-scripts/misTareas/` -- corregido a pedido del desarrollador), confirmación
      explícita obtenida antes de ejecutar
- [x] 12.3 El desarrollador los ejecutó manualmente y confirmó -- verificado contra
      `RDB$PROCEDURE_PARAMETERS` y movidos a `db-scripts/USUARIOS/aplicados/20261211-*.sql`
- [x] 12.4 En `eventos/170421183-FORM_SCRIPTS.js`, función `avatarConNombre` (línea ~2144) y sus 2
      usos (`RESPONSABLE`/`DESARROLLADOR` de la vista de grilla por columna), extendida con un
      tercer parámetro `foto` -- usa `construirAvatarUsuario(1, foto || color, nombre)` en vez de la
      implementación manual (se eliminó `getIniciales`, sin otros usos)
- [x] 12.5 Avatar de línea ~1055 (tarjeta del kanban, `COLOR_PERFIL_JK_ACTUAL`/`DESARROLLADOR_ACTUAL`
      de `GET_ASIGNACION_DESARROLLADORES`) actualizado con `construirAvatarUsuario(1, ...)` -- mismo
      proc, mismo dato
- [x] 12.6 Compilar y verificar `misTareas` (`170421183`) -- `exitoso: true`
- [x] 12.7 Testing: extendido `misTareas.spec.js` con el caso de foto de perfil en la card del
      kanban (`GET_ASIGNACION_DESARROLLADORES` con `FOTO_USUARIO_ACTUAL`) -- correr pendiente junto
      con el resto de los specs nuevos/modificados (ver 10.3)

## 9. Compilación

- [x] 9.1 Tras cada tanda de ediciones de evento `.js` en un formulario, correr
      `compilar_y_previsualizar` para ese formulario y confirmar `exitoso: true` antes de pasar al
      siguiente formulario -- hecho incrementalmente para `170421168` (detalleTicket),
      `170421176` (detalleTicketInterno), `170421183` (misTareas) y `170421174`
      (dashboardTicketsInterno), todos `exitoso: true`

## 10. Testing automatizado (Playwright)

- [x] 10.1 Actualizar `playwright/specs/plantilla-avatar-circular-compartido.spec.js` si hiciera
      falta (no debería cambiar -- el contrato de `construirAvatarUsuario` no se modifica) --
      confirmado, sin cambios necesarios
- [x] 10.2 Crear/actualizar un spec por formulario tocado que mockee el webservice correspondiente
      devolviendo un registro con `FOTO_USUARIO` cargado y otro sin ella, y verifique que el
      avatar resultante contiene `<img>` en el primer caso y el color+iniciales en el segundo --
      extendidos: `detalleTicket.spec.js` (chat + agenda), `detalleTicketInterno.spec.js` (chat +
      agenda), `misTareas.spec.js` (agenda, otras tareas, mensajes de asignación, card del kanban),
      `dashboardTicketsInterno.spec.js` (`pendientesPorResponsable`). No aplica (sin código real que
      cubrir, ver secciones 2/4/5/6 de este archivo): `agendaEventoTickets.spec.js`,
      `dashboardDetallexDesarrollador.spec.js`. Bloqueados (formulario no montado, ver 6.1/6.3):
      `altaDesarrolladores.spec.js`, `Mensajes_Asignacion.spec.js`
- [x] 10.3 Correr solo los specs nuevos/modificados de este punto (nunca la suite completa) y
      confirmar que pasan, con confirmación previa del desarrollador antes de ejecutar la corrida --
      confirmado. Los 4 specs tocados (`detalleTicket`, `detalleTicketInterno`, `misTareas`,
      `dashboardTicketsInterno`) pasan ejecutados de forma aislada (`--workers=1` cada uno; correrlos
      los 4 juntos produjo flakiness por concurrencia/carga, no bugs reales -- confirmado
      reproduciendo cada fallo aislado). **Hallazgo colateral (bug preexistente, fuera de alcance de
      este change):** el test ya existente `misTareas.spec.js:3903` ("con otras tareas asociadas...")
      también falla por su cuenta -- su fixture usa `NRO_TICKET: null` pero `cargarPendientes()`
      corta temprano cuando `codReclamo` es falsy (`verDetalleTarea`: `codReclamo = tarea.NRO_TICKET
      ? ... : ""`), así que nunca pide `PROC_GET_TAREAS_ASOCIADAS` -- la combinación de esa fixture
      es lógicamente inconsistente (una tarea sin ticket no puede tener "otras tareas del mismo
      ticket"). No se tocó ese test preexistente (fuera de alcance); mis tests nuevos usan un
      fixture propio con `NRO_TICKET` real para no depender de esa combinación rota
