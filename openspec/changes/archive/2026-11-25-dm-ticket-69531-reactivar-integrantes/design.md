## Context

Ver proposal.md (Why). Estado actual relevante:

- `PRV_REACTIVAR_CONFIG_AL_DIA (P_COD_CONFIGURACION INTEGER, P_FECHA DATE)` vigente en DESARROLLO =
  `db-scripts/imputyfacturacion/aplicados/20261119-02-PRV_REACTIVAR_CONFIG_AL_DIA.sql` (`HASH()` 622283833563063812,
  3.053 bytes, LF). En Plenitud (test y producción) es la misma versión con CRLF (`HASH()` 1146282883626055764,
  3.121 bytes). Lo llama solo `PROC_PROCESAR_PAGOS_YF` (en DESARROLLO y en la versión propia de Plenitud).
- La reactivación masiva (`PROC_SET_REACTIVACION_MASIVA`, ticket 75335) reactiva los integrantes con
  `CAST(I.FECHA_SALIDA AS DATE) = D.FECHA_BAJA_ANT` y limpia `FECHA_SALIDA`, `COD_MOTIVO_SALIDA`, `COD_USUARIO_BAJA` y
  `FECHA_HORA_BAJA`.
- `TR_CONFIG_CUOTA_PER_CLIENTES` (AFTER UPDATE, en Plenitud) inserta la fila anterior en `HIST_CONFIG_CUOTA_PER_CLI`
  (`MOTIVO = 'MODIFICACION'`) cuando cambia `FECHA_SALIDA` o `COD_MOTIVO_SALIDA`, entre otros campos.
- Datos de `plenitud-prod` (2026-11-25): de los integrantes de solicitudes retiradas por mora (categoría 2120) desde
  octubre que siguen en estado 5000, ~2.170 de ~2.480 tienen `FECHA_SALIDA` = `FECHA_BAJA` de la solicitud (motivos
  14, 15, 1, 211, 2...). Los demás salieron antes (motivos 737, 1, 642, 3, 17...): bajas individuales.

## Goals / Non-Goals

**Goals:**
- Que una solicitud reactivada por pago al día quede igual que una reactivada por la reactivación masiva en cuanto a
  sus integrantes.
- Mantener el cambio dentro de `PRV_REACTIVAR_CONFIG_AL_DIA`, sin tocar el motor de cobro (Plenitud tiene una
  versión propia de `PROC_PROCESAR_PAGOS_YF`).

**Non-Goals:**
- Registrar valores previos en `REACTIVACIONES_SOL_INTEGRANTES` o en `MENSAJES_CLIENTES` (decisión del desarrollador).
- Reactivar protegidos (`CONFIG_CUOTA_PER_PROTEGIDOS`): la reactivación masiva tampoco los toca.
- Corregir solicitudes ya reactivadas solo en cabecera (la 564602 y las que hayan pasado por este circuito entre el
  24/11 y el despliegue): corrección de datos aparte.
- Cambiar la búsqueda de mostrador (`CONSULTA_CO_TITULAR_FILTRO*`).

## Decisions

### 1. Criterio: `FECHA_SALIDA` igual a la `FECHA_BAJA` de la solicitud
Igual que la reactivación masiva, elegido por el desarrollador. Separa a los integrantes que salieron junto con la
baja de la solicitud de las bajas individuales anteriores, que no hay que revivir.

*Alternativas descartadas*: limpiar a todos los integrantes con salida (revive fallecidos y exclusiones; ~300 casos
en producción); filtrar por motivo de salida con una macro nueva (más configuración por cliente, y los motivos de la
baja por mora no son uno solo: 14, 15, 1, 211, 2).

### 2. Leer `FECHA_BAJA` antes de limpiarla
El SP lee `C.FECHA_BAJA` en el mismo `SELECT` que hoy lee el estado y la marca del vencimiento (variable nueva
`V_FECHA_BAJA DATE`). Después de las validaciones, y antes del `UPDATE` de la cabecera, hace un `UPDATE` set-based de
`CONFIG_CUOTA_PER_CLIENTES` con `WHERE COD_CONFIGURACION = :P_COD_CONFIGURACION AND
CAST(FECHA_SALIDA AS DATE) = :V_FECHA_BAJA`. Si `V_FECHA_BAJA` es `NULL`, la condición no se cumple y no se toca
ningún integrante (la cabecera se reactiva igual, como hoy). El orden integrantes → cabecera no cambia el resultado
(es una sola transacción); se elige para que la condición use el valor leído y no dependa del `UPDATE` de la cabecera.

### 3. Sin historial propio
Sin tablas ni mensajes nuevos. El trigger `TR_CONFIG_CUOTA_PER_CLIENTES` deja la fila anterior en
`HIST_CONFIG_CUOTA_PER_CLI`, lo que permite reconstruir qué integrantes se reactivaron y con qué datos de salida.

## Risks / Trade-offs

- [Integrante que salió el mismo día que la baja por otro motivo] → Se reactiva junto con los demás. Es el mismo
  comportamiento que la reactivación masiva; aceptado.
- [`FECHA_BAJA` con hora o integrantes con `FECHA_SALIDA` en otro día que la baja (como la 564602: salida 19/11,
  retiro por mora registrado el 23/11)] → No se reactivan. La 564602 ya está activa en cabecera y queda fuera de
  alcance; para casos futuros, el retiro por mora deja `FECHA_SALIDA` igual a `FECHA_BAJA` en la gran mayoría
  (~88% de los integrantes).
- [Trigger de historial en otras bases] → En DESARROLLO no existe `TR_CONFIG_CUOTA_PER_CLIENTES` (verificado el
  2026-11-25): no afecta la lógica, solo la trazabilidad. Antes de desplegar en otro cliente, revisar si lo tiene.

## Migration Plan

1. DESARROLLO: rollback del SP vigente y `pendientes/01-PRV_REACTIVAR_CONFIG_AL_DIA-integrantes.sql`, con
   `jkmate-apply`.
2. Plenitud (test y después producción, fuera de `db-scripts/`, a mano por el desarrollador): verificar que el
   `HASH()` del SP sea 1146282883626055764 (versión del change anterior) y aplicar el mismo script. No toca
   `PROC_PROCESAR_PAGOS_YF`.
3. Rollback: volver a aplicar `rollback/<fecha>-01-PRV_REACTIVAR_CONFIG_AL_DIA-integrantes-rollback.sql` (versión del
   change anterior). Los integrantes ya reactivados no vuelven atrás solos: se reconstruyen desde
   `HIST_CONFIG_CUOTA_PER_CLI`.
