**Tarea JKmate:** #7132 -- Volver a EN GESTION al recibir mensaje del cliente en ESPERANDO INFORMACION DEL CLIENTE

## Why

Cuando un ticket está en el estado "ESPERANDO INFORMACIÓN DEL CLIENTE" (`COD_RESULTADO_RECLAMO = 19`)
y el cliente responde con un mensaje desde el portal, el ticket se queda en el mismo estado. El
equipo de soporte no tiene forma de distinguir ese ticket (que ya tiene respuesta del cliente y
necesita atención) de uno que sigue genuinamente esperando que el cliente aporte datos, porque nada
en el estado lo señala.

## What Changes

- `PROC_INS_MEN_TICKET_PORTAL` (invocado al insertar un mensaje de cliente en el portal de tickets):
  cuando el mensaje lo manda un usuario cliente (`FN_MCP_PERFIL() = 2`, `P_MENSAJE` no nulo) y el
  estado actual del ticket (`COD_RESULTADO_RECLAMO`) es "ESPERANDO INFORMACIÓN DEL CLIENTE", se
  dispara automáticamente la transición a "EN GESTIÓN" como parte del mismo alta de mensaje (mismo
  hito `DET_RECLAMOS_CLIENTES`, sin insertar un hito de cambio de estado aparte).
- Si el ticket está en cualquier otro estado (incluido "PRESUPUESTO PENDIENTE APROBACIÓN"), o si el
  mensaje lo manda un operador/interno, no cambia el comportamiento actual.
- Se agregan dos macros nuevas en `CONFIGURACION_GENERAL` (siguiendo la convención ya usada por
  `COLENVPRES`/`PRESPENTI` para referenciar códigos de `COD_RESULTADO_RECLAMO` configurables en vez
  de hardcodearlos): una para "ESPERANDO INFORMACIÓN DEL CLIENTE" (valor `19`) y otra para
  "EN GESTIÓN" (valor `14`). El SP las resuelve con `PROC_GET_CONFIG_GENERAL_X_MACRO`.

## Capabilities

### New Capabilities
- `detalle_ticket/reactivacion-automatica-en-gestion`: transición automática de un ticket de
  "ESPERANDO INFORMACIÓN DEL CLIENTE" a "EN GESTIÓN" cuando el cliente responde con un mensaje.

### Modified Capabilities
(ninguna -- no se modifica el comportamiento descripto en ninguna spec existente; el flujo de
"PRESUPUESTO PENDIENTE APROBACIÓN" referenciado en `comprobante-importe-presupuesto` no cambia.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421168-detalleTicket` (webservice
  `PROC_INS_MEN_TICKET_PORTAL`, invocado desde el evento de alta de mensaje del portal de clientes).
  No requiere tocar `form.json`/`form.html` ni controles -- es lógica de stored procedure.
- **Tools MCP**: ninguna tool de estructura (no hay control/columna nueva). El cambio al SP se
  redacta como script SQL, no se aplica con tools de VFS.
- **Cambios de BD**: sí.
  - `CREATE OR ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL` (modifica lógica existente, mismos
    parámetros y mismo contrato de salida -- no es breaking).
  - `INSERT` de 2 filas nuevas en `CONFIGURACION_GENERAL` (macros nuevas).
  - Todo esto va a `db-scripts/detalle_ticket/pendientes/` (ver sección de tasks), pendiente de
    confirmación y ejecución por el desarrollador.
- **Dependencias nuevas**: ninguna -- `PROC_INS_MEN_TICKET_PORTAL` y
  `PROC_GET_CONFIG_GENERAL_X_MACRO` ya están linkeados/usados en este formulario.
- **Consumidores existentes de `PROC_INS_MEN_TICKET_PORTAL`** (vía `JKMT_DONDE_SE_USA`, mismos
  parámetros y mismo contrato de salida en los tres casos -- riesgo MEDIO, cambia solo lógica
  interna):
  - `abm/detalleTicket` (`FORM_ONLOAD`, `FORM_SCRIPTS`): el formulario que dispara este cambio.
  - `abm/detalleTicketInterno` (`FORM_ONLOAD`, `FORM_SCRIPTS`): vista interna del mismo ticket --
    ya está cubierta por la condición `FN_MCP_PERFIL() = 2` (un operador no dispara la transición).
  - `abm/pruebaAdjuntos` (`FORM_SCRIPTS`): formulario de prueba de adjuntos: mismo riesgo MEDIO,
    sin impacto funcional esperado.
