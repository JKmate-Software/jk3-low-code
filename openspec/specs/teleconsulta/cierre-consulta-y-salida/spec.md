# cierre-consulta-y-salida Specification

## Purpose

Asegura que en CAPS la consulta médica se cierre al finalizar y que el médico no abandone una atención
abierta sin que el sistema le pregunte si terminó de atender al paciente.

## Requirements

### Requirement: Finalizar cierra la consulta en CAPS
Con `PRJ_CAPS`, `finalizarConsulta()` del formulario `1000010148-teleconsulta` SHALL pedir confirmación
("¿Desea finalizar la consulta?") y, al confirmar, guardar la consulta e invocar `setFinalizarConsulta`
(`PROC_FINALIZAR_CONSULTA_MEDICA`), que graba `CONSULTAS_MEDICAS.FECHA_FINALIZAR_ORIENTACION`, igual
que para el resto de los clientes.

#### Scenario: Finalizar con confirmación
- **WHEN** el médico de CAPS toca `btnFinalizarconsultaMed` y confirma
- **THEN** la consulta queda con `FECHA_FINALIZAR_ORIENTACION` cargada y se vuelve a `/abm/turnos`

#### Scenario: Cancelar la finalización
- **WHEN** el médico de CAPS toca `btnFinalizarconsultaMed` y cancela
- **THEN** no se graba nada y sigue en la consulta

#### Scenario: Finalizar una consulta que nunca se guardó
- **WHEN** el médico de CAPS toca `btnFinalizarconsultaMed` sobre una consulta nueva y confirma
- **THEN** la consulta se graba (`setInsConsultaMedica`), queda con `FECHA_FINALIZAR_ORIENTACION` cargada (`setFinalizarConsulta`) y se vuelve a `/abm/turnos`, donde el turno aparece en verde oscuro

### Requirement: Aviso del navegador con atención abierta
Con `PRJ_CAPS`, mientras la atención del turno esté iniciada (por `btneraIniciarAtencion` o por un
guardado) y la consulta no esté finalizada, el formulario SHALL registrar un handler `beforeunload`
que muestre el aviso genérico del navegador al cerrar o recargar la pestaña. Las navegaciones
internas del flujo de la consulta (botonera de `CONTROL_FORM_10001101`, finalizar, volver) MUST NOT
disparar el aviso.

#### Scenario: Cerrar la pestaña con atención abierta
- **WHEN** el médico de CAPS inició la atención y cierra o recarga la pestaña sin finalizar
- **THEN** el navegador muestra su aviso de confirmación de salida

#### Scenario: Ir a Receta Médica
- **WHEN** el médico de CAPS con atención abierta toca `btneraVerRecetario`
- **THEN** navega a la receta sin aviso del navegador

#### Scenario: Consulta finalizada
- **WHEN** la consulta ya fue finalizada
- **THEN** cerrar la pestaña no muestra aviso

### Requirement: Pregunta al volver a Turnos con atención abierta
Con `PRJ_CAPS`, al volver a Turnos desde Teleconsulta (`volverpaganterior()` o el botón de volver)
con la atención iniciada y una consulta grabada sin finalizar, el formulario SHALL preguntar
"¿Terminó de atender al paciente?". Si responde que sí, SHALL finalizar la consulta con
`setFinalizarConsulta` antes de volver; si responde que no, SHALL volver sin finalizar.

#### Scenario: Vuelve y confirma que terminó
- **WHEN** el médico de CAPS con consulta grabada sin finalizar vuelve a Turnos y responde "Sí"
- **THEN** la consulta queda finalizada y se muestra Turnos

#### Scenario: Vuelve sin terminar
- **WHEN** el médico de CAPS responde "No"
- **THEN** vuelve a Turnos y la consulta sigue sin finalizar
