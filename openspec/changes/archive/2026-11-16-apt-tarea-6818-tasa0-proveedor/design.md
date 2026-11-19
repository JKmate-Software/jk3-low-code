# Design

## Context

Ver proposal.md (Why). Estado relevado en tepic-prod el 2026-11-16:

- **Cómo se modela la condición de un artículo**: `ARTICULOS.CONDICION_IMPUESTO_VENTA` ('Gravado',
  'Exento', 'No gravado'), más sus filas en `ARTICULOS_TIPOS_ALICUOTAS` (PK `COD_ARTICULO`,
  `COD_TIPO_ALICUOTA`). Los exentos y no gravados del proveedor 10258 no tienen filas ahí.
- **Modelo de tasa 0%**: CAFE-0909 tiene 'Gravado' y una única fila con `COD_TIPO_ALICUOTA` 55
  ("IVA 0%" en `TIPOS_ALICUOTAS`), `COD_ALICUOTA_COMPRA` y `COD_ALICUOTA_VENTA` 102 y
  `LIQUIDA_AUTOMATICAMENTE` 1.
- **Proveedor**: `PROVEEDORES_TIPOS_ALICUOTAS` (PK `COD_PROVEEDOR`, `COD_TIPO_ALICUOTA`). El 10258
  tiene el tipo 1 con `LIQUIDA` 1 y el tipo 55 con `LIQUIDA` 0. Solo 2 proveedores tienen el 55.
- **Renglones con IVA 0% cargados bien** (CAFE-0899 del 10258): fila 102 con `COD_TIPO_ALICUOTA` 55,
  `IMPORTE` 0, `ES_IVA` 1, `ES_PERCEPCION` 0 y cuentas de traslado nulas.
- **Proveedor 10258 desde el 2026-10-01** (no anulados): 182 renglones con `EXENTO` > 0 (importe
  37516) y 3 con `NO_GRAVADO` > 0 (CAFE-1030, importe 669), todos con `NETO` = 0, `IVA` = 0 y sin
  fila de alícuota (185 en total, importe 38185), en 10 artículos 'Exento' y 1 'No gravado'. No hay renglones mixtos (neto al 16%
  con exento en el mismo renglón).
- Los artículos a convertir solo los compró otro proveedor: CAFE-0898, el 10642 (3 renglones del
  2026-09-26).
- No hay triggers de usuario de update/delete en las tablas que se tocan.

## Goals / Non-Goals

**Goals:**
- Una sola llamada por proveedor deja comprobantes, artículos y proveedor coherentes con una carga
  nueva a tasa 0%.
- Reejecutable y reversible por proveedor.

**Non-Goals:**
- Corregir comprobantes de otros proveedores que compartan artículos: se corre el SP para cada uno.
- Cambiar los SP de la DIOT o el circuito de carga de comprobantes.
- Regenerar asientos (D6 del change `ap-diot-tasa-cero-no-objeto`: no cambian).

## Decisions

**D1. SP `TMP_` en lugar de `EXECUTE BLOCK`.**
El usuario pidió poder correrlo "dado un proveedor". Un SP con parámetros se llama una vez por
proveedor sin editar el script. Un `EXECUTE BLOCK` obliga a editar constantes en cada corrida. El
prefijo `TMP_` lo marca como descartable. Se crea a mano en tepic-prod y se borra (`DROP PROCEDURE`)
al terminar con los proveedores. Nombre de 28 caracteres, dentro del límite de 31.

**D2. Orden: artículos → renglones → proveedor.**
El filtro de renglones exige que el artículo tenga alícuota de compra 102 (como el script de
octubre y noviembre). Si primero se convierten los artículos 'Exento' y 'No gravado' del proveedor, el
mismo filtro abarca a los recién convertidos y a los que ya eran 0%, como CAFE-0899. Los artículos
'Gravado' con otra alícuota (16%) quedan afuera y se cuentan en `RENGLONES_EXCLUIDOS` para revisarlos a
mano.
- Alternativa descartada: corregir todo renglón con `EXENTO`/`NO_GRAVADO` > 0 sin mirar el artículo.
  Dejaría un renglón al 0% con un artículo configurado al 16%, y la carga siguiente no coincidiría.

