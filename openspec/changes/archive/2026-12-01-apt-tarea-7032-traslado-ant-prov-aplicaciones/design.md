# Design

## Context

Flujo actual del formulario `abm/traslado_anticipo_proveedores` (ver proposal.md, Why):

```
Actualizar (111161021) ─▶ llenarGrilla() ─▶ PROC_GET_MOV_TRASL_ANTI
                                               └─ inserta el lote en SEMI_PAGOS_ANTIC_TRASL_PROV (FILTRO nuevo):
                                                  una fila por factura + anticipo + fecha de aplicación (CC.FECHA_PAGO),
                                                  solo cuotas con COD_MOVIMIENTO_TRAS_ANT IS NULL
Tildar filas ─▶ PROC_SEL_TRASL_ANT_PROV (SELECCION 0/1 por CLAVE_UNICA o todo el lote)
Procesar (BTN_PROCESAR) ─▶ PROC_GEN_TRASL_ANT_PROV_JK3(FILTRO, ...)
                                ├─ agrupa las filas seleccionadas por anticipo/proveedor/fecha/cuenta → 1 traslado
                                └─ UPDATE CUOTAS_PROVEEDORES ... WHERE COD_MOVIMIENTO_FONDO = anticipo   ← marca todo el anticipo
                       ─▶ éxito: limpiarGrilla()  (el lote sigue con SELECCION = 1)
```

La fila del lote no guarda la clave de la cuota (`COD_CREDITO_PROVEEDOR`/`CUOTA`/`PAGO`), pero sí
`COD_COMPROBANTE_PROVEEDOR`, `COD_MOVIMIENTO_FONDO` y `FECHA_APLICACION` (= `CC.FECHA_PAGO`, ambos
`DATE`), que es exactamente la clave con la que `PROC_GET_MOV_TRASL_ANTI` agrupó las cuotas.

## Goals / Non-Goals

**Goals:**
- Que el marcado de cuotas y el total del traslado salgan del mismo conjunto de aplicaciones.
- Que reprocesar (doble clic, otra pestaña, otra sesión) no genere traslados de más.

**Non-Goals:**
- Cambiar la estructura de `SEMI_PAGOS_ANTIC_TRASL_PROV` ni la firma de los SP.
- Cambiar `PROC_GET_MOV_TRASL_ANTI` (compartido con `abm/gen_asiento_contra_anticipo`).
- Corregir datos ya generados.

## Decisions

1. **Identificar las aplicaciones por comprobante + anticipo + fecha de aplicación, sin tocar el
   lote.** Las cuotas de una fila son `CUOTAS_PROVEEDORES` con el `COD_CREDITO_PROVEEDOR` del
   comprobante de la fila, el mismo `COD_MOVIMIENTO_FONDO` y `FECHA_PAGO = FECHA_APLICACION`, sin
   traslado. Alternativa descartada: agregar la clave de cuota a la tabla `SEMI_` y cambiar
   `PROC_GET_MOV_TRASL_ANTI`; implica DDL y tocar un SP compartido para ganar precisión que la clave
   actual ya da (el SP de llenado agrupa con esa misma clave).
2. **Recalcular antes de generar** (paso 1 del SP): cada fila seleccionada toma como importe la suma
   de sus aplicaciones aún libres; las que quedan en 0 se deseleccionan. Cubre el doble clic, el
   lote viejo y la concurrencia entre sesiones sin bloquear nada. Si dos filas del lote representan
   las mismas aplicaciones (el SP de llenado genera una fila por cada renglón de débito activo del
   anticipo), solo cuenta la de menor `CLAVE_UNICA`, para no duplicar el importe. Alternativa
   descartada: validar solo en el JS (no cubre otra sesión ni una llamada directa al webservice).
3. **Un traslado por anticipo + proveedor + fecha + cuenta, por el total** (se mantiene el criterio
   actual del SP de JK3). Uno por aplicación no agrega información contable y multiplica
   comprobantes.
4. **Dejar el lote deseleccionado al terminar** (`SELECCION = 0`), en lugar de borrarlo: el lote
   sigue siendo descartable por la limpieza habitual, y un reproceso devuelve `RESULTADO = 0` con
   mensaje en vez de generar.
5. **Formulario: recargar en vez de limpiar.** `BTN_PROCESAR` llama a `llenarGrilla()` tras el
   éxito (nuevo `FILTRO`, solo filas pendientes); `llenarGrilla()` vacía la grilla y
   `varForm.filtro` cuando no hay filas. Errores con `BSAlert` (convención: sin `alert`, ningún
   fallo silencioso).
6. **Listado para contabilidad** como `.md` en `docs/` armado con `SELECT` de solo lectura sobre
   tepic-prod (`firebird-clientes`, base `tepic-prod`), con joins y tablas derivadas (sin `EXISTS`
   correlacionados, lentos en esa base). Clasificación por anticipo: aplicado vs. trasladado vigente
   (tipo de comprobante de traslado 10884, sin anular), más los traslados sin ninguna cuota que los
   referencie y las cuotas vinculadas a un traslado de otro anticipo o de otra fecha.

## Risks / Trade-offs

- [Un anticipo con dos renglones de débito activo en cuentas distintas] → hoy el lote tiene una fila
  por cuenta; con la decisión 2 se traslada una sola vez, contra la cuenta de la primera fila. Antes
  se trasladaba dos veces. Se documenta en el listado si aparece algún caso.
- [Dos sesiones procesando el mismo anticipo exactamente a la vez] → el recálculo reduce la ventana
  pero no la elimina; el segundo `UPDATE` de cuotas encuentra `COD_MOVIMIENTO_TRAS_ANT` ya cargado y
  el traslado sale sin cuotas vinculadas. Riesgo bajo (proceso de un solo usuario contable); el
  listado lo detecta como "traslado sin cuotas".
- [Comparación de fechas] → `CUOTAS_PROVEEDORES.FECHA_PAGO` y `SEMI_...FECHA_APLICACION` son `DATE`;
  si alguna vez se cambia a `TIMESTAMP`, el vínculo deja de encontrar las cuotas.

## Migration Plan

1. Respaldo del SP actual en `db-scripts/traslado_anticipo_proveedores/rollback/`.
2. Aplicar el script en DESARROLLO (con ok del programador, vía `jkmate-apply`), editar los dos
   eventos, compilar y verificar.
3. Pase a tepic-prod por el circuito de migraciones (ClienteFlutterMigraciones) y envío del
   formulario a la central.
4. Rollback: correr el `-rollback.sql` y volver a la versión anterior de los eventos (versión previa
   en `PROC_SET_EVENTO_PROC_SIST_CTRL` o reenviando el `.js` original).
