## 1. Persistencia y algoritmo de asignación (BD)

- [x] 1.1 Confirmar contra el esquema real de la app de tickets/tareas: nombre físico de la tabla de
      usuarios, si ya existe una convención de columna "fija por usuario" a reutilizar, y el nombre
      del SP existente de alta de usuario a modificar (ver Open Questions de design.md). Verificación:
      nombres documentados como comentario en el script SQL del punto 1.2.
      **Resultado:** tabla `USUARIOS`; convención de color existente (`COLOR_FONDO_JK`/
      `COLOR_BARRA_JK`, INTEGER) descartada por no ser hex; no existe SP de alta identificable →
      ver design.md Decisión 3/4, la asignación se dispara desde `PROC_GET_USUARIO_JK3` (login).
- [x] 1.2 Escribir el script SQL que agrega la columna `COLOR_PERFIL_JK VARCHAR(7)` a la tabla
      `USUARIOS` y crea el SP privado `PRV_ASIG_COLOR_PERFIL_JK` con la lógica de rondas (color con
      menor cantidad de asignaciones actuales, sorteo entre empatados) descripta en design.md -
      Decisión 2. Este change no pertenece a un único formulario Low-Code de `JK3-ADA/Forms/` sino a
      la tabla `USUARIOS` core de toda la plataforma - carpeta confirmada con el desarrollador:
      `db-scripts/USUARIOS/pendientes/<nombre>.sql`. Esperar confirmación explícita del desarrollador
      antes de aplicarlo (nunca ejecutar DDL directo). Verificación: archivo `.sql` presente en
      `pendientes/` con el DDL de columna + SP.
      **Aplicado** 2026-09-24 por el desarrollador. Verificado por lectura (`RDB$RELATION_FIELDS`,
      `search_objects`): columna y SP presentes. Movido a
      `db-scripts/USUARIOS/aplicados/20260924-color-perfil-usuario.sql`.
- [x] 1.3 Modificar `PROC_GET_USUARIO_JK3` (SP de login, confirmado en 1.1) para que, cuando
      `COLOR_PERFIL_JK` del usuario que se loguea venga nulo, invoque `PRV_ASIG_COLOR_PERFIL_JK`,
      persista el resultado con `UPDATE USUARIOS` y lo devuelva en la misma respuesta - dentro del
      mismo script de 1.2. Verificación: loguear un usuario de prueba sin color cargado (tras aplicar
      el script) y confirmar que `_usuario.COLOR_PERFIL_JK` queda no nulo, tomado de la paleta fija.
      **Aplicado** 2026-09-24. `extract_ddl` confirma que `PROC_GET_USUARIO_JK3` quedó con
      `COLOR_PERFIL_JK` en el RETURNS y la lógica de asignación perezosa. **Pendiente:** la
      verificación funcional real (loguear un usuario de prueba y confirmar
      `_usuario.COLOR_PERFIL_JK`) la tiene que hacer el desarrollador - no tengo forma de loguear
      en la app desde acá.
- [x] 1.4 Escribir, como parte del mismo script o uno adicional en la misma carpeta `pendientes/`, el
      backfill de usuarios existentes con `COLOR_PERFIL_JK` nulo, y correrlo tras confirmación
      explícita del desarrollador. Verificación: tras aplicar, ningún usuario queda con
      `COLOR_PERFIL_JK` nulo, y los usuarios que ya tenían color cargado antes del backfill conservan
      el mismo valor.
      **Aplicado** 2026-09-24 (DBeaver, auto-commit por sentencia). Verificado por lectura: 641/641
      usuarios con `COLOR_PERFIL_JK` no nulo, reparto parejo (20 usuarios en 31 colores, 21 en uno
      solo — 641 = 32×20+1). Movido a
      `db-scripts/USUARIOS/aplicados/20260924-color-perfil-usuario-backfill.sql`.

## 1.5 Descubierto durante 2.3/2.5/2.6: extender a DESARROLLADORES (identidad separada de USUARIOS)

