# Spec Delta

## Purpose

Define qué datos de finalización se limpian al revertir un servicio de sepelio terminado, para que el
servicio vuelva a figurar como activo y pueda editarse de nuevo.

## ADDED Requirements

### Requirement: La reversión limpia usuario y fecha de finalización
`PROC_REVERT_FINALIZ_SERV_SEP` SHALL dejar en nulo `COD_USUARIO_FIN_SERV` y `FECHA_HORA_FIN_SERV` de
`SERVICIO_SEPELIO`, y SHALL registrar el movimiento `'Reversión'` en `SERVICIO_SEP_HIST_FINAL`.

#### Scenario: Revertir un servicio terminado
- **WHEN** se ejecuta `PROC_REVERT_FINALIZ_SERV_SEP` sobre un servicio con historial de finalización
- **THEN** ambos campos quedan nulos, se agrega una fila `'Reversión'` al historial y `COD_ERROR` es nulo

#### Scenario: El servicio revertido vuelve a Activo
- **WHEN** se consulta con `CONSULTA_SERV_SEPELIOS_JK3` un servicio revertido y no anulado
- **THEN** `ESTADO_SERVICIO` es `'Activo'`

#### Scenario: Servicio sin historial de finalización
- **WHEN** se ejecuta el procedure sobre un servicio sin filas en `SERVICIO_SEP_HIST_FINAL`
- **THEN** devuelve `COD_ERROR = -1` y no modifica `SERVICIO_SEPELIO`
