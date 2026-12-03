# Ticket 75576: verificación del filtro de autorización por circuito

Change: `ap-ticket-75576-remision-oc-circuito-sin-autorizacion` (task 1.3). Fecha: 2026-12-02. Consultas
de solo lectura, salvo el tramo de prueba indicado abajo.

## DESARROLLO (después de aplicar `PROC_DET_REM_CIRCUITOS_COMPRAS`)

Tramos de `DET_CIRCUITOS_MODELOS` que llegan a un proceso de remisión:

| Hasta | Modelo | Desde | `ES_PROCESO_AUTORIZACION` | Renglones pendientes sin autorizar | Autorizados |
|---|---|---|---|---|---|
| 7 Remision orden compra | 14 | 6 Aut gcia orden compra | 1 | 0 | 12 |
| 7 Remision orden compra | 16 | 6 Aut gcia orden compra | 1 | 0 | 0 |
| 32 Remision de orden de compra JK3 | 20 | 36 Autorizacion gerencia JK3 | 1 | 0 | 0 |

DESARROLLO no tiene un circuito sin paso de autorización antes de la remisión: todos siguen exigiendo
`COD_USUARIO_AUTORIZO`, sin cambios.

## plenitud-prod (solo lectura)

| Modelo | Desde | `ES_PROCESO_AUTORIZACION` | Sin autorizar | Autorizados |
|---|---|---|---|---|
| 27 Circuito Compras Servicios | 30 Orden de compra | 0 | 0 | 161 |
| 37 DESDE ORDEN DE COMPRA | 31 Autorizacion de Orden de Compra | 1 | 0 | 2 |

El flag confirma el criterio: con el SP nuevo, el modelo 27 deja de exigir la autorización y el 37 la
sigue exigiendo. Hoy no hay renglones sin autorizar en ninguno de los dos porque soporte autorizó las
OC pendientes como mitigación (en la exploración, el 37 tenía 20).

## Prueba con dato de prueba en DESARROLLO

Tramo de prueba `DET_CIRCUITOS_MODELOS (20, 12 Cotizacion -> 32 Remision JK3)`, con OBSERVACIONES
"PRUEBA ticket 75576 - borrar al terminar". `12` no es un proceso de autorización. Con JAKEMATE (370,
ejecuta 32 en la sucursal 14):

- `PROC_DET_REM_CIRCUITOS_COMPRAS(32, 370, NULL, NULL)` → filtro 3109.
- `PROC_GET_DET_CIRCUITOS_COMPRAS(3109, ...)` → 6 renglones de las OC O-0001-00008879, 8880 y 8881
  (129166 a 129168), todos con `COD_USUARIO_AUTORIZO` nulo, desde el proceso 12, con `UNIDAD_STOCK`,
  `UNIDAD_COMPRA`, `CLAVE_UNIDAD_STOCK` y `CLAVE_UNIDAD_COMPRA` = "UNIDAD".

Antes del cambio esos renglones no se listaban (filtro fijo `COD_USUARIO_AUTORIZO IS NOT NULL`).

El tramo de prueba se borró el mismo día. La prueba en el navegador (task 3.1) pasa a la base de testing
de Plenitud, a pedido del desarrollador.
