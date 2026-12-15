## 1. Script de base de datos

- [x] 1.1 Escribir el script en `db-scripts/detalleTicket/pendientes/macros-estado-en-gestion-respuesta-cliente.sql`
  con el `INSERT INTO CONFIGURACION_GENERAL` de las 2 macros nuevas (`ESPINFOCLI` →
  `VALOR_ENTERO = 19`, `ENGESTION` → `VALOR_ENTERO = 14`), replicando el resto de columnas
  (`MODULO`, `ETIQUETA`, `DESCRIPCION`, `TIPO_DATO`) según el patrón de la fila `PRESPENTI` ya
  existente -- confirmar esos valores con el desarrollador antes de darlo por terminado.
- [x] 1.2 En el mismo script, agregar el `CREATE OR ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL` con
  la lógica de la tarea 2, y verificar que el script completo no ejecute nada directo contra la
  base (solo queda escrito en `pendientes/`, a la espera de confirmación del desarrollador, según
  `db-scripts/README.md`).

## 2. Lógica de PROC_INS_MEN_TICKET_PORTAL

- [x] 2.1 Dentro del bloque `IF (:P_MENSAJE IS NOT NULL) ... END` existente, antes del `INSERT INTO
  DET_RECLAMOS_CLIENTES` final de ese bloque, resolver los dos códigos vía
  `PROC_GET_CONFIG_GENERAL_X_MACRO('ESPINFOCLI')` y `PROC_GET_CONFIG_GENERAL_X_MACRO('ENGESTION')`
  en variables nuevas (`V_COD_RESULT_ESP_INFO_CLI`, `V_COD_RESULT_EN_GESTION`), con el mismo manejo
  de "macro no configurada" que ya usa el SP para `COLENVPRES` (`ERROR_MSG` + `SUSPEND` + `EXIT`).
- [x] 2.2 Agregar la condición: si `FN_MCP_PERFIL() = 2` y `COD_RESULTADO_RECLAMO` (el ya resuelto
  por el SP antes del bloque de mensaje) es igual a `V_COD_RESULT_ESP_INFO_CLI`, reasignar
  `COD_RESULTADO_RECLAMO = V_COD_RESULT_EN_GESTION` antes del `INSERT INTO DET_RECLAMOS_CLIENTES`
  de ese bloque, para que el hito quede con el estado nuevo.
  **Desvío confirmado con el desarrollador**: se implementó con `COALESCE(:V_DE_CREAR, 0) = 0` en
  vez de `FN_MCP_PERFIL() = 2` -- se verificó con un diagnóstico temporal
  (`db-scripts/detalleTicket/aplicados/20261207-debug-temporal-perfil-mensaje-ticket-portal.sql`)
  que `RDB$GET_CONTEXT('USER_SESSION','COD_USUARIO')` nunca está seteado en este ambiente, así que
  `FN_MCP_PERFIL()` siempre devuelve `0` y la condición original nunca se cumplía. `V_DE_CREAR` es
  el mismo mecanismo (basado en `P_COD_USUARIO`) que el propio SP ya usa para "Solo un operador
  puede cambiar el estado del ticket" -- ver
  `db-scripts/detalleTicket/aplicados/20261207-fix-condicion-de-crear-estado-en-gestion-respuesta-cliente.sql`.
- [x] 2.3 Verificar manualmente (ver sección 3) que el `INSERT INTO DET_RECLAMOS_CLIENTES` del
  bloque de mensaje sigue siendo el único insertado para este caso (no se duplica hito).
  Confirmado a nivel de código: releyendo el `CREATE OR ALTER` real aplicado via `extract_ddl`,
  dentro de `IF (:P_MENSAJE IS NOT NULL)` solo queda el `INSERT INTO DET_RECLAMOS_CLIENTES` final
  (la reasignación de `COD_RESULTADO_RECLAMO` ocurre antes, sin insertar nada por sí misma).

## 3. Verificación manual (requiere datos reales en la instancia local)

- [x] 3.1 Con un ticket de prueba en "ESPERANDO INFORMACIÓN DEL CLIENTE", enviar un mensaje como
  usuario cliente (`PRUEBASTICKET`, ver flujo de login de `misTickets`/`detalleTicket` para
  cliente) y confirmar que el ticket pasa a "EN GESTIÓN" -- captura o descripción explícita de
  antes/después del estado.
  Confirmado por el desarrollador en el ticket 74831 (verificado también en base: el hito quedó con
  `COD_RESULTADO_RECLAMO = 14`), y el badge de estado en pantalla se actualiza sin F5 tras agregar
  `recargarInfoTicket()` al callback de envío de mensaje (ver nota al final de la sección 4).
- [x] 3.2 Con el mismo ticket vuelto a "ESPERANDO INFORMACIÓN DEL CLIENTE", enviar un mensaje como
  usuario interno/operador y confirmar que el estado NO cambia.
  Confirmado por el desarrollador.
- [x] 3.3 Con un ticket en "PRESUPUESTO PENDIENTE APROBACIÓN", enviar un mensaje como cliente y
  confirmar que el estado NO cambia por esta lógica.
  Confirmado por el desarrollador.

Cada ítem de esta sección requiere confirmación explícita del desarrollador (con captura si es
posible) antes de considerarse terminado.

## 4. Testing automatizado (Playwright)

**Alcance agregado durante la implementación (confirmado con el desarrollador)**: el cambio de
`COD_RESULTADO_RECLAMO` en el SP no se reflejaba solo en pantalla para quien enviaba el mensaje --
`recargarInfoTicket()` ya existía (se usa tras aprobar/rechazar presupuesto) pero no se llamaba
desde el callback de éxito de `enviarMensaje()`. Se agregó esa llamada en
`JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` (compilado y verificado
con `compilar_y_previsualizar`). El receptor del broadcast en vivo (otra sesión con el ticket
abierto) ya la llamaba desde antes (`170421168-FORM_ONLOAD.js`), así que no hizo falta tocar eso.

- [x] 4.1 En `playwright/specs/detalleTicket.spec.js`, agregar un caso que cubra el escenario
  principal: ticket en "ESPERANDO INFORMACIÓN DEL CLIENTE", el cliente envía un mensaje, y el
  estado mostrado en el formulario pasa a "EN GESTIÓN".
- [x] 4.2 En el mismo archivo (o en `detalle-ticket-interno-cambio-estado.spec.js` si el estado se
  verifica mejor desde la vista interna), agregar un caso que confirme que un mensaje de operador
  NO dispara el cambio de estado.
  Se agregó en `playwright/specs/detalleTicketInterno.spec.js` (nota interna vía
  `BUTTON_ENVIAR_INTERNO`), por verificarse mejor desde la vista interna según lo que ya preveía
  esta misma task.
