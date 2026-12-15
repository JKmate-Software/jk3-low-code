# reactivacion-automatica-en-gestion Specification

## Purpose

Evita que un ticket quede "perdido" en el estado "ESPERANDO INFORMACIÓN DEL CLIENTE" después de
que el cliente ya respondió, haciendo visible para el equipo de soporte que el ticket necesita
atención otra vez.

## Requirements

### Requirement: Transición automática a EN GESTIÓN por respuesta del cliente

Cuando `PROC_INS_MEN_TICKET_PORTAL` inserta un mensaje (`P_MENSAJE` no nulo) enviado por un usuario
cliente (`FN_MCP_PERFIL() = 2`) sobre un ticket cuyo estado actual (`COD_RESULTADO_RECLAMO`) es
"ESPERANDO INFORMACIÓN DEL CLIENTE", el sistema SHALL cambiar el estado del ticket a "EN GESTIÓN"
como parte de la misma invocación, usando el mismo hito (`DET_RECLAMOS_CLIENTES`) que ya se inserta
para el mensaje -- sin generar un hito adicional de cambio de estado.

Los códigos de ambos estados ("ESPERANDO INFORMACIÓN DEL CLIENTE" y "EN GESTIÓN") SHALL resolverse
vía macros de `CONFIGURACION_GENERAL` (a través de `PROC_GET_CONFIG_GENERAL_X_MACRO`), siguiendo la
misma convención que ya usa este procedure para otros códigos de `COD_RESULTADO_RECLAMO`
configurables (p. ej. `COLENVPRES`).

#### Scenario: Cliente responde un ticket en ESPERANDO INFORMACIÓN DEL CLIENTE

- **WHEN** un usuario con perfil cliente (`FN_MCP_PERFIL() = 2`) invoca
  `PROC_INS_MEN_TICKET_PORTAL` con `P_MENSAJE` no nulo sobre un ticket cuyo
  `COD_RESULTADO_RECLAMO` actual es el de "ESPERANDO INFORMACIÓN DEL CLIENTE"
- **THEN** el ticket queda con `COD_RESULTADO_RECLAMO` igual al de "EN GESTIÓN", y el hito
  insertado en `DET_RECLAMOS_CLIENTES` para ese mensaje refleja el nuevo estado

#### Scenario: Mensaje de un operador no dispara la transición

- **WHEN** un usuario interno/operador (no cliente) invoca `PROC_INS_MEN_TICKET_PORTAL` con
  `P_MENSAJE` no nulo sobre un ticket en "ESPERANDO INFORMACIÓN DEL CLIENTE"
- **THEN** el `COD_RESULTADO_RECLAMO` del ticket no cambia

#### Scenario: Ticket en PRESUPUESTO PENDIENTE APROBACIÓN no se ve afectado

- **WHEN** un usuario cliente invoca `PROC_INS_MEN_TICKET_PORTAL` con `P_MENSAJE` no nulo sobre un
  ticket cuyo `COD_RESULTADO_RECLAMO` actual es el de "PRESUPUESTO PENDIENTE APROBACIÓN"
- **THEN** el `COD_RESULTADO_RECLAMO` del ticket no cambia por esta lógica (ese flujo sigue
  resolviéndose como hasta ahora, de forma independiente)

#### Scenario: Ticket en cualquier otro estado no se ve afectado

- **WHEN** un usuario cliente invoca `PROC_INS_MEN_TICKET_PORTAL` con `P_MENSAJE` no nulo sobre un
  ticket cuyo `COD_RESULTADO_RECLAMO` actual no es el de "ESPERANDO INFORMACIÓN DEL CLIENTE"
- **THEN** el `COD_RESULTADO_RECLAMO` del ticket no cambia por esta lógica
