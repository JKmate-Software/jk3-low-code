# Tasks

Todos los scripts están en `db-scripts/imputyfacturacion/pendientes/` y se aplican en DESARROLLO en el orden de
su prefijo (01 -> 18), con confirmación del programador (`jkmate-apply`). Los respaldos están en
`db-scripts/imputyfacturacion/rollback/`.

## 1. Sincronizar DESARROLLO con tepic-prod (dependencias de facturación)

- [ ] 1.1 Aplicar `01-SEMI_FILTRO_ART_DET_COMP-TABLA.sql`, que agrega la columna `TABLA VARCHAR(32)`. Inverso en `rollback/01-SEMI_FILTRO_ART_DET_COMP-TABLA-rollback.sql`. Verificar con `RDB$RELATION_FIELDS` que la columna existe.
- [ ] 1.2 Aplicar `02-PROC_INSERT_DETCOMP.sql`: versión tepic con `TEXTO_DETALLE = NULL` (respaldo `rollback/02-PROC_INSERT_DETCOMP-rollback.sql`). Verificar que `PROC_GEN_FACTURA_CONVENIO_CTACT` sigue válido: `RDB$PROCEDURES.RDB$VALID_BLR = 1`, o recompila sin error.
- [ ] 1.3 Aplicar los SPs nuevos `03-PROC_INSERT_DETCOMP_GASTO.sql`, `04-PROC_INSERT_DETCOMP_RECA_PLAN.sql`, `05-PROC_INSERT_DETCOMP_DESC_PLAN.sql`, `06-PROC_INSERT_DETCOMP_DESCU_ORDEN.sql` y `07-PROC_INSERT_DETCOMP_DESC_XDETFI.sql`. Inverso: `DROP` en el encabezado de cada uno. Verificar que existen en `RDB$PROCEDURES`.
- [ ] 1.4 Aplicar `08-PROC_INSERT_DETALLE_COMPROBANTE.sql` y `09-PROC_ACT_TOTAL_COMPRO_DE_DET.sql` (respaldos `rollback/08-...` y `rollback/09-...`). Verificar con una factura emitida fuera de Imputación y Facturación (por ejemplo, desde un formulario que use `PROC_CREAR_FACT_*`) que el total y el IVA salen iguales a antes, salvo el redondeo a 2 decimales.

## 2. Sincronizar DESARROLLO con tepic-prod (circuito Imputación y Facturación)

- [ ] 2.1 Aplicar `10-PROC_PROCESAR_PAGOS_YF_DET_COMP.sql`, `11-PROC_PROCESAR_PAGOS_YF_NCCUOTA.sql` y `12-PROC_PROCESAR_PAGOS_YF_GENNC.sql` (respaldos `rollback/10-...`, `11-...`, `12-...`).
- [ ] 2.2 Aplicar `13-PROC_PROCESAR_PAGOS_YF.sql`: versión vigente (ya trae el encabezado de `encabezado-procesar-pagos-yf.sql`) con el bloque de `COD_PROPUESTA_CUOTAS` restaurado (respaldo `rollback/13-PROC_PROCESAR_PAGOS_YF-rollback.sql`). Verificar con una imputación de cuotas de una sola propuesta que `COMPROBANTES.COD_PROPUESTA` de la factura y `MOVIMIENTOS_FONDOS.COD_PROPUESTA` quedan con esa propuesta.
- [ ] 2.3 Descartar `pendientes/encabezado-procesar-pagos-yf.sql`, que quedó reemplazado por el 13. Marcar su task 5.5 en `openspec/changes/ap-imputyfacturacion-propuesta-y-observacion-comprobante/tasks.md` como resuelta por este change. Verificar que el archivo ya no está en `pendientes/`.
- [ ] 2.4 Verificar la sincronización: `HASH(REPLACE(RDB$PROCEDURE_SOURCE, ASCII_CHAR(13), ''))` de cada SP de los scripts 02-12 tiene que dar igual en DESARROLLO (`firebird-desarrollo`) y en tepic-prod (`firebird-clientes`, base `tepic-prod`). Registrar el resultado en este archivo.

