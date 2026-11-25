**Tarea JKmate:** #6935 -- Permitir cambiar artículo exento <-> IVA 0% en comprobantes de proveedores contabilizados

# Proposal

## Why

En `abm/modificarComprobantesProveedores`, el cambio de artículo de un renglón de un comprobante contabilizado exige que el artículo nuevo tenga la misma cuenta de compra y la misma alícuota, sin quedar exento ni no gravado (tarea 6892). Por eso, no se puede pasar un renglón de un artículo exento a uno de IVA 0% (ni al revés) sin descontabilizar. Sin embargo, ese cambio no altera el asiento: `GENERAR_ASIENTO_PROV` imputa `NETO + NO_GRAVADO + EXENTO` del renglón a la cuenta de compra (macros `CP_DARTNET`/`CP_DCONNET`) y el IVA 0% no tiene importe. Lo único que cambia es cómo se clasifica la operación en la DIOT.

Hoy, además:
- **IVA 0% → Exento** se rechaza ("no tiene la misma alícuota").
- **Exento → IVA 0%** se acepta sin validar (el renglón no tiene base gravable), pero copia los importes del original. El renglón queda con un artículo de 0%, el monto en `EXENTO` y sin fila de alícuota, así que la DIOT lo sigue tomando como exento.
- En cualquier cambio de artículo en un contabilizado, las filas de `DET_COMPROBANTES_PROV_ALICUOTAS` del renglón quedan con `ORDEN_DETALLE` apuntando al renglón borrado (no hay FK). En tepic-prod hay 34 filas huérfanas en 32 comprobantes.

## What Changes

- **Par Exento ↔ IVA 0% en un contabilizado.** Se permite cambiar el artículo de un renglón exento puro por uno de IVA 0%, y al revés, siempre que el artículo nuevo tenga la misma `COD_CUENTA_COMPRA`. IVA 0% significa artículo 'Gravado' cuya alícuota de compra para el proveedor es la 102. Los 'Gravado' sin alícuota no cuentan. Un renglón es "exento puro" si todo su total está en `EXENTO`, y "0% puro" si todo su total está en `NETO`, con `IVA`, `IMPUESTO`, `NO_GRAVADO` y percepciones en 0.
- **Importes reclasificados.** En ese par, el renglón nuevo conserva el `TOTAL`, `IMPORTE` y `CANTIDAD` del original. El monto pasa de `EXENTO` a `NETO` (destino 0%) o de `NETO` a `EXENTO` (destino exento). La cabecera ajusta `NETO` y `EXENTO` en el mismo monto; su total y sus cuotas no cambian.
- **Fila de alícuota.**
  - Destino 0%: se inserta una fila en `DET_COMPROBANTES_PROV_ALICUOTAS` (alícuota 102, tipo 55, `IMPORTE` 0, `ES_IVA` 1) vinculada al renglón nuevo, igual que la corrección de la 6831.
  - Destino exento: se borran las filas de alícuota 102 del renglón.
- **Alícuotas trasladadas (corrección).** En cualquier otro cambio de artículo en un contabilizado, las filas de alícuota del renglón original pasan al renglón nuevo, con sus condicionales. Ya no quedan huérfanas. Las 34 filas huérfanas existentes no se reparan.
- **Sin cambios:**
  - el resto de los cambios de alícuota en un contabilizado (siguen rechazados con el mensaje actual);
  - el asiento de módulo y el asiento contable;
  - los comprobantes no contabilizados;
  - la división de renglón;
  - el JS y la estructura del formulario.

## Capabilities

### New Capabilities
<!-- ninguna -->

### Modified Capabilities
- `modificarComprobantesProveedores/cambio-articulo-renglon`:
  - "Validaciones del artículo nuevo" admite el par Exento ↔ IVA 0% en un contabilizado.
  - "Previsualización del cambio" y "Confirmación del cambio" reclasifican los importes en ese par.
  - Se agrega un requisito para las filas de alícuota del renglón en un contabilizado: alta y baja de la fila de IVA 0% y traslado de las demás.

## Impact

- **Código / formulario**: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/`, sin cambios. El JS (`FORM_SCRIPTS.js`: `calcularCambioArticulo`, `confirmarCambioArticulo`) ya muestra los importes y el `MENSAJE_ERROR` que devuelve la base.
- **Tools MCP (estructura)**: ninguna.
- **BD**: sin cambios de esquema. Se modifican dos SPs existentes con `CREATE OR ALTER`, con respaldo previo en `rollback/` y la misma firma:
  - `PRV_CALC_CAMBIO_ART_PROV`: excepción del par Exento ↔ IVA 0% en la rama de contabilizado, con los importes reclasificados.
  - `PROC_UPD_CAMBIO_ART_RENG_PROV`: en un contabilizado, inserta o borra la fila de IVA 0%, traslada las demás filas de alícuota al renglón nuevo y ajusta `NETO`/`EXENTO` de la cabecera.
- **Consumidores (`JKMT_DONDE_SE_USA` y `RDB$DEPENDENCIES`)**:
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservice `PROC_UPD_CAMBIO_ART_RENG_PROV`. Misma firma, lógica interna nueva.
  - `abm/modificarComprobantesProveedores` (riesgo MEDIO): webservice `PROC_SET_CAMBIO_ART_RENG_PROV`, a través de `PRV_CALC_CAMBIO_ART_PROV`. Misma firma; cambian los importes de la previsualización para el par.
  - `PRV_CALC_CAMBIO_ART_PROV` no tiene consumidores fuera de este circuito: lo llaman `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`, y `JKMT_DONDE_SE_USA` no devuelve nada.
- **Dependencias**: ninguna nueva en `dependencias.json`.
- **Fuera de alcance**:
  - Las 34 filas de alícuota huérfanas de tepic-prod.
  - Artículos 'Gravado' sin alícuota.
  - Exento → alícuota distinta de 0% sobre un renglón exento puro: hoy se acepta con los importes del original (escenario "Contabilizado sin base gravable") y no se toca.
  - Regenerar asientos.
- **Caso testigo**: el que trae la tarea (0-0000-01012025) no existe en DESARROLLO ni en tepic-prod. DESARROLLO no tiene la alícuota 102 ni el tipo 55, así que ahí solo se prueba la regresión. El par se prueba al migrar a Tepic, donde hay pares Exento/102 de la misma cuenta en la 5094, la 5080 y la 5093, entre otras (ver `tasks.md`, "Workflow follow-up").
