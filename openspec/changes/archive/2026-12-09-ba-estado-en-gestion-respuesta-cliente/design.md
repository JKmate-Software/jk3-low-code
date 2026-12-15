## Context

Ver `proposal.md` - Why. El punto de enganche es `PROC_INS_MEN_TICKET_PORTAL`: ya resuelve, al
principio del bloque de inserción de mensaje, si el ticket tiene asociado `COD_RESULTADO_RECLAMO`
vigente (variable `COD_RESULTADO_RECLAMO`, parámetro de salida con el mismo nombre) y si
`FN_MCP_PERFIL() = 2` identifica al usuario como cliente (rama que ya fuerza
`P_NUEVO_COD_RESULTADO_RECLAMO = NULL` para que un cliente no pueda elegir estado a mano). El
cambio de estado automático debe ocurrir dentro del bloque `IF (:P_MENSAJE IS NOT NULL) ... END`
existente, reusando el mismo hito que ya se inserta en `DET_RECLAMOS_CLIENTES` para el mensaje (no
agregar un segundo `INSERT`).

## Goals / Non-Goals

**Goals:**
- Resolver los códigos de "ESPERANDO INFORMACIÓN DEL CLIENTE" y "EN GESTIÓN" vía macro, no
  hardcodeados, siguiendo la convención ya usada en este mismo SP (`COLENVPRES` → `PRESPENTI`).
- No alterar el contrato de entrada/salida de `PROC_INS_MEN_TICKET_PORTAL` (mismos parámetros,
  mismo `RETURNS`).

**Non-Goals:**
- No se toca el flujo de "PRESUPUESTO PENDIENTE APROBACIÓN" (`COLENVPRES`/`PRESPENTI`), que sigue
  funcionando igual y es mutuamente excluyente con este caso (son estados distintos).
- No se agregan notificaciones nuevas (mail/push) - eso quedó explícitamente fuera de alcance en la
  tarea JKmate #7132.

## Decisions

- **Macros nuevas en `CONFIGURACION_GENERAL` en vez de hardcodear los IDs 19/14**: decisión
  confirmada con el desarrollador. Alternativa descartada: comparar directo contra los literales
  `19`/`14` - más simple pero frágil ante una futura renumeración de `RESULTADOS_RECLAMOS`, e
  inconsistente con el resto del mismo SP (que ya usa el patrón de macro para
  `COD_RESULTADO_RECLAMO` configurables).
  - Nombres propuestos (≤10 caracteres, mismo largo que `COLENVPRES`/`PRESPENTI`): `ESPINFOCLI`
    (ESPERANDO INFORMACIÓN DEL CLIENTE → `VALOR_ENTERO = 19`) y `ENGESTION` (EN GESTIÓN →
    `VALOR_ENTERO = 14`). A confirmar el `MODULO`/`ETIQUETA` exactos con el desarrollador al
    redactar el script (replicar el patrón de la fila `PRESPENTI` ya existente en
    `CONFIGURACION_GENERAL`).
- **Hook point**: dentro del `IF (:P_MENSAJE IS NOT NULL)` existente, no en un bloque nuevo
  separado, para que la transición de estado quede asociada al mismo hito/mensaje del cliente en
  `DET_RECLAMOS_CLIENTES` (consistente con cómo el SP ya maneja otros cambios de estado
  implícitos, p. ej. la rama de `P_NUEVO_COD_RESULTADO_RECLAMO`).
- **Condición de disparo**: únicamente cuando `FN_MCP_PERFIL() = 2` (cliente) y el
  `COD_RESULTADO_RECLAMO` vigente (ya resuelto por el SP antes del bloque de mensaje) es el de
  `ESPINFOCLI`. No se evalúa como un `ELSE IF` genérico de cambio de prioridad/tipo - es una
  transición puntual con una sola condición de entrada y un solo estado de salida posible.

## Risks / Trade-offs

- [Otro flujo del mismo SP cambia el estado en la misma invocación] → No aplica en la práctica:
  las otras ramas que mueven `COD_RESULTADO_RECLAMO` (`P_NUEVO_COD_RESULTADO_RECLAMO`) ya están
  forzadas a `NULL` para perfil cliente, así que no hay conflicto de doble escritura del estado en
  la misma llamada.
- [Las macros no están cargadas en todos los ambientes] → El script de BD (ver `tasks.md`) incluye
  el `INSERT` de ambas filas en `CONFIGURACION_GENERAL`; si la macro no existe, el SP se comporta
  igual que hoy ante macro faltante (ver manejo ya existente para `COLENVPRES`/`PRESPENTI`: error
  explícito en vez de fallar en silencio).

## Migration Plan

Sin migración de datos. El script en `db-scripts/detalle_ticket/pendientes/` agrupa el `CREATE OR
ALTER` del SP y el `INSERT` de las 2 macros; se aplica en un único paso tras confirmación del
desarrollador (ver `tasks.md`). Sin rollback automático: revertir sería otro script `CREATE OR
ALTER` con la versión anterior del SP y un `DELETE` de las 2 filas de macro, si hiciera falta.
