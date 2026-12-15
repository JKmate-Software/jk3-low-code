## MODIFIED Requirements

### Requirement: Los eventos del cliente se cargan automáticamente
Al cargar, el formulario SHALL resolver los clientes vinculados al usuario logueado
(`PROC_GET_CLIENTES_USUARIO`) y cargar automáticamente los eventos de los tickets
(`RECLAMOS`/`EVENTOS.COD_RECLAMO`) de esos clientes, sin requerir ninguna selección manual.
`PROC_GET_EVTOS_X_USU_CLIENTE` SHALL excluir de ese resultado cualquier evento con
`EVENTOS.INTERNO = 1`.

#### Scenario: Cliente ve sus eventos sin elegir nada
- **WHEN** un usuario vinculado a `CLIENTES_USUARIOS` abre el formulario
- **THEN** el calendario carga automáticamente los eventos de los tickets donde él es el cliente

#### Scenario: Cliente vinculado a más de un COD_CLIENTE
- **WHEN** el usuario logueado tiene más de una fila en `CLIENTES_USUARIOS`
- **THEN** el calendario muestra los eventos de los tickets de todos esos clientes combinados

#### Scenario: Un evento del ticket está marcado como interno
- **WHEN** `PROC_GET_EVTOS_X_USU_CLIENTE` resuelve los eventos de los tickets del cliente logueado y
  alguno de esos eventos tiene `EVENTOS.INTERNO = 1`
- **THEN** ese evento no se incluye en el resultado y por lo tanto no se pinta en el calendario

#### Scenario: Un evento del ticket no está marcado como interno
- **WHEN** `PROC_GET_EVTOS_X_USU_CLIENTE` resuelve los eventos de los tickets del cliente logueado y
  alguno de esos eventos tiene `EVENTOS.INTERNO = 0` (o `NULL`)
- **THEN** ese evento se incluye en el resultado igual que antes
