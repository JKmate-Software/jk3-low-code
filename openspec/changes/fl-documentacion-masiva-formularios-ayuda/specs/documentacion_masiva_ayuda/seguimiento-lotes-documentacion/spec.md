## Purpose

Definir el archivo de seguimiento persistente y el procedimiento de lote que permiten documentar,
a través de múltiples conversaciones, los ~800 formularios con ayuda asistida cargada en
`AYUDAS_ASISTIDAS_JK3` — un subconjunto del total de ~1500 formularios/procesos del sistema — sin
duplicar ni saltear ninguno. Los formularios sin ayuda asistida cargada quedan fuera de este
seguimiento.

## ADDED Requirements

### Requirement: Universo completo relevado antes del primer lote
Antes de procesar el primer lote, el archivo de seguimiento SHALL contener una fila por cada
`codProceso` que tenga al menos un registro en `AYUDAS_ASISTIDAS_JK3`, obtenida vía `query_database`
contra esa tabla — nunca una lista parcial o estimada, y nunca el listado completo de formularios del
sistema. Un `codProceso` que exista como formulario del sistema pero no tenga ningún registro en
`AYUDAS_ASISTIDAS_JK3` SHALL no aparecer en el seguimiento bajo ningún estado.

#### Scenario: Relevamiento inicial del universo
- **WHEN** se inicializa el seguimiento por primera vez
- **THEN** el archivo de seguimiento contiene exactamente un renglón por cada `codProceso` distinto
  presente en `AYUDAS_ASISTIDAS_JK3`, ni más ni menos

#### Scenario: Formulario sin ayuda asistida no entra al seguimiento
- **WHEN** un `codProceso` existe como formulario del sistema (de los ~1500 totales) pero no tiene
  ningún registro en `AYUDAS_ASISTIDAS_JK3`
- **THEN** ese `codProceso` no aparece en el archivo de seguimiento, ni como `pendiente` ni bajo
  ningún otro estado

### Requirement: Detección de documentación preexistente antes de marcar pendiente
Antes de que un `codProceso` quede marcado `pendiente` en el seguimiento, SHALL verificarse si ya
tiene artículo de HelpDesk publicado desde antes de este esfuerzo de lotes (vía el MCP de
documentación, p.ej. `detalle_articulo_helpdesk`/`listar_versiones_articulo_helpdesk`, o una lista
inicial provista explícitamente por el desarrollador). Si la verificación encuentra un artículo
existente, el `codProceso` SHALL quedar marcado `ya_existia` en vez de `pendiente`.

#### Scenario: Formulario con documentación previa a este esfuerzo
- **WHEN** un `codProceso` del universo ya tiene un artículo de HelpDesk publicado antes de correr el
  primer lote sobre él
- **THEN** el seguimiento lo marca `ya_existia` y ningún lote posterior lo vuelve a procesar como
  `pendiente`

### Requirement: Actualización incremental por formulario, no por lote
El seguimiento SHALL actualizarse inmediatamente después de terminar de documentar cada `codProceso`
individual (invocación de `jkmate-document-form-ayuda` completa para ese formulario), y no recién al
finalizar el lote completo — de forma que un corte a mitad de lote (fin de conversación, error) deje
registrado como `hecho` todo lo que sí se llegó a procesar.

#### Scenario: Corte a mitad de lote
- **WHEN** un lote de N formularios se está procesando y la conversación se corta después de terminar
  el formulario k (k < N)
- **THEN** el seguimiento refleja `hecho` para los primeros k formularios y `pendiente` para los
  restantes N-k, sin que ninguno de los k ya procesados vuelva a aparecer como candidato en el
  próximo lote

### Requirement: Selección de lote sin duplicar ni saltear
Al iniciar un lote, los formularios elegidos SHALL ser exclusivamente aquellos cuyo estado en el
seguimiento es `pendiente`. Ningún `codProceso` SHALL quedar fuera de todo lote (saltear) ni ser
procesado por `jkmate-document-form-ayuda` más de una vez (duplicar) salvo pedido explícito de
re-proceso por el desarrollador.

#### Scenario: Segundo lote no repite formularios del primero
- **WHEN** se corre un segundo lote después de que el primero terminó y actualizó el seguimiento
- **THEN** ninguno de los `codProceso` marcados `hecho` o `ya_existia` por el primer lote es incluido
  en el segundo

#### Scenario: Todos los pendientes se agotan
- **WHEN** ya no queda ningún `codProceso` en estado `pendiente` en el seguimiento
- **THEN** no se arma ningún lote nuevo y se reporta que el universo de ~800 quedó completo
