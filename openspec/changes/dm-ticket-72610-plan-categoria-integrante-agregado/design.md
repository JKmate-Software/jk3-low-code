## Context

Ver `proposal.md` (Why). Flujo actual al agregar un integrante en `abm/modificarcontratos`:

```
BTNGUARDAR_CLICK
  -> ws_crm_agregar_beneficiario -> PROC_INSERT_PRE_CONFIG_CLI_JK3   (solo PRE_CONFIG_CLIENTE)
  -> sincronizarContrato -> ws_crm_sincronizar_preconfig_temporales
       -> PROC_SYNC_PRE_CONFIG_CUOTAS
            COD_PLAN_MAESTRO = FIRST 1 COD_PLAN_SERVICIO de CONFIG_CUOTA_PER_CLI_TEMP (sin orden)
            por cada integrante sin fila y sin baja: INSERT ... COD_PLAN_SERVICIO = COD_PLAN_MAESTRO
  -> servicioExpresiones -> jkmtEvalConfig / jkmtEvalConfigAgregado (recotiza)
```

En la venta inicial, `PROC_INSERT_PRE_CONFIG` borra las filas temporales y, por cada integrante,
usa `FIRST 1 PLAN_SERV_SOC_CAT_AFILIADO` de su categoría con fallback al `COD_PLAN_MAESTRO` del
producto (`PRODUCTOS_SERV_SOC`).

Estado verificado el 2026-12-03: `PROC_SYNC_PRE_CONFIG_CUOTAS` y `PROC_INSERT_PRE_CONFIG` tienen el
mismo código en DESARROLLO, plenitud-test y plenitud-prod. `PLAN_SERV_SOC_CAT_AFILIADO` en
Plenitud (test y prod): 520 MASCOTA 1 -> 81, 523 MASCOTA 2 -> 82, 524 PLENIPET -> 201; en DESARROLLO:
45 MASCOTA -> 26.

## Goals / Non-Goals

**Goals:**
- El integrante agregado después del alta recibe el mismo plan que en la venta inicial cuando su
  categoría tiene plan asignado.
- El plan por defecto es determinista (el del menor `ORDEN`).

**Non-Goals:**
- Replicar el fallback del alta al plan maestro del producto (ver Decisión 2).
- Agregar a los integrantes nuevos los adicionales `PRE_INCLUIDO` del producto.
- Tocar `PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO`, el JS o los webservices.
- Corregir datos ya cargados.

## Decisions

1. **Resolver el plan en `PROC_SYNC_PRE_CONFIG_CUOTAS`, no en el JS ni en
   `PROC_INSERT_PRE_CONFIG_CLI_JK3`.** Es el único punto que inserta la fila del integrante nuevo
   en `CONFIG_CUOTA_PER_CLI_TEMP`, y lo usan todos los formularios que agregan integrantes a una
   solicitud. Alternativa descartada: actualizar el plan desde el JS después de sincronizar (otra
   llamada, condición de carrera con `servicioExpresiones` y lógica duplicada por formulario).

2. **Fallback al plan del primer integrante por `ORDEN`, no al plan maestro del producto.** Para las
   categorías sin plan asignado (titular, cónyuge, hijos, 532 MASCOTA) se conserva el comportamiento
   actual: el integrante agregado comparte el plan del titular, que puede haber sido cambiado por el
   vendedor (`ws_crm_cambiar_plan_cliente`). Pasar al plan maestro del producto cambiaría el plan de
   todos los humanos agregados, que no es parte del reclamo. Se agrega `ORDER BY ORDEN` porque el
   `FIRST 1` actual no garantiza qué fila devuelve.

3. **Preferir el plan vigente, sin descartar los vencidos.** Una categoría puede tener varios planes
   en `PLAN_SERV_SOC_CAT_AFILIADO` (lo prevé la spec `generacion_servicios_sociales/
   planes-por-categoria-afiliado`, que ofrece en `ddlPlan` solo los vigentes). Se ordena por
   vigencia, con el mismo cálculo de `VIGENTE` que `PROC_GET_PLANES_SERV_COMPAT_CAT`
   (`CURRENT_DATE BETWEEN COALESCE(FECHA_VIGENCIA_DESDE, 2001-01-01) AND
   COALESCE(FECHA_VIGENCIA_HASTA, 2070-01-01)` sobre `PLAN_SERVICIOS_SOCIALES`), y después por
   `COD_PLAN_SERVICIO_SOCIAL` para que el resultado sea determinista.
   Alternativa descartada: **filtrar** solo vigentes. Al 2026-12-03, 81 (MASCOTA 1) y 82 (MASCOTA 2)
   de Plenitud tienen `FECHA_VIGENCIA_HASTA` 1900-01-01, y el único plan por categoría de DESARROLLO
   (45 -> 26) venció en 2020. Con un filtro estricto esas mascotas volverían a quedar con el plan del
   titular, que es justo el error del ticket, y no se podría probar en DESARROLLO.
   El alta (`PROC_INSERT_PRE_CONFIG`, fuera de alcance) sigue con `FIRST 1` sin orden ni vigencia:
   con una sola fila por categoría, como hoy, ambos eligen el mismo plan.

4. **Sin contrato `RESULTADO`/`MENSAJE_ERROR` nuevo.** Es un cambio de lógica interna de un SP
   existente: se mantiene su firma y su salida (`RESULTADO`) para no afectar a los cinco
   consumidores. Se agrega el encabezado de comentario de la convención (Nombre / Descripción /
   Última modificación).

## Risks / Trade-offs

- [Un integrante humano de una categoría con plan asignado cambia de plan al agregarse] -> Es el
  comportamiento del alta para esa misma categoría; en Plenitud solo están mapeadas categorías de
  mascotas. Se verifica con un integrante humano en la prueba de DESARROLLO.
- [`ORDER BY ORDEN` elige una fila distinta a la de hoy] -> En las solicitudes revisadas el
  integrante de orden 1 es el que sale primero; el resultado práctico es el mismo y deja de depender
  del orden físico.
- [El importe del integrante depende de la recotización] -> En DESARROLLO `jkmtEvalConfigAgregado`
  (`PRJ_FUTURO`) es un stub; el importe se verifica con `JKMT_EVAL_CONFIG` corrido a mano (con ok del
  desarrollador), como en el change anterior, y en plenitud-test por pantalla.

- [Con varios planes vigentes para una categoría, el desempate por menor código es arbitrario] ->
  Hoy no hay ninguna categoría con más de un plan; si se configura, el criterio queda documentado
  aquí y se puede ajustar sin cambiar la firma.
- [El alta y la sincronización eligen distinto si una categoría tiene planes vigentes y vencidos] ->
  El alta no mira la vigencia; queda como posible ajuste aparte de `PROC_INSERT_PRE_CONFIG`.

## Migration Plan

1. Extraer el respaldo (`rollback/dm-ticket-72610-proc-sync-plan-categoria-rollback.sql`, ya
   escrito con la versión vigente) y confirmar que sigue igual a DESARROLLO antes de aplicar.
2. Aplicar `pendientes/dm-ticket-72610-proc-sync-plan-categoria.sql` en DESARROLLO (`jkmate-apply`).
3. El desarrollador migra el SP a plenitud-test (ClienteFlutterMigraciones) y valida con el cliente;
   después, a producción.
4. Rollback: aplicar el archivo de `rollback/`; no hay datos que revertir.