## 3. NC por descuento prorrateada

- [ ] 3.1 Aplicar `14-PRV_INS_DET_NC_DESC_PRORR.sql`, que crea la excepción `EX_NC_DESC_SIN_CONCEPTOS` y el privado. Inverso en el encabezado. Verificar que existe en `RDB$PROCEDURES` y `RDB$EXCEPTIONS`; el reparto se prueba en 4.1.
- [ ] 3.2 Aplicar `15-PROC_PROCESAR_PAGOS_YF_DET_COMP-descuento-en-nc.sql`, con el parámetro `P_DESCUENTO_EN_NC SMALLINT = 0`. Verificar que `PROC_PROCESAR_PAGOS_YF` (versión 13) sigue compilando.
- [ ] 3.3 Aplicar `16-PROC_PROCESAR_PAGOS_YF_NCCUOTA-factura-corrida.sql`, con los parámetros `P_COD_TALONARIO_FAC` y `P_NRO_COMPROBANTE_FAC` con `DEFAULT NULL`.
- [ ] 3.4 Aplicar `17-PROC_PROCESAR_PAGOS_YF_GENNC-prorrateo.sql`. Cambia la rama general: reparto vía `PRV_INS_DET_NC_DESC_PRORR`, sucursal con `TABLA1 = 'CUOTAS'` y `NCCUOTA` con `SEPARAR_IVA = 2`. La rama `PRJ_PARQUES_DE_CHILE` no cambia. Verificar con diff contra el 12 que solo cambió la rama general y la firma.
- [ ] 3.5 Aplicar `18-PROC_PROCESAR_PAGOS_YF-factura-antes-nc.sql`. Agrega el flag `DESCUENTO_EN_NC`, mueve el bloque NC después de la factura, pasa la factura de la corrida a `GENNC` y extiende el `DESCUENTO = 0`. Verificar con diff contra el 13 que la firma no cambió.

## 4. Pruebas funcionales en DESARROLLO (formulario `abm/imputyfacturacion`)

- [ ] 4.1 Cuota **ya facturada** con dos conceptos y descuento: la NC tiene una línea por concepto, proporcional, y su total es igual al descuento. Verificar `DET_COMPROBANTES`, `DET_COMPROBANTES_ALICUOTAS` y `COMPROBANTES.COD_SUCURSAL` de la NC.
- [ ] 4.2 Cuota **sin factura**, `chkGeneraNotaCredito` desmarcado: la factura nueva lleva el descuento en `DET_COMPROBANTES_DESCUENTOS` y no se emite NC.
- [ ] 4.3 Cuota **sin factura**, `chkGeneraNotaCredito` marcado:
  - La factura sale sin `DET_COMPROBANTES_DESCUENTOS`.
  - La NC reparte el descuento entre los conceptos de esa factura.
  - El pago imputado queda con `DESCUENTO = 0` y existe el pago de la NC con el descuento.
- [ ] 4.4 Dos cuotas de **facturas distintas** con descuento en la misma corrida: una sola NC con el reparto de cada factura.
- [ ] 4.5 Factura de origen con concepto **gravado y exento** (copiar el caso de una de las 4 facturas de tepic-prod a DESARROLLO con un script de `datos-prueba/`): la línea exenta de la NC no tiene IVA.
- [ ] 4.6 **Pago parcial con descuento**: los pagos nuevos de la cuota y la NC quedan coherentes (saldo de la cuota igual a total - cancelado - descuento).

## 5. Testing automatizado (Playwright)

- [ ] 5.1 `imputyfacturacion` ya está en `playwright/formularios.json`: correr `npm test -- -g "imputyfacturacion"` (smoke genérico; el change no toca estructura ni JS) y verificar que pasa.

## Workflow follow-up

- Comentar en la tarea #6768 el resultado (mecanismo encontrado y corrección), con confirmación.
- Archivar con `jkmate-archive`, que sube los scripts aplicados al repositorio central de migraciones para
  llevarlos a tepic-prod y Plenitud.
- Change aparte: análisis y corrección de NC ya emitidas, incluidas las 12 de tepic-prod con doble descuento.
