# estados_deudas/estado-deuda-por-dias-vencidos Specification

## Purpose

Que cada cliente configure, por datos, estados de deuda que se asignan solos a las solicitudes de
cuotas periódicas según los días de atraso, sin código propio por cliente y sin pisar los estados
del ciclo de vida de la solicitud.

## Requirements

### Requirement: Estado de deuda automático por rango de días
Un registro de `ESTADOS_DEUDAS` SHALL ser automático cuando tiene `DIAS_VENCIDOS_DESDE` cargado. Su
rango cubre de `DIAS_VENCIDOS_DESDE` a `DIAS_VENCIDOS_HASTA`, ambos inclusive. `DIAS_VENCIDOS_HASTA`
vacío significa sin tope. Un estado sin `DIAS_VENCIDOS_DESDE` es manual.

#### Scenario: Estado con rango cerrado
- **WHEN** `ESTADOS_DEUDAS` tiene `DIAS_VENCIDOS_DESDE = 31` y `DIAS_VENCIDOS_HASTA = 90`
- **THEN** el estado es automático y corresponde a 31 a 90 días de atraso

#### Scenario: Estado con rango sin tope
- **WHEN** `ESTADOS_DEUDAS` tiene `DIAS_VENCIDOS_DESDE = 91` y `DIAS_VENCIDOS_HASTA` vacío
- **THEN** el estado es automático y corresponde a 91 o más días de atraso

#### Scenario: Estado manual
- **WHEN** `ESTADOS_DEUDAS` tiene `DIAS_VENCIDOS_DESDE` y `DIAS_VENCIDOS_HASTA` vacíos (p. ej. ANULADO, BAJA)
- **THEN** el estado es manual y ningún recálculo lo asigna ni lo reemplaza

### Requirement: Validación del rango al guardar
Al insertar o modificar `ESTADOS_DEUDAS` (desde `abm/estados_deudas` o por SQL), el trigger
`ESTADOS_DEUDAS_BIU_RANGO` SHALL rechazar el registro con la excepción
`EX_ESTADO_DEUDA_RANGO_INVALIDO` y un mensaje que explique el motivo cuando el rango sea inválido.

#### Scenario: Hasta sin desde
- **WHEN** se guarda un estado con `DIAS_VENCIDOS_HASTA = 30` y `DIAS_VENCIDOS_DESDE` vacío
- **THEN** se rechaza con un mensaje que pide cargar "Días vencidos desde"

#### Scenario: Valores negativos
- **WHEN** se guarda un estado con `DIAS_VENCIDOS_DESDE = -1`
- **THEN** se rechaza con un mensaje que indica que los días no pueden ser negativos

#### Scenario: Desde mayor que hasta
- **WHEN** se guarda un estado con `DIAS_VENCIDOS_DESDE = 60` y `DIAS_VENCIDOS_HASTA = 30`
- **THEN** se rechaza con un mensaje que indica que "desde" no puede ser mayor que "hasta"

#### Scenario: Rango solapado con otro estado
- **WHEN** existe el estado DEUDA 1 MES con rango 1-30 y se guarda otro estado con rango 25-60
- **THEN** se rechaza con un mensaje que nombra al estado DEUDA 1 MES como el que se solapa

#### Scenario: Rango sin tope solapado
- **WHEN** existe un estado con rango 91 sin tope y se guarda otro con rango 120-150
- **THEN** se rechaza por solapamiento con el estado de 91 sin tope

#### Scenario: Rango válido
- **WHEN** se guarda un estado con rango 31-90 y ningún otro estado cubre esos días
- **THEN** el registro se guarda sin error

### Requirement: Recálculo del estado de una solicitud
`PRV_ACT_EST_DEU_CONFIG_DIAS` SHALL asignar a una solicitud (`CONFIG_CUOTAS_PERIODICAS`) el estado
automático cuyo rango contiene sus días de atraso a la fecha actual, calculados con
`CANT_DIAS_VENCIDOS_CUO_PER`. Solo actúa si el estado actual de la solicitud es automático.

#### Scenario: Solicitud con atraso pasa a estado de mora
- **WHEN** una solicitud está en AL DIA (rango 0-0) y su cuota impaga más vieja venció hace 45 días
- **THEN** su `COD_ESTADO_DEUDA` pasa al estado con rango 31-90

#### Scenario: Solicitud que se puso al día vuelve a AL DIA
- **WHEN** una solicitud está en DEUDA 1 MES y ya no tiene cuotas vencidas impagas
- **THEN** su `COD_ESTADO_DEUDA` pasa al estado con rango 0-0

#### Scenario: Solicitud en estado manual
- **WHEN** una solicitud está en un estado manual (ANULADO, BAJA, A CONFIRMAR) y tiene atraso
- **THEN** su `COD_ESTADO_DEUDA` no cambia

#### Scenario: Días sin estado que los cubra
- **WHEN** la solicitud tiene 200 días de atraso y ningún estado automático cubre 200 días
- **THEN** su `COD_ESTADO_DEUDA` no cambia

#### Scenario: Estado sin cambios
- **WHEN** el estado calculado es el mismo que la solicitud ya tiene
- **THEN** la fila no se actualiza

### Requirement: Recálculo masivo para la tarea programada
`PROC_ACT_EST_DEU_X_DIAS`, sin parámetros, SHALL recalcular con la regla anterior todas las
solicitudes vigentes (`FECHA_BAJA` vacía) cuyo estado actual es automático, y devolver
`RESULTADO = 1` y la cantidad de solicitudes cuyo estado cambió en `CANT_ACTUALIZADAS`.

#### Scenario: Corrida nocturna con estados configurados
- **WHEN** la tarea programada ejecuta `PROC_ACT_EST_DEU_X_DIAS` en un cliente con estados automáticos
- **THEN** cada solicitud vigente con estado automático queda en el estado que corresponde a sus días de atraso y `CANT_ACTUALIZADAS` informa cuántas cambiaron

#### Scenario: Cliente sin estados automáticos
- **WHEN** se ejecuta `PROC_ACT_EST_DEU_X_DIAS` en una base donde ningún estado tiene rango
- **THEN** no se modifica ninguna solicitud, `RESULTADO = 1` y `CANT_ACTUALIZADAS = 0`

#### Scenario: Solicitudes dadas de baja
- **WHEN** una solicitud tiene `FECHA_BAJA` cargada
- **THEN** el recálculo masivo no la toca

### Requirement: Carga del rango en el ABM
`abm/estados_deudas` SHALL permitir cargar y modificar `DIAS_VENCIDOS_DESDE` y `DIAS_VENCIDOS_HASTA`
con dos campos enteros, y mostrar el mensaje de la validación cuando el guardado se rechaza.

#### Scenario: Configurar un estado de mora desde la pantalla
- **WHEN** el usuario crea en `abm/estados_deudas` el estado DEUDA 1 MES con "Días vencidos desde" 1 y "Días vencidos hasta" 30 y guarda
- **THEN** la fila de `ESTADOS_DEUDAS` queda con `DIAS_VENCIDOS_DESDE = 1` y `DIAS_VENCIDOS_HASTA = 30`

#### Scenario: Guardar un rango solapado desde la pantalla
- **WHEN** el usuario guarda en `abm/estados_deudas` un rango que se solapa con otro estado
- **THEN** el ABM no guarda y muestra el mensaje de `EX_ESTADO_DEUDA_RANGO_INVALIDO`

#### Scenario: Abrir un estado existente
- **WHEN** el usuario abre en `abm/estados_deudas` un estado con rango cargado
- **THEN** los dos campos muestran los valores guardados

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
