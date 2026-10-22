# mis_tickets_interno/consolidacion-estados-acciones Specification

## Purpose

Define el catálogo final de estados visibles y resultados (acciones internas) de un ticket/reclamo,
y las reglas de migración y derivación que mantienen ese catálogo consistente con el historial
existente y con los flujos automáticos (cierre, agenda, semáforo del portal) que lo consumen.

## Requirements

### Requirement: Catálogo de estados visibles consolidado
`ESTADOS_RECLAMOS` SHALL exponer exactamente 6 estados con `VISIBLE_FILTRO=1`: `NUEVO`
(`COD_ESTADO_RECLAMO=4`), `EN TRÁMITE` (`2`), `ESPERANDO SU RESPUESTA` (`101`), `RESUELTO` (`8`),
`FINALIZADO` (`3`) y `CANCELADO` (`100`). Los estados `PRESUPUESTO APROBADO` (`6`), `AGENDADO` (`7`)
e `INICIADO Y EN TRÁMITE` (`5`) SHALL permanecer en la tabla con `VISIBLE_FILTRO=0` — no se eliminan
(el historial de `DET_RECLAMOS_CLIENTES` los referencia) pero no se usan para altas nuevas.

#### Scenario: Alta de ticket nuevo cae en estado NUEVO
- **WHEN** se crea un ticket desde `abm/emisionreclamo` y `CONFIGURACION_GENERAL.TICKINICI` asigna
  el resultado inicial (`PARA REVISAR`, `COD_RESULTADO_RECLAMO=11`)
- **THEN** el ticket queda con `COD_ESTADO_RECLAMO=4` (`NUEVO`), porque `PARA REVISAR` cuelga de ese
  estado

### Requirement: Resultados activos para selección de próxima acción
`RESULTADOS_RECLAMOS.ACTIVO` (`SMALLINT`, `1`=seleccionable, `0`=solo histórico) SHALL distinguir 13
resultados activos de 7 resultados legacy inactivos. Todo selector donde un operador elige la
próxima acción de un ticket SHALL filtrar por `ACTIVO=1`.

#### Scenario: El selector de acción no ofrece resultados legacy
- **WHEN** un operador abre el selector de "próxima acción" para cualquier ticket
- **THEN** la lista contiene únicamente las 13 filas con `ACTIVO=1` (`PARA REVISAR`,
  `PARA PRESUPUESTAR`, `PARA ENVIAR PRESUPUESTO`, `PARA AGENDAR`, `EN GESTIÓN`,
  `PRESUPUESTO PENDIENTE APROBACIÓN`, `ESPERANDO INFORMACIÓN DEL CLIENTE`,
  `ESPERANDO CONFIRMACIÓN DE CIERRE`, `A FACTURAR`, `FINALIZADO OK`, `FACTURADO`, `CANCELADO`,
  `PRESUPUESTO RECHAZADO`) y nunca `INICIADO`, `PENDIENTE DE ANALISIS`, `EN TRÁMITE` genérico,
  `INICIADO Y EN TRÁMITE`, `AGENDADO`, `PRESUPUESTO APROBADO` ni `CERRADO`

### Requirement: Migración de tickets abiertos a su resultado equivalente activo
Todo ticket ABIERTO (cuyo estado derivado no tiene `ESTADOS_RECLAMOS.FINALIZADO=1`) cuyo último hito
en `DET_RECLAMOS_CLIENTES` referencia uno de los 6 resultados legacy "abiertos" (`INICIADO (3)`,
`PENDIENTE DE ANALISIS (10)`, `EN TRÁMITE genérico (2)`, `INICIADO Y EN TRÁMITE (4)`, `AGENDADO (9)`,
`PRESUPUESTO APROBADO (6)`) SHALL quedar, tras la migración de este change, con
`COD_RESULTADO_RECLAMO` apuntando a su equivalente activo, sin alterar `FECHA_ORDEN` del hito ni
insertar un hito nuevo. `CERRADO (102)` queda fuera de esta migración: su estado padre
(`FINALIZADO`) tiene `FINALIZADO=1`, por lo que ningún ticket con ese último resultado puede ser
ABIERTO — pasa a `ACTIVO=0` igual que los demás legacy, pero sin reclasificar tickets ya cerrados
(el historial no se toca).