**D3. Configuración copiada de los modelos, no hardcodeada.**
La fila de `ARTICULOS_TIPOS_ALICUOTAS` se copia de la de CAFE-0909 con `COD_ALICUOTA_COMPRA` = 102.
El `LIQUIDA` del proveedor se copia de la fila del 10258 para el mismo `COD_TIPO_ALICUOTA`. Si falta un
modelo, el SP devuelve error sin tocar nada. "Solo esa asociación": antes del `INSERT` se borran las
demás filas del artículo en `ARTICULOS_TIPOS_ALICUOTAS`. Los artículos exentos no tienen filas hoy,
así que en la práctica no se borra nada, pero la regla queda garantizada.
- `LIQUIDA` = 0 en el 10258 es un supuesto heredado: se replica tal cual porque así lo pidió el
  usuario ("como lo tiene el proveedor 10258"). Con esa configuración, la carga del 10258 ya genera la
  fila 102.

**D4. `NO_GRAVADO` también pasa a `NETO`.**
Lo pide el usuario. `NETO` = `EXENTO + NO_GRAVADO`, y los dos quedan en 0, en el renglón y en la
cabecera. Esto difiere de la regla de la contadora para los proveedores no objeto (`COD_CAT_IVA` = 2):
la corrección es para proveedores que liquidan IVA. El SP no lo valida. Quien lo corre elige el
proveedor (el 10258 tiene `COD_CAT_IVA` 1).

**D5. Marca propia en `DETALLE` y respaldo previo para revertir.**
`DETALLE` = 'IVA 0% AJUSTE T6818 PROV' distingue estas filas de las de la corrección de octubre y
noviembre ('IVA 0% AJUSTE T6818'). Como un renglón puede venir de `EXENTO` o de `NO_GRAVADO`, y el
artículo y el proveedor también cambian, la reversión no puede deducirse de la marca. Antes de cada
proveedor se genera un respaldo con `SELECT`s que arman los `UPDATE`/`INSERT`/`DELETE` inversos sobre
el estado actual. Queda en `db-scripts/exportar_diot/rollback/tepic-prod-tmp-tasa0-prov-<cod>-rollback.sql`.

**D6. Contrato y atomicidad.**
Se corre a mano, pero devuelve `RESULTADO`/`MENSAJE_ERROR` por convención y para ver el resultado en
la misma consulta. Todo el trabajo va en un bloque con `WHEN ANY DO`: ante un error, Firebird deshace
los cambios del bloque y el SP devuelve `RESULTADO` = 0 con `SQLCODE`/`GDSCODE`. El `COMMIT` lo hace
el desarrollador después de verificar.

**D7. Fuera de `pendientes/`.**
Es un objeto temporal y DML sobre datos de un cliente. Va en `db-scripts/exportar_diot/otras-bases/`,
como el script de octubre y noviembre, y nunca se aplica en DESARROLLO por el flujo de `jkmate-apply`.

**D8. `TIPO_IVA` de control en el borrador, según cómo se cargó el renglón.**
En los renglones sin IVA, `PROC_EXPORTAR_DIOT_BORRADOR` devuelve `TIPO_IVA` = 'IVA TASA 0%' si el
renglón tiene la alícuota 102 (`ES_IVA` = 1), o 'EXENTO' si tiene `EXENTO` > 0. El resto queda como
estaba: la cuenta de traslado de IVA, o NULL (por ejemplo, un renglón solo `NO_GRAVADO`). Así el usuario
puede agrupar el Excel por `TIPO_IVA` y distinguir el 0% del exento.
- Se toma del comprobante y no de la configuración actual del artículo, porque el artículo cambia con
  el tiempo. Por ejemplo, CAFE-0898 se compró exento al 10642 en septiembre y hoy es tasa 0%; clasificar
  por artículo informaría mal ese comprobante y dejaría el reporte distinto del dato cargado.
- `PROC_EXPORTAR_DIOT` no cambia. Ya separa la tasa 0% con `IMPORTE_TASA_0`, que sale del mismo
  criterio (la alícuota 102 del renglón), y en los renglones sin IVA no lee `TIPO_IVA`.

**D9. La fecha desde es la del comprobante; la DIOT toma la fecha de pago.**
El SP filtra por `COMPROBANTES_PROVEEDORES.FECHA`, pero la DIOT agrupa por fecha de pago. Las facturas
del 10258 del 2026-09-30 (11 comprobantes, 17 renglones, 3838.50) se pagaron el 2026-10-05: quedaron
fuera de la corrida desde el 2026-10-01 y siguieron en la columna 50 de octubre. Para cubrirlas se hace
una corrida complementaria desde el 2026-09-30, sin tocar el resto de septiembre: las facturas
anteriores a esa fecha se pagaron en septiembre. Para los próximos proveedores, la fecha desde se elige
mirando la fecha de pago de los comprobantes.