- [x] 1.5.1 `misTareas` identifica personas por `DESARROLLADORES`, no `USUARIOS` (solo 56/366
      vinculados por FK). Agregar `DESARROLLADORES.COLOR_PERFIL_JK VARCHAR(7)`, y extender
      `PRV_ASIG_COLOR_PERFIL_JK` para recibir un alias/nombre de búsqueda y reusar el color de la
      misma persona entre ambas tablas antes de sortear uno nuevo (pool combinado) — ver design.md,
      Decisión 5. **Aplicado** 2026-09-24:
      `db-scripts/USUARIOS/aplicados/20260924-color-perfil-desarrolladores.sql` (columna + SP + call
      site de `PROC_GET_USUARIO_JK3` actualizado + `PROC_GET_DESARROLLADORES` con asignación
      perezosa). Verificado por lectura: caso `BAUTISTAR` (usuario y desarrollador) con el mismo
      color (`#FF5722`).
- [x] 1.5.2 Backfill de una sola corrida para los 366 desarrolladores existentes sin color.
      **Aplicado** 2026-09-24:
      `db-scripts/USUARIOS/aplicados/20260924-color-perfil-desarrolladores-backfill.sql`. Verificado:
      366/366 con color, reparto parejo combinado con USUARIOS (1007 registros / 32 colores → 15
      colores con 32 usos, 17 con 31).

## 2. Frontend: propagación del color en los 6 puntos de UI

- [x] 2.1 ABM / detalle de ticket: reemplazar el color azul fijo del indicador de usuario por su
      `COLOR_PERFIL_JK`. Verificación: abrir el detalle de un ticket con al menos 2 usuarios distintos
      involucrados y confirmar visualmente que cada indicador usa el color propio de su usuario.
      **Aplicado** 2026-09-24 en `170421168-detalleTicket`: no es `_usuario` (eso es la sesión propia,
      no sirve para pintar a otros usuarios) sino el webservice `PROC_GET_HITOS_TICKET_PORTAL` que ya
      arma el chat del ticket - se le agregó `U.COLOR_PERFIL_JK` (remitente) en
      `db-scripts/detalleTicket/aplicados/20260924-color-perfil-hitos-ticket.sql`, y
      `eventos/170421168-FORM_SCRIPTS.js` (`construirMensaje`) ahora usa
      `hito.COLOR_PERFIL_JK || '#3B82F6'` como fondo del círculo en vez de la distinción fija
      admin/cliente. Compilado (`exitoso: true`). **Pendiente:** confirmación visual del desarrollador
      (task 3.2).
- [x] 2.2 Chat de ticket interno: mismo reemplazo en el indicador de usuario del chat. Verificación:
      un ticket interno con mensajes de 2+ usuarios distintos muestra cada mensaje con el color del
      remitente.
      **Aplicado** 2026-09-24 en `170421176-detalleTicketInterno`, mismo mecanismo que 2.1 (comparte
      `PROC_GET_HITOS_TICKET_PORTAL` con `detalleTicket` - un solo script de BD cubre ambos formularios).
      `eventos/170421176-FORM_SCRIPTS.js` (`construirMensaje`) actualizado igual. Compilado
      (`exitoso: true`). **Pendiente:** confirmación visual del desarrollador (task 3.2).
- [x] 2.3 Chat de la tarea: mismo reemplazo. Verificación: una tarea con mensajes de 2+ usuarios
      distintos muestra cada mensaje con el color del remitente.
      **Aplicado** 2026-09-24 en `170421183-misTareas`: `PROC_GET_MENSAJES_ASIGNACION` agrega
      `U.COLOR_PERFIL_JK` (`db-scripts/misTareas/aplicados/20260924-color-perfil-mistareas.sql`);
      `eventos/170421183-FORM_SCRIPTS.js` reemplaza la clase `bg-primary/bg-secondary` del avatar por
      `background-color:${item.COLOR_PERFIL_JK || '#3B82F6'}`. Requirió extender el mecanismo de color
      a `DESARROLLADORES` (ver 1.5). Compilado (`exitoso: true`). **Pendiente:** confirmación visual
      del desarrollador (task 3.2).
