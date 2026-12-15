# estado-atencion-turnos Specification

## Purpose

Hace que la agenda de Turnos de CAPS refleje el estado real de cada paciente (sin llegada, en espera,
siendo atendido, finalizado) sin marcarlo como atendido solo por abrir su historia clínica.

## Requirements

### Requirement: Abrir la historia clínica no marca atendido
Con `PRJ_CAPS`, `linkIrAVista()` del formulario `1000010140-turnos` MUST NOT invocar
`WS_PROC_MARCAR_ATENCION_MEDICO` al abrir la historia clínica de un paciente.

#### Scenario: Abrir un turno de hoy
- **WHEN** el médico de CAPS hace clic en un paciente con turno de hoy, `ASISTIO = 1` y sin `FECHA_HORA_ASISTIO`
- **THEN** se abre Teleconsulta y `TURNOS.FECHA_HORA_ASISTIO` sigue vacío

#### Scenario: Otro cliente sin cambios
- **WHEN** un médico sin `PRJ_CAPS` ni `PRJ_AMSA` abre un turno de hoy
- **THEN** se sigue invocando `WS_PROC_MARCAR_ATENCION_MEDICO` como hoy

### Requirement: Pregunta por consulta pendiente al abrir otro paciente
Con `PRJ_CAPS`, antes de abrir la historia clínica de un paciente, `linkIrAVista()` SHALL invocar
`PROC_VALIDA_FIN_CONSULTA` (`COD_PROVEEDOR`, `PFECHA_TURNO`) y, si hay una consulta sin finalizar,
preguntar si terminó de atender a ese paciente. Si confirma, SHALL finalizarla con
`setFinalizarConsulta` y continuar; si no, SHALL abrir igual el paciente elegido.

#### Scenario: Hay una consulta abierta
- **WHEN** el médico de CAPS abre un paciente y `PROC_VALIDA_FIN_CONSULTA` devuelve otra consulta sin finalizar
- **THEN** se pregunta por ese paciente y, al confirmar, la consulta queda con `FECHA_FINALIZAR_ORIENTACION` y se abre el paciente elegido

#### Scenario: No hay consultas abiertas
- **WHEN** `PROC_VALIDA_FIN_CONSULTA` no devuelve filas
- **THEN** se abre el paciente sin preguntar

#### Scenario: Campo de fecha vacío
- **WHEN** el médico de CAPS abre un paciente y `txtfecha` está vacío
- **THEN** `PROC_VALIDA_FIN_CONSULTA` se invoca con la fecha del turno elegido y no se muestra error

### Requirement: Carga inicial de Turnos
Con `PRJ_CAPS`, al abrir `1000010140-turnos` el formulario SHALL mostrar la fecha de hoy en `txtfecha`
y la leyenda `div_referencias_caps`, y SHALL llenar la grilla con los turnos de hoy del profesional en
cuanto la sesión lo resuelva, sin que el médico toque "Cargar".

#### Scenario: Entrada desde el menú
- **WHEN** el médico de CAPS abre Turnos
- **THEN** ve la fecha de hoy, la leyenda y sus turnos de hoy pintados por estado

#### Scenario: Vuelta desde Teleconsulta
- **WHEN** el médico de CAPS inició la atención de un turno y vuelve a Turnos
- **THEN** la grilla se carga sola y ese turno aparece en verde lima

### Requirement: Colores de la grilla por estado
Con `PRJ_CAPS`, `pintargrilla("GRILLA_TURNOS")` SHALL pintar cada fila (fondo y color de texto) según
este orden de prioridad, SHALL volver a pintarla en cada redibujo de la grilla (ordenar, paginar,
refresco automático), y `validarAsistencia()` MUST NOT aplicar el gris `#B2B2B2`:

| Estado | Condición | Fondo | Texto |
|---|---|---|---|
| Finalizado | `FINALIZADO = 1` | verde oscuro `#1f801c` | blanco |
| Siendo atendido | `FECHA_HORA_ASISTIO` con valor | verde lima `lime` | negro |
| Pendiente en espera | `ASISTIO = 1` | naranja `#F7B92F` | negro |
| Sin llegada | resto | blanco | negro |

#### Scenario: Paciente en espera
- **WHEN** un turno tiene `ASISTIO = 1` y `FECHA_HORA_ASISTIO` vacío
- **THEN** la fila se pinta naranja (`#F7B92F`)

#### Scenario: Paciente siendo atendido
- **WHEN** un turno tiene `FECHA_HORA_ASISTIO` con valor y su consulta no está finalizada
- **THEN** la fila se pinta verde lima

#### Scenario: Consulta finalizada
- **WHEN** `PROC_GET_TURN_PROF_FEC_OCU` devuelve `FINALIZADO = 1`
- **THEN** la fila se pinta verde oscuro con texto blanco

#### Scenario: Consulta guardada sin llegada marcada (dato histórico)
- **WHEN** un turno tiene `ASISTIO = 0` y `FECHA_HORA_ASISTIO` con valor
- **THEN** la fila se pinta verde lima

### Requirement: Leyenda de estados para CAPS
Con `PRJ_CAPS`, el formulario SHALL mostrar la leyenda `div_referencias_caps` del HTMLBOX
`CONTROL_FORM_11208742` con los cuatro estados y los mismos colores de la grilla, y MUST NOT mostrar
`div_referencias_1` ni `div_referencias_2`.

#### Scenario: Leyenda CAPS
- **WHEN** se carga Turnos con `PRJ_CAPS`
- **THEN** se ve la leyenda "Sin llegada" (blanco), "En espera" (naranja `#F7B92F`), "Siendo atendido" (verde lima), "Finalizado" (verde oscuro), y no se ve la de AMSA
