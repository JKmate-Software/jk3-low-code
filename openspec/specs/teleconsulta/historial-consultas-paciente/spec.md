# historial-consultas-paciente Specification

## Purpose

Define qué consultas previas del paciente ve el médico en el historial de Teleconsulta
(`1000010148-teleconsulta`, contenedor `#datosconsultas`) y cómo se le informa un error al cargarlas.

## Requirements

### Requirement: En CAPS el historial muestra solo las consultas del médico logueado
Con `PRJ_CAPS`, el formulario `1000010148-teleconsulta` SHALL cargar el historial de consultas del
paciente con el webservice `get_consultas_historia_clinica` (`PROC_GET_HIST_CLI_CONSULT_FILT`),
enviando `COD_CLIENTE` = paciente de la URL y `PCOD_PROFESIONAL` = `user.COD_MEDICO` de la sesión, sin
enviar `PCOD_ESPECIALIDAD` ni `PFECHA_DESDE`. El historial MUST mostrar solo consultas de
`CONSULTAS_MEDICAS` cuyo `COD_PROVEEDOR` sea el del médico logueado, incluidas las de tipo orientación
(`TIPOS_CONSULTAS_MEDICAS.ES_ORIENTACION = 1`).

#### Scenario: Paciente atendido por varios profesionales
- **WHEN** con `PRJ_CAPS` el médico A abre Teleconsulta de un paciente con consultas propias y de un médico B
- **THEN** `#datosconsultas` muestra solo las consultas cuyo `MEDICO` es el médico A

#### Scenario: Recarga después de guardar
- **WHEN** con `PRJ_CAPS` el médico guarda o actualiza la consulta y el historial se recarga
- **THEN** la recarga usa `get_consultas_historia_clinica` con el mismo `PCOD_PROFESIONAL` y sigue mostrando solo sus consultas

#### Scenario: Sin consultas del médico
- **WHEN** con `PRJ_CAPS` el paciente no tiene consultas del médico logueado
- **THEN** `#datosconsultas` queda vacío, sin mensaje de error

#### Scenario: Consultas de orientación
- **WHEN** con `PRJ_CAPS` el médico tiene una consulta de orientación con el paciente
- **THEN** esa consulta aparece en `#datosconsultas`

### Requirement: Fuera de CAPS el historial no cambia
Sin `PRJ_CAPS`, el formulario SHALL seguir cargando el historial con `getConsultasHC`
(`PROC_GET_HIST_CLI_CONSULTAS`) enviando solo `COD_CLIENTE`, con todas las consultas del paciente
de cualquier profesional, excluidas las de orientación.

#### Scenario: Otro cliente
- **WHEN** se abre Teleconsulta sin `PRJ_CAPS` (por ejemplo con `PRJ_AMSA`)
- **THEN** `#datosconsultas` muestra las consultas del paciente de todos los profesionales, igual que antes del cambio

### Requirement: Error al cargar el historial visible para el usuario
Si la invocación del webservice del historial (`get_consultas_historia_clinica` o `getConsultasHC`)
falla, el formulario SHALL mostrar el error con `BSAlert`, en todos los clientes.

#### Scenario: Falla el webservice
- **WHEN** la llamada del historial devuelve error (por ejemplo, el SP no existe en la base)
- **THEN** se muestra un `BSAlert` con el detalle del error
