## 1. Scripts de base de datos (pendientes de confirmación)

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE PROC_GET_INFO_TICKET_PORTAL` con el fix de
      `ASIGNADO_A` (`COALESCE(UD.NOMBRE, UD.ALIAS)`) en
      `db-scripts/<Formulario>/pendientes/<nombre>.sql` -- como el proc es compartido por
      `detalleTicket`, `detalleTicketInterno` y otros formularios (ver `proposal.md` - Impact),
      preguntar al desarrollador en qué carpeta de `db-scripts/` ubicarlo antes de escribirlo (no
      asumir una). Verificar que el script quede en estado "pendiente" (no ejecutado) hasta
      confirmación explícita.
- [x] 1.2 Escribir el script `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` con el fix
      de los 4 campos (`DESARROLLADOR_RESP`, `DESARROLLADOR_ACTUAL`, `DESARROLLADOR_CREA`,
      `DESARROLLADOR_MOD`) según el criterio de subconsulta/desempate definido en `design.md` -
      Decisions, en `db-scripts/<Formulario>/pendientes/<nombre>.sql` -- mismo caso de formulario
      compartido (`misTareas` y otros); preguntar al desarrollador en qué carpeta ubicarlo. Verificar
      que el script quede en estado "pendiente" hasta confirmación explícita.
- [x] 1.3 Una vez el desarrollador confirme la ejecución de cada script (ver protocolo de
      `CLAUDE.md` - Seguridad de datos), ejecutarlo con `query_database` y mover el archivo a
      `aplicados/` con prefijo `AAAAMMDD-`. Si el agente no puede ejecutarlo, pedirle al
      desarrollador que lo corra manualmente y mover el archivo a `aplicados/` recién cuando
      confirme que lo aplicó.

## 2. Verificación del comportamiento

- [x] 2.1 Tras aplicar el script de `PROC_GET_INFO_TICKET_PORTAL`, consultar `USUARIOS` para
      confirmar al menos un `COD_USUARIO_DESTINO` con `NOMBRE` cargado y otro sin `NOMBRE`
      cargado, y verificar con `query_database` que el proc devuelve `NOMBRE` en el primer caso y
      `ALIAS` en el segundo.
- [x] 2.2 Tras aplicar el script de `GET_ASIGNACION_DESARROLLADORES`, verificar con
      `query_database` al menos un caso de los 7 `COD_DESARROLLADOR` con filas duplicadas en
      `USUARIOS` (ver `design.md` - Context) y confirmar que el campo devuelto corresponde a la
      fila con `NOMBRE` no nulo, según el criterio de desempate de `design.md` - Decisions.
- [x] 2.3 Testing automatizado (Playwright): actualizar/crear
      `playwright/specs/detalleTicket.spec.js` (o el spec existente del formulario) para cubrir que
      el campo "asignado a" muestra el nombre real de un usuario con `NOMBRE` cargado en
      `USUARIOS`; actualizar/crear `playwright/specs/misTareas.spec.js` para cubrir que el kanban y
      el panel de detalle de tarea muestran el nombre real de responsable/actual/creador/modifica
      para un desarrollador con `NOMBRE` cargado.
- [x] 2.4 Verificación manual: pedir al desarrollador que confirme visualmente (captura o
      descripción explícita) que `detalleTicket`, `detalleTicketInterno` y `misTareas` (kanban,
      filtro "para todos", panel de detalle) muestran nombres reales y no alias/username para los
      casos reales de la instancia, incluyendo al menos uno de los 7 `COD_DESARROLLADOR` con filas
      duplicadas en `USUARIOS`.
