## Context

Ver proposal.md (Why). `PROC_GET_ADIC_IND_DISP` usa `PCOD_PLAN_SERVICIO` en el `NOT IN (SELECT
COD_PLAN_SERVICIO_SOC_ADIC FROM PLAN_SERV_SOC_PLAN_ADIC WHERE COD_PLAN_SERVICIO_SOCIAL = :PCOD_PLAN_SERVICIO)` de
cada rama. Con NULL la subconsulta queda vacía y no excluye nada. (El `COALESCE(:PCOD_PLAN_SERVICIO,
PS.COD_PLAN_MAESTRO)` del inicio carga una variable que no se vuelve a usar, así que no influye.)

## Goals / Non-Goals

**Goals:**
- Pasar el plan del titular a `PROC_GET_ADIC_IND_DISP` desde `PROC_ADD_CREMACION_ROVIEDO`, sin cambiar la firma.

**Non-Goals:**
- Modificar `PROC_GET_ADIC_IND_DISP` o `PROC_GET_DATOS_TIT` (los usan otros formularios).
- Corregir el manejo de `RESULTADO` ni agregar el contrato `RESULTADO`/`MENSAJE_ERROR`: el SP existente conserva su
  contrato actual (`RESULTADO`/`MENSAJE`) para no tocar al consumidor.

## Decisions

- **Reutilizar `PROC_GET_DATOS_TIT`** para identificar al titular, en vez de escribir otra consulta. Ya resuelve el
  criterio sobre la misma tabla temporal (`CONFIG_CUOTA_PER_CLI_TEMP`, `FECHA_SALIDA IS NULL`,
  `CAT_AFILIADO.DESCRIPCION CONTAINING 'TITULA'`, `FIRST 1`). Alternativa descartada: usar
  `CONFIG_CUOTAS_PERIODICAS.COD_CLIENTE` o el menor `ORDEN`; ninguno es el criterio que ya usa el resto del CRM.
- **Obtener el plan una sola vez, antes del `FOR`**: el titular es único por configuración, así que se guarda en una
  variable nueva `COD_PLAN_TITULAR` y se usa como segundo argumento.
- **Sin manejo especial para NULL**: si no hay titular, la variable queda en NULL y se reproduce el comportamiento
  actual.

## Risks / Trade-offs

- [Que el titular no tenga categoría con "TITULA" en `CAT_AFILIADO.DESCRIPCION`] → se comporta como hoy (sin
  exclusión). Es el mismo criterio que usa `PROC_GET_DATOS_TIT` en el resto del CRM.
- [`PROC_GET_DATOS_TIT` hace `SUSPEND` siempre, también sin titular] → la consulta singleton devuelve una fila con
  `COD_PLAN_SERVICIO` NULL; no hay error de "multiple rows".

## Migration Plan

- Respaldo del DDL actual en `db-scripts/crm_cotizacion_productos/rollback/proc-add-cremacion-roviedo-plan-titular-rollback.sql`.
- Aplicar `db-scripts/crm_cotizacion_productos/pendientes/proc-add-cremacion-roviedo-plan-titular.sql` en DESARROLLO
  con `jkmate-apply`. Para revertir, aplicar el rollback.