**D10. Variante por lote de artículos: `TMP_CORREGIR_IVA_LOTE_ART(P_COD_FILTRO, P_FECHA_DESDE, P_TIPO)`.**
La contadora identifica artículos, no proveedores. El lote se carga en `TABLA_TEMPORAL_FILTRO_ART`
(`CLAVE_ARTICULO` = `COD_ARTICULO`, `FILTRO` = lote), la tabla genérica de filtros de artículos.
- `P_TIPO` = 'TASA 0%': igual que el SP por proveedor, pero sobre los artículos del lote (cualquiera sea
  su condición actual) y los comprobantes de cualquier proveedor. Cada proveedor con un renglón corregido
  recibe el tipo de alícuota 55, con el `LIQUIDA` del 10258. La marca es 'IVA 0% AJUSTE T6818 LOTE'.
- `P_TIPO` = 'EXENTO': es el inverso. El artículo pasa a 'Exento', sin filas en `ARTICULOS_TIPOS_ALICUOTAS`.
  Los renglones sin IVA con `NETO` > 0 y sin otra alícuota de IVA que la 102 pasan el `NETO` a `EXENTO` y
  pierden la fila 102. A los proveedores no se los toca.
- Un renglón con IVA no se modifica en ningún modo: solo se informa en `RENGLONES_CON_IVA`.
- Por D9, entra el comprobante cuya fecha, o la de alguno de sus pagos (contado o cuota), sea >=
  `P_FECHA_DESDE`.
- Convive con `TMP_CORREGIR_TASA0_PROVEEDOR` y al terminar se borran los dos. El respaldo genera el
  `DELETE`/`INSERT` de alícuotas por renglón, así que revierte solo ese lote y no las otras corridas.

**D11. Los SP temporales quedan en tepic-prod después de archivar.**
El desarrollador va a seguir corrigiendo, proveedor por proveedor o por lote, los datos que se vayan
encontrando, posiblemente hasta fin de 2026. Por eso `TMP_CORREGIR_TASA0_PROVEEDOR` y
`TMP_CORREGIR_IVA_LOTE_ART` no se borran al cerrar el change. Siguen siendo objetos descartables
(prefijo `TMP_`): no están en DESARROLLO ni en el repositorio de migraciones. Cuando ya no hagan falta,
se borran a mano con el paso 6 de cada script de `db-scripts/exportar_diot/otras-bases/`. Cada corrida
nueva sigue el mismo procedimiento de los scripts: conteo, respaldo, ejecución, verificación y `COMMIT`.

## Risks / Trade-offs

- [El cambio de artículo afecta a todos los proveedores que lo venden] → Es lo buscado (tasa 0% es
  del producto). Los comprobantes viejos de otros proveedores quedan exentos hasta correr el SP para
  ellos. Se lista el uso del artículo por otros proveedores en el conteo previo.
- [Un artículo 'Exento' que en realidad es exento (no tasa 0%)] → Antes de correr, el conteo previo
  muestra los artículos que se van a convertir, y el desarrollador los valida con la contadora.
- [Crear un SP en producción] → Es `CREATE` puro de un objeto nuevo, sin dependencias. Se borra al
  terminar.
- [Respaldo desactualizado si se carga algo entre el respaldo y la ejecución] → Generarlo
  inmediatamente antes, en la misma sesión.

## Migration Plan

1. tepic-prod, por el desarrollador: conteo previo (paso 1 del script) para el proveedor.
2. Respaldo del proveedor (paso 2 del script) → guardar la salida como rollback.
3. `CREATE` del SP (una sola vez), ejecución para el proveedor y verificación (pasos 4 y 5).
   `COMMIT` si cierra, `ROLLBACK` si no.
4. Repetir 1, 2, 4 y 5 por cada proveedor adicional.
5. `DROP PROCEDURE TMP_CORREGIR_TASA0_PROVEEDOR` al terminar.
6. Revertir un proveedor: correr su `rollback/tepic-prod-tmp-tasa0-prov-<cod>-rollback.sql`.
