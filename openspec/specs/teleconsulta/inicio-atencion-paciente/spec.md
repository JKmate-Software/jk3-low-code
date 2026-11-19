# inicio-atencion-paciente Specification

## Purpose

Permite al médico de CAPS indicar explícitamente en Teleconsulta que comenzó a atender al paciente,
para que el turno quede atendido solo cuando la atención empieza y no al abrir la historia clínica.

## Requirements

### Requirement: Botón "Iniciar atención" en la botonera de Teleconsulta
Con `PRJ_CAPS`, el formulario `1000010148-teleconsulta` SHALL mostrar el botón `btneraIniciarAtencion`
("Iniciar atención") en la botonera del HTMLBOX `CONTROL_FORM_10001101`, junto a `btneraVerRecetario`,
`btneraVerAdjuntarDocumento` y `btnsolicitudExamen`, solo cuando la consulta se abrió con un turno
(`_cod_turno` con valor). Sin `PRJ_CAPS` o sin turno, el botón MUST permanecer oculto.

#### Scenario: CAPS con turno
- **WHEN** un médico abre Teleconsulta desde Turnos con `PRJ_CAPS` activo y `turno=<COD_TURNO>` en la URL
- **THEN** `btneraIniciarAtencion` se ve en la botonera

#### Scenario: Otro cliente
- **WHEN** se abre Teleconsulta sin `PRJ_CAPS` (por ejemplo con `PRJ_AMSA`)
- **THEN** `btneraIniciarAtencion` no se ve

#### Scenario: Sin turno
- **WHEN** se abre Teleconsulta con `PRJ_CAPS` pero sin `turno` en la URL
- **THEN** `btneraIniciarAtencion` no se ve

### Requirement: Iniciar atención marca llegada y atención del turno
Al hacer clic en `btneraIniciarAtencion`, el formulario SHALL invocar el webservice
`PROC_INICIAR_ATENCION_TURNO` con `P_COD_TURNO` y `P_COD_USUARIO`. El SP SHALL dejar en `TURNOS`:
`ASISTIO = 1`, `COD_USUARIO_ASISTIO`, `FECHA_ATENDIO` y `FECHA_INGRESO_SALA_CLIENTE` si la llegada no
estaba marcada (sin pisar valores existentes), `FECHA_HORA_ASISTIO` si estaba vacía, y
`CONSULTA_INICIADA = 1`. La operación MUST ser idempotente y MUST rechazar turnos inexistentes o
anulados con `RESULTADO = 0` y `MENSAJE_ERROR`.

#### Scenario: Turno sin llegada marcada
- **WHEN** el médico inicia la atención de un turno con `ASISTIO = 0` y `FECHA_ATENDIO` nulo
- **THEN** el turno queda con `ASISTIO = 1`, `FECHA_ATENDIO`, `FECHA_HORA_ASISTIO` y `CONSULTA_INICIADA = 1` cargados, y se informa "Atención iniciada"

#### Scenario: Turno con llegada ya marcada por recepción
- **WHEN** el médico inicia la atención de un turno con `ASISTIO = 1` y `FECHA_ATENDIO` cargado
- **THEN** `FECHA_ATENDIO` y `COD_USUARIO_ASISTIO` no cambian, y se cargan `FECHA_HORA_ASISTIO` y `CONSULTA_INICIADA = 1`

#### Scenario: Inicio repetido
- **WHEN** el médico vuelve a tocar "Iniciar atención" sobre un turno ya iniciado
- **THEN** `PROC_INICIAR_ATENCION_TURNO` devuelve `RESULTADO = 1` sin modificar `FECHA_HORA_ASISTIO`

#### Scenario: Turno anulado
- **WHEN** se intenta iniciar la atención de un turno con `COD_USUARIO_ANULO` o `ANULADO = 1`
- **THEN** `PROC_INICIAR_ATENCION_TURNO` devuelve `RESULTADO = 0` y el formulario muestra `MENSAJE_ERROR` con `BSAlert`

### Requirement: Guardar sin iniciar equivale a iniciar
Con `PRJ_CAPS` y turno, cuando `guardarConsultaMed()` graba la consulta con éxito, el formulario SHALL
invocar `PROC_INICIAR_ATENCION_TURNO` para el turno, de modo que el turno quede igual que si el médico
hubiera tocado "Iniciar atención" antes de guardar.

#### Scenario: Primer guardado sin iniciar
- **WHEN** el médico guarda la consulta (`setInsConsultaMedica`) de un turno sin llegada marcada y sin haber tocado "Iniciar atención"
- **THEN** el turno queda con `ASISTIO = 1`, `FECHA_ATENDIO`, `FECHA_HORA_ASISTIO` y `CONSULTA_INICIADA = 1`
