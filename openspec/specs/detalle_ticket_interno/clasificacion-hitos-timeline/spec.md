# clasificacion-hitos-timeline Specification

## Purpose

Define cómo se clasifica cada fila del timeline de un ticket (`TIPO_HITO`/`TEXTO_HITO` que devuelve
`PROC_GET_HITOS_TICKET_PORTAL`) para que cada evento de negocio real (mensaje, cambio de prioridad,
cambio de tipo de sistema, reasignación de responsable) aparezca como su propio hito, incluso cuando
varios ocurren en una misma acción de `PROC_INS_MEN_TICKET_PORTAL`, y cómo el frontend debe renderizar
esos hitos de forma consistente con esa clasificación.

## Requirements

### Requirement: Hito propio para reasignación de responsable
`PROC_INS_MEN_TICKET_PORTAL` SHALL insertar un mensaje/hito sintético propio ("Ticket asignado a
<usuario>") cuando el responsable del ticket (`COD_USUARIO_DESTINO`) cambia efectivamente respecto
al valor vigente antes de la acción, salvo que la acción sea una cotización interna
(`P_ES_COTIZACION_INTERNA = 1`), donde `P_COD_USUARIO_DESTINO` identifica al destinatario de la
cotización y no implica una reasignación del ticket.

#### Scenario: Reasignación junto con cambio de prioridad y mensaje en la misma acción
- **WHEN** se invoca `PROC_INS_MEN_TICKET_PORTAL` con `P_NUEVA_PRIORIDAD` distinta de la vigente,
  `P_COD_USUARIO_DESTINO` distinto del responsable vigente y `P_MENSAJE` no nulo, todo en la misma
  llamada
- **THEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve tres filas para esa acción: una con
  `TIPO_HITO = 'CAMBIO_PRIORIDAD'`, una con `TIPO_HITO = 'ASIGNACION'` y `TEXTO_HITO` conteniendo
  "Ticket asignado a", y una con `TIPO_HITO = 'MENSAJE'` para el texto del agente

#### Scenario: Reasignación durante una cotización interna no genera hito de asignación
- **WHEN** se invoca `PROC_INS_MEN_TICKET_PORTAL` con `P_COD_USUARIO_DESTINO` no nulo y
  `P_ES_COTIZACION_INTERNA = 1`
- **THEN** `PROC_GET_HITOS_TICKET_PORTAL` no devuelve ninguna fila con `TIPO_HITO = 'ASIGNACION'`
  para esa acción

#### Scenario: Reasignación sin otros cambios en la misma acción
- **WHEN** se invoca `PROC_INS_MEN_TICKET_PORTAL` solo con `P_COD_USUARIO_DESTINO` distinto del
  responsable vigente (acompañado del mensaje obligatorio, sin cambio de prioridad/tipo de
  sistema/resultado)
- **THEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve una fila con `TIPO_HITO = 'ASIGNACION'` y
  `TEXTO_HITO` conteniendo "Ticket asignado a", independiente de la fila del mensaje del usuario

### Requirement: Clasificación de hitos determinística por dato propio de la fila
`PROC_GET_HITOS_TICKET_PORTAL` SHALL clasificar cada fila como `CAMBIO_PRIORIDAD`,
`CAMBIO_TIPO_SISTEMA` o `ASIGNACION` únicamente a partir de un dato propio de esa fila que el
generador del hito (`PROC_INS_MEN_TICKET_PORTAL`) dejó asentado explícitamente en el momento de
crearla — nunca a partir de comparar un campo contra el de otra fila (de la misma o distinta acción)
ni de inspeccionar el contenido del mensaje mostrado al usuario. `CAMBIO_ESTADO` sigue
determinándose por la transición real de `ESTADO_RECLAMO` entre filas consecutivas, que es
información de negocio propia de cada fila (no un heurístico de texto).

#### Scenario: Dos filas de la misma acción comparten el mismo responsable nuevo
- **WHEN** varias filas de `DET_RECLAMOS_CLIENTES` generadas por la misma acción de
  `PROC_INS_MEN_TICKET_PORTAL` tienen el mismo `COD_USUARIO_DESTINO` (el nuevo responsable)
- **THEN** solo la fila que `PROC_INS_MEN_TICKET_PORTAL` marcó explícitamente como el hito de
  asignación se clasifica como `TIPO_HITO = 'ASIGNACION'`; las demás conservan su propia
  clasificación (`CAMBIO_PRIORIDAD`, `CAMBIO_TIPO_SISTEMA` o `MENSAJE`), sin importar qué
  `COD_USUARIO_DESTINO` traigan ni el orden relativo entre ellas

#### Scenario: El texto de un mensaje de usuario no afecta su clasificación
- **WHEN** un usuario escribe un mensaje real cuyo texto empieza, por coincidencia, igual que el de
  un hito sintético de sistema (p. ej. "Ticket asignado a revisar esto mañana")
- **THEN** `PROC_GET_HITOS_TICKET_PORTAL` lo clasifica como `TIPO_HITO = 'MENSAJE'`, porque la
  clasificación no inspecciona el contenido del mensaje

### Requirement: El hilo principal de mensajes muestra todo hito de sistema, no una lista fija de tipos
En `abm/detalleTicket` y `abm/detalleTicketInterno`, el hilo principal de mensajes del ticket SHALL
renderizar como hito de sistema (separador, igual tratamiento visual que hoy reciben
`ASIGNACION`/`CAMBIO_ESTADO`) toda fila donde `ES_HITO_SISTEMA = 1`, sin importar el valor concreto de
`TIPO_HITO` — el mismo criterio que ya usa el panel lateral "Historial". No SHALL mantener una lista
propia de valores de `TIPO_HITO` reconocidos que pueda quedar incompleta frente a un tipo de hito
nuevo o ya existente. Un hito de sistema SHALL renderizarse únicamente como separador, nunca además
como una burbuja de mensaje duplicada: el `MENSAJE` que graba `PROC_INS_MEN_TICKET_PORTAL` para estos
hitos es el mismo texto autogenerado que ya muestra el separador, por lo que una burbuja adicional
sería contenido repetido, no un comentario real.

#### Scenario: Cambio de prioridad visible en el hilo principal
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve una fila con `TIPO_HITO = 'CAMBIO_PRIORIDAD'` y
  `ES_HITO_SISTEMA = 1`
- **THEN** el hilo principal de `abm/detalleTicket` y de `abm/detalleTicketInterno` la muestra como
  separador de hito de sistema, sin una burbuja de mensaje adicional

#### Scenario: Cambio de tipo de sistema visible en el hilo principal
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve una fila con `TIPO_HITO = 'CAMBIO_TIPO_SISTEMA'` y
  `ES_HITO_SISTEMA = 1`
- **THEN** el hilo principal de `abm/detalleTicket` y de `abm/detalleTicketInterno` la muestra como
  separador de hito de sistema, sin una burbuja de mensaje adicional
