# Spec Delta

## ADDED Requirements

### Requirement: Recálculo de una solicitud invocable desde afuera
`PROC_ACT_EST_DEU_DIAS_X_CODCF(P_COD_CONFIGURACION)`, ejecutable con `EXECUTE PROCEDURE`, SHALL
recalcular una solicitud con la regla de `PRV_ACT_EST_DEU_CONFIG_DIAS` y devolver `ACTUALIZADA`
(1 si cambió el estado, 0 si no), `RESULTADO` y `MENSAJE_ERROR`. Si el parámetro falta o la
solicitud no existe, devuelve `RESULTADO = 0` con el motivo y no modifica nada.

#### Scenario: Solicitud que cambia de estado
- **WHEN** se ejecuta `EXECUTE PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF(<cod>)` sobre una solicitud en AL DIA (rango 0-0) con 45 días de atraso
- **THEN** su `COD_ESTADO_DEUDA` pasa al estado con rango 31-90 y devuelve `ACTUALIZADA = 1`, `RESULTADO = 1`

#### Scenario: Solicitud sin cambios
- **WHEN** se ejecuta sobre una solicitud en estado manual, o cuyo estado calculado es el que ya tiene
- **THEN** no se modifica la fila y devuelve `ACTUALIZADA = 0`, `RESULTADO = 1`

#### Scenario: Parámetro vacío
- **WHEN** se ejecuta con `P_COD_CONFIGURACION` NULL
- **THEN** devuelve `RESULTADO = 0`, `ACTUALIZADA = 0` y un `MENSAJE_ERROR` que pide el parámetro

#### Scenario: Solicitud inexistente
- **WHEN** se ejecuta con un código que no existe en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** devuelve `RESULTADO = 0`, `ACTUALIZADA = 0` y un `MENSAJE_ERROR` que nombra el código

### Requirement: Corrida programada con un commit por solicitud
`actualizar-estados-deuda.bat` SHALL ejecutar, con isql, el generador `.sql` del cliente que recibe,
que arma una línea de recálculo con su `COMMIT` por solicitud, y luego ejecutar esas líneas dejando
un log por corrida en `logs\`. Una solicitud que falla no deshace las ya confirmadas.

#### Scenario: Corrida sin errores
- **WHEN** la tarea programada ejecuta `actualizar-estados-deuda.bat <base> generar-estados-deuda-x-dias.sql`
- **THEN** cada solicitud vigente con estado automático se recalcula con `PROC_ACT_EST_DEU_DIAS_X_CODCF` en su propia transacción, el log informa cuántas se procesaron y el `.bat` termina con código 0

#### Scenario: Falla una solicitud
- **WHEN** el recálculo de una solicitud lanza un error de la base
- **THEN** las demás se procesan igual, las anteriores quedan confirmadas, el log muestra la sentencia que falló y el `.bat` termina con código 2

#### Scenario: No se puede generar el script
- **WHEN** falta `ISC_PASSWORD`, no existe isql o el generador falla
- **THEN** no se recalcula ninguna solicitud y el `.bat` termina con código 1 explicando el motivo

#### Scenario: Generador propio de un cliente
- **WHEN** a un cliente con otra política (p. ej. Honduras) se le pasa su generador, `generar-estados-deuda-honduras.sql`
- **THEN** el mismo `.bat` ejecuta el SP por solicitud de ese cliente, sin cambios en el `.bat`