- [x] 2.4 Círculo de "pendientes por responsable": mismo reemplazo. Verificación: el listado muestra
      el color propio de cada responsable en vez del círculo azul genérico.
      **Aplicado** 2026-09-24 en `170421174-dashboardTicketsInterno`: `PROC_GET_PEND_X_RESP` agrega
      `UD.COLOR_PERFIL_JK` (`db-scripts/dashboardTicketsInterno/aplicados/20260924-color-perfil-pendientes-x-resp.sql`);
      `eventos/170421174-FORM_SCRIPTS.js` (`pendientesPorResponsable`) usa
      `item.COLOR_PERFIL_JK || '#3B82F6'`. Compilado (`exitoso: true`). **Pendiente:** confirmación
      visual del desarrollador (task 3.2).
- [x] 2.5 "Mis tareas": card de usuario. Verificación: el tablero kanban de "Mis tareas" muestra el
      color propio del usuario en la parte de cada card que lo identifica.
      **Aplicado** 2026-09-24 en `170421183-misTareas`: `GET_ASIGNACION_DESARROLLADORES` agrega
      `COLOR_PERFIL_JK_ACTUAL`
      (`db-scripts/misTareas/aplicados/20260924-color-perfil-mistareas-kanban.sql`);
      `eventos/170421183-FORM_SCRIPTS.js` (card kanban) usa
      `tarea.COLOR_PERFIL_JK_ACTUAL || '#3B82F6'`. Compilado (`exitoso: true`). **Pendiente:**
      confirmación visual del desarrollador (task 3.2).
      **Fix** 2026-09-25 (reportado en verificación visual): la tarjeta "descanso" en EN_CURSO se
      arma con `GET_ACTUAL_HORARIOS_DES` (no `GET_ASIGNACION_DESARROLLADORES`), que no traía
      `COLOR_PERFIL_JK_ACTUAL` y caía al azul default. Agregado en
      `db-scripts/misTareas/aplicados/20260925-color-perfil-activas.sql` (mismo nombre de campo, sin
      cambios de JS). Verificado por lectura (`extract_ddl`).
- [x] 2.6 "Otras tareas del ticket": indicador de usuario. Verificación: un ticket con tareas
      asignadas a 2+ usuarios distintos muestra cada indicador con el color de su usuario.
      **Aplicado** 2026-09-24 en `170421183-misTareas`: `PROC_GET_TAREAS_ASOCIADAS` agrega
      `D.COLOR_PERFIL_JK` (mismo script que 2.3);
      `eventos/170421183-FORM_SCRIPTS.js` (`cargarPendientes`) usa
      `tarea.COLOR_PERFIL_JK || '#3B82F6'`. Compilado (`exitoso: true`). **Pendiente:** confirmación
      visual del desarrollador (task 3.2).

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): la justificación original ("no aplica, el código no
      vive en este repo") quedó desactualizada - los 4 formularios tocados sí son JK3-ADA
      (`dashboardTicketsInterno`, `detalleTicketInterno`, `detalleTicket`, `misTareas`, ver
      corrección en proposal.md). No se agregó spec de Playwright nuevo en esta sesión: el cambio es
      puramente de color de un indicador visual ya existente (mismo layout/DOM, solo cambia
      `background-color`), sin flujo funcional nuevo que amerite un caso de test dedicado, y agregar
      un spec no estaba pedido explícitamente. Si el desarrollador quiere cobertura visual explícita
      más adelante, es un pedido aparte.
- [x] 3.2 Verificación manual: para cada uno de los 6 puntos de UI (2.1 a 2.6), el desarrollador
      confirma visualmente - preferentemente con captura, o descripción explícita de lo visto si no
      es posible capturar - que el indicador muestra el color de perfil del usuario correspondiente y
      que usuarios distintos en la misma pantalla se distinguen por color.
      **Confirmado** 2026-09-25 por el desarrollador (incluyó probar 2.5 en profundidad, lo que llevó
      a encontrar y corregir el fix de `GET_ACTUAL_HORARIOS_DES` de la sesión de hoy).
- [x] 3.3 Verificación manual: confirmar que, tras volver a correr el backfill (1.4) o dar de alta un
      usuario nuevo, ningún usuario con color ya asignado cambia de color (inmutabilidad).
      **Confirmado** 2026-09-25 por el desarrollador.
