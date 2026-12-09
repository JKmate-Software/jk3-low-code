# Despliegue rg-ticket-75646-condicion-compra-vacia en Plenitud

Ticket JKmate #75646, tarea #7161. Lo aplica el desarrollador a mano en la base del cliente: estos scripts no pasan
por `db-scripts/` ni por `jkmate-apply`.

Corrige el error "The input string '' was not in a correct format" al abrir Factura de proveedores desde el circuito
de compras cuando la pre-factura no tiene condición de compra. Cambia solo las 5 guardas de
`cargarComprobanteProveedor()` (`||` -> `&&`) en el evento SCRIPTS de `abm/ordenescompra` (1002011537).

## Archivos

| Archivo | Qué es |
|---|---|
| `rg-ticket-75646-00-verificacion-previa.sql` | Solo `SELECT`. Versión vigente del SCRIPTS, que tenga las 5 guardas con `\|\|` una vez cada una, y que el trigger y el generador de `PROCESOS_SISTEMAS_EVENTOS` estén activos |
| `rg-ticket-75646-01-scripts-guardas.sql` | `INSERT ... SELECT` de una versión nueva del SCRIPTS a partir de la vigente (45560), con `REPLACE` de las 5 guardas, más un `SELECT` de verificación |

## Pasos

1. Correr `rg-ticket-75646-00-verificacion-previa.sql` en la base del cliente.
   - Consulta 1: la vigente tiene que ser `COD_PROCESO_SISTEMA_EVENTO` 45560, `LARGO` 175154 y
     `HASH_JS` 16618976697580125. Si es otra, alguien publicó una versión más nueva: no seguir y revisar si ya
     trae la corrección.
   - Consulta 2: `TIPO_OR`, `NRO_OR`, `COND_OR`, `SUC_OR` y `CC_OR` en 1; `COND_AND` y `YA_APLICADO` en 0.
   - Consulta 3: `TR_PROCESOS_SISTEMAS_EVENTOS_BI` con `INACTIVO` = 0 y `GENERADOR` >= `MAX_COD`.
2. Correr `rg-ticket-75646-01-scripts-guardas.sql`. El `INSERT` tiene que afectar **1 fila** (0 filas = hay una
   versión más nueva que la 45560; revisar). La verificación del final tiene que mostrar arriba la fila nueva con
   `LARGO` 175217, `CON_AND` 5, `CON_OR` 0 y `TICKET` > 0.
3. No hace falta recompilar: el HTML compilado (`PROCESOS_SISTEMAS.HTML`) no incluye el JS de los eventos, y la
   versión vigente es la de `FECHA_HORA_MODIFICACION` más reciente. Si el navegador sigue mostrando el error,
   recargar sin caché (Ctrl+F5).
4. Probar: abrir desde el circuito la factura de una pre-factura sin condición de compra (ej. 103397). Tiene que
   abrir sin error, con "Cond. Comp." vacía; al grabar sin elegirla aparece "Debe seleccionar una condición de
   compra"; elegida, graba normalmente.

## Rollback

La versión vigente es la más reciente por fecha. Para volver atrás, borrar la fila nueva (la del paso 2, con
`OBS_PROGRAMADOR` 'Ticket 75646: guardas || -> && en cargarComprobanteProveedor (despliegue manual)'):

```sql
DELETE FROM PROCESOS_SISTEMAS_EVENTOS
WHERE COD_PROCESO_SISTEMA = 1002011537 AND COD_TIPO_EVENTO = 1030
  AND COD_PROCESO_SISTEMA_EVENTO > 45560
  AND OBS_PROGRAMADOR = 'Ticket 75646: guardas || -> && en cargarComprobanteProveedor (despliegue manual)';
COMMIT;
```

Con eso vuelve a quedar vigente la 45560.

## Qué no incluye

- Los cambios posteriores de DESARROLLO en el formulario (completado de ceros del número de comprobante, nota de
  crédito de Santa Rosa). Cuando se publique la versión de la central, ya trae esta corrección.
- Completar la condición de compra con la del proveedor (a confirmar con el cliente).
- La línea con precio 0 de la factura 103400.
- Las órdenes de compra del circuito que se generan sin condición de compra.
