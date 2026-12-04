## Context

`PROC_GENE_ORDENES_SERV_SEP_JK3` (en DESARROLLO es igual al de plenitud-prod) genera, por cada proveedor
pendiente del servicio de sepelio, la cabecera en `COMPROBANTES_PROVEEDORES`
(`COD_PROCESO_SISTEMA = COD_PROCESO_INICIAL` del modelo), un `CIRCUITO_PROCESO` nuevo, el paso inicial en
`CIRCUITO_PROCESO_HISTORIAL` y los renglones en `DET_COMPROBANTES_PROVEEDORES` sin datos de autorización.

La carga manual reparte la misma regla en dos SPs, que son la referencia de comportamiento:
- `PROC_INSERT_DET_NOTAS_PEDIDOS`: si `ESTACIONES_PROCESO_EJECUTA.AUTORIZA_AUTOMATICO` del usuario para
  el proceso y la sucursal es 1, graba `COD_USUARIO_AUTORIZO` y `FECHA_HORA_AUTORIZO = CURRENT_TIMESTAMP`.
- `PROC_INSERT_NOTAS_PEDIDOS`: con la misma marca, si el paso siguiente del circuito es un proceso con
  `ES_PROCESO_AUTORIZACION = 1` y todavía no está en el historial, lo inserta.

## Goals / Non-Goals

**Goals:**
- Que la orden generada desde servicio de sepelio quede autorizada exactamente en los mismos casos que una
  OC cargada a mano, sin cambiar la firma ni el resultado del SP.

**Non-Goals:**
- Cambiar `PROC_DET_REM_CIRCUITOS_COMPRAS` o `LIST_CIRCUITOS_PENDIENTES` (la inconsistencia entre la grilla
  y la remisión para OC sin autorizar sigue existiendo para otros orígenes).
- Corregir `COMPROBANTES_PROVEEDORES.COD_CIRCUITO` (hoy recibe el código de modelo).
- Tocar el evento del formulario.

## Decisions

- **Lógica dentro del SP, sin llamar a `PROC_INSERT_DET_NOTAS_PEDIDOS`/`PROC_INSERT_NOTAS_PEDIDOS`.**
  Esos SPs insertan su propia cabecera/renglón y calculan alícuotas: reutilizarlos cambiaría lo que
  graba la generación de sepelio. Se replica solo la regla de autorización.
  Alternativa descartada: relajar `PROC_DET_REM_CIRCUITOS_COMPRAS` para circuitos sin autorización
  (opción C de la exploración): afecta la remisión de todos los circuitos.
- **La marca se lee una vez por llamada**, después de resolver `COD_PROCESO` y `COD_SUCURSAL`, en una
  variable (`AUTORIZA_AUTOMATICO`, `COALESCE` a 0), y el proceso de autorización siguiente en otra
  (`COD_PROCESO_AUTORIZA`), porque son iguales para todas las órdenes del guardado.
- **Renglones**: el `INSERT INTO DET_COMPROBANTES_PROVEEDORES` agrega `COD_USUARIO_AUTORIZO` y
  `FECHA_HORA_AUTORIZO` con `IIF(:AUTORIZA_AUTOMATICO = 1, ...)`, en vez de un `UPDATE` posterior.
- **Historial**: si corresponde, se inserta el paso de autorización inmediatamente después del paso
  inicial, con el mismo `COD_CIRCUITO`, `CURRENT_TIMESTAMP`, `GEN_ID(GEN_CIRCUITO_PROCESO_HISTORIAL, 1)` y
  `COD_USUARIO`, igual que el insert del paso inicial del propio SP.
- Sin `WHEN ANY` ni contrato `RESULTADO`/`MENSAJE_ERROR`: el SP mantiene su firma y estilo actuales.

## Risks / Trade-offs

- [Circuito 37: órdenes de sepelio que antes pasaban por autorización manual quedan autorizadas solas para
  usuarios con la marca en el proceso 30] → Es el mismo comportamiento que la carga manual y lo que
  configuró el cliente; se avisa en el mensaje al cliente y en el Impact.
- [`SELECT ... INTO` del paso de autorización devuelve más de una fila si un modelo tuviera dos pasos
  siguientes] → Los modelos actuales tienen un solo paso siguiente; se usa `FIRST 1` para no romper.
- [Despliegue en Plenitud separado del change] → El SP se sube por el circuito habitual; hasta entonces
  las órdenes nuevas se corrigen con el script de `docs/despliegues/plenitud/`, que es idempotente.

## Migration Plan

1. Respaldo del SP actual en `rollback/`, aplicar el script en DESARROLLO (`jkmate-apply`).
2. Desplegar en Plenitud y volver a correr `docs/despliegues/plenitud/dm-ticket-75611-autorizar-oc-servicios-sepelio.sql`
   para las órdenes generadas antes del despliegue.
3. Rollback: aplicar `rollback/proc-gene-ordenes-serv-sep-autoriza-rollback.sql`.
