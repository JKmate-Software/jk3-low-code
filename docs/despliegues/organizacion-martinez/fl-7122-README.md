# Despliegue fl-tarea-7122-combo-gasto-moratorio en Organización Martínez S.A.

Tarea JKmate #7122, ticket #75522. Corrige la regresión de la #7099 en Martínez: el cobro con punitorio fallaba con
`validation error for column DET_COMPROBANTES_GASTOS.CONDICION_IMPUESTO, value null` porque el combo "Cat. Cliente
Moratorio" mandaba la categoría de gasto como `COD_GASTO`. En PLENITEST no se vio porque la categoría 2 y el gasto 2
comparten código. Con este paquete la pantalla tiene un segundo combo "Gasto Moratorio" (gastos de la categoría
elegida) y `PROC_PROCESAR_PAGOS_YF` rechaza con un mensaje claro un gasto que no existe, sin grabar nada.

Lo aplica el desarrollador a mano en la base del cliente: estos scripts no pasan por `db-scripts/` ni por
`jkmate-apply`.

## Archivos

| Archivo | Qué es |
|---|---|
| `fl-7122-00-verificacion-previa.sql` | Solo `SELECT`. Categorías de cada perfil con su cantidad de gastos, gastos cargados, firma y versión de `PROC_PROCESAR_PAGOS_YF`, y si los objetos nuevos ya existen |
| `fl-7122-01-proc_get_gastos_x_cat_gasto.sql` | SP nuevo `PROC_GET_GASTOS_X_CAT_GASTO` (lista los gastos de una categoría para el combo) |
| `fl-7122-02-proc_procesar_pagos_yf.sql` | `PROC_PROCESAR_PAGOS_YF` tal como está en DESARROLLO (PLENITEST) al 2026-12-04: la versión de la #7099 más el rechazo de un `COD_GASTO` inexistente con punitorio. Misma firma |

## Pasos

1. Correr `fl-7122-00-verificacion-previa.sql` en la base del cliente.
   - Consulta 1: todas las categorías con `CANT_GASTOS` >= 1. Si alguna da 0, el cobro con punitorio con esa
     categoría se va a frenar en pantalla: dar de alta el gasto (con su condición impositiva) antes de seguir. La
     contingencia que se cargó en Martínez (gasto y categoría con el mismo código) sigue sirviendo: el combo lista ese
     gasto y lo selecciona solo.
   - Consulta 2: informativa, es lo que va a mostrar el combo "Gasto Moratorio".
   - Consulta 3: `ESTADO_FIRMA` = `OK` y `TIENE_7099` = 1. Si no, el cliente no tiene la versión de la #7099
     (paquete `fl-7099-*`): no seguir.
   - Consulta 4: `SP_EXISTE` y `WS_EXISTE` en 0. Si dan 1, revisar antes de pisarlos.
2. Respaldar en el cliente el `PROC_PROCESAR_PAGOS_YF` actual (extraer su DDL) y guardarlo acá como
   `fl-7122-rollback-proc_procesar_pagos_yf.sql`.
3. Correr `fl-7122-01-proc_get_gastos_x_cat_gasto.sql` y después `fl-7122-02-proc_procesar_pagos_yf.sql`, cada uno
   completo y por separado (cada uno lleva su `SET TERM`).
4. Actualizar en el cliente el formulario `abm/imputyfacturacion` (1111111704) y el webservice
   `PROC_GET_GASTOS_X_CAT_GASTO` (parámetro `P_COD_CAT_GASTO`, tipo Integer), desde la versión enviada a la central.
   El formulario se envía a la central al archivar el change; enviar sube también el webservice. Volver a correr la
   consulta 4: tiene que dar `SP_EXISTE` = 1 y `WS_EXISTE` = 1.
5. Probar en el cliente un cobro de una cuota sin factura con punitorio:
   - al elegir la categoría se carga el combo "Gasto Moratorio" (si hay un solo gasto queda elegido);
   - la factura lleva la línea del gasto elegido y la cuota queda con `PUNITORIO`.

## Rollback

1. Correr el respaldo del paso 2 (`fl-7122-rollback-proc_procesar_pagos_yf.sql`).
2. Volver el formulario a la versión anterior y quitar el webservice `PROC_GET_GASTOS_X_CAT_GASTO`.
3. `DROP PROCEDURE PROC_GET_GASTOS_X_CAT_GASTO;` (después de quitar el webservice, que lo usa).

El formulario nuevo con el `PROC_PROCESAR_PAGOS_YF` viejo, o al revés, no rompe lo que hoy funciona, pero se
despliegan juntos.

## Qué no incluye

- La rama de nota de débito (cuota con factura previa): no cambia. El rechazo de un gasto inexistente también la
  alcanza, porque está en `PROC_PROCESAR_PAGOS_YF` antes de cualquier escritura.
- El interés prorrateado (Tepic): ahí ambos combos siguen ocultos, como hoy.
- Cobros con descuento y punitorio en la misma factura: en DESARROLLO fallan con `FK_DET_COMPROBANTES_DESCUE_ART`
  (`PROC_INSERT_DETCOMP_DESC_XDETFI` guarda el código de gasto como artículo de referencia del descuento). Es
  anterior a este change y no se toca acá.