#### Scenario: Ticket con resultado legacy se reclasifica a su equivalente
- **WHEN** el último hito de un ticket abierto tiene `COD_RESULTADO_RECLAMO` igual a `INICIADO (3)`,
  `PENDIENTE DE ANALISIS (10)`, `EN TRÁMITE genérico (2)`, `INICIADO Y EN TRÁMITE (4)`,
  `AGENDADO (9)` o `PRESUPUESTO APROBADO (6)`
- **THEN** ese hito queda con `COD_RESULTADO_RECLAMO` igual a `PARA REVISAR (11)`,
  `PARA REVISAR (11)`, `EN GESTIÓN (14)`, `EN GESTIÓN (14)`, `EN GESTIÓN (14)` o
  `PARA AGENDAR (12)` respectivamente, y su `FECHA_ORDEN` original no cambia

#### Scenario: Ningún ticket abierto queda en un resultado inactivo tras migrar
- **WHEN** se ejecuta la consulta de control de este change después de aplicar la migración
- **THEN** la cantidad de tickets abiertos cuyo último resultado tiene `ACTIVO=0` es `0`

### Requirement: Cierre, agenda y aprobación de presupuesto siguen alimentando resultados activos
Las macros `CONFIGURACION_GENERAL.TICKCIERRE`, `CONFIGURACION_GENERAL.TICKAGEND` y
`CONFIGURACION_GENERAL.PRESAPROTI` SHALL apuntar, después de este change, a resultados con
`ACTIVO=1`.

#### Scenario: Cerrar un ticket sin facturación pendiente usa un resultado activo
- **WHEN** `PRV_CERRAR_RECLAMO` cierra un ticket sin presupuesto aprobado pendiente de facturar
- **THEN** el hito insertado usa el `COD_RESULTADO_RECLAMO` de la macro `TICKCIERRE`, que apunta a
  `FINALIZADO OK` (`COD_RESULTADO_RECLAMO=5`, `ACTIVO=1`)

#### Scenario: Agendar un evento sobre un ticket usa un resultado activo
- **WHEN** un operador agenda un evento sobre un ticket vía `PROC_GRABAR_EVENTO`
- **THEN** el hito insertado usa el `COD_RESULTADO_RECLAMO` de la macro `TICKAGEND`, que apunta a
  `EN GESTIÓN` (`COD_RESULTADO_RECLAMO=14`, `ACTIVO=1`)

#### Scenario: Aprobar un presupuesto usa un resultado activo
- **WHEN** un cliente aprueba un presupuesto de un ticket vía `PROC_APR_PRES_TICKET_PORTAL`
- **THEN** el hito insertado usa el `COD_RESULTADO_RECLAMO` de la macro `PRESAPROTI`, que apunta a
  `PARA AGENDAR` (`COD_RESULTADO_RECLAMO=12`, `ACTIVO=1`)

### Requirement: Semáforo del portal cliente deriva del estado por código
`PROC_GET_MENS_PEND_X_CLI` y `PROC_GET_MENSAJES_PEND_X_USU2` SHALL calcular el campo `SEMAFORO` de un
ticket comparando `COD_ESTADO_RECLAMO`, no el texto del resultado.

#### Scenario: Ticket en estado NUEVO muestra semáforo Amarillo u Rojo según antigüedad
- **WHEN** alguno de esos dos procedures evalúa un ticket cuyo `COD_ESTADO_RECLAMO = 4` (`NUEVO`)
- **THEN** el campo `SEMAFORO` se calcula como `'Amarillo'`, o `'Rojo'` si ya superó
  `TIEMPO_HORAS_OPTIMISTA` desde `FECHA_HORA_AGENDA` — mismo comportamiento observable que antes,
  cuando la condición comparaba el texto `'INICIADO'`
