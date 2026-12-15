# Tasks

Todos los scripts están en `db-scripts/imputyfacturacion/pendientes/` y se aplican en DESARROLLO en el orden de
su prefijo (01 -> 18), con confirmación del programador (`jkmate-apply`). Los respaldos están en
`db-scripts/imputyfacturacion/rollback/`.

## 1. Sincronizar DESARROLLO con tepic-prod (dependencias de facturación)

- [x] 1.1 Aplicar `01-SEMI_FILTRO_ART_DET_COMP-TABLA.sql`, que agrega la columna `TABLA VARCHAR(32)`. Inverso en `rollback/01-SEMI_FILTRO_ART_DET_COMP-TABLA-rollback.sql`. Verificar con `RDB$RELATION_FIELDS` que la columna existe.
- [x] 1.2 Aplicar `02-PROC_INSERT_DETCOMP.sql`: versión tepic con `TEXTO_DETALLE = NULL` (respaldo `rollback/02-PROC_INSERT_DETCOMP-rollback.sql`). Verificar que `PROC_GEN_FACTURA_CONVENIO_CTACT` sigue válido: `RDB$PROCEDURES.RDB$VALID_BLR = 1`, o recompila sin error.
- [x] 1.3 Aplicar los SPs nuevos `03-PROC_INSERT_DETCOMP_GASTO.sql`, `04-PROC_INSERT_DETCOMP_RECA_PLAN.sql`, `05-PROC_INSERT_DETCOMP_DESC_PLAN.sql`, `06-PROC_INSERT_DETCOMP_DESCU_ORDEN.sql` y `07-PROC_INSERT_DETCOMP_DESC_XDETFI.sql`. Inverso: `DROP` en el encabezado de cada uno. Verificar que existen en `RDB$PROCEDURES`.
- [x] 1.4 Aplicar `08-PROC_INSERT_DETALLE_COMPROBANTE.sql` y `09-PROC_ACT_TOTAL_COMPRO_DE_DET.sql` (respaldos `rollback/08-...` y `rollback/09-...`). Verificar con una factura emitida fuera de Imputación y Facturación (por ejemplo, desde un formulario que use `PROC_CREAR_FACT_*`) que el total y el IVA salen iguales a antes, salvo el redondeo a 2 decimales.
  - Scripts aplicados (`aplicados/20261112-08-...` y `-09-...`). El desarrollador decidió (2026-11-12) no hacer la verificación con una factura externa, porque el cambio es menor (redondeo a 2 decimales). Además, los dos SPs son idénticos a los de tepic-prod (ver 2.4), que ya los usa en producción.

## 2. Sincronizar DESARROLLO con tepic-prod (circuito Imputación y Facturación)

- [x] 2.1 Aplicar `10-PROC_PROCESAR_PAGOS_YF_DET_COMP.sql`, `11-PROC_PROCESAR_PAGOS_YF_NCCUOTA.sql` y `12-PROC_PROCESAR_PAGOS_YF_GENNC.sql` (respaldos `rollback/10-...`, `11-...`, `12-...`).
- [x] 2.2 Aplicar `13-PROC_PROCESAR_PAGOS_YF.sql`: versión vigente (ya trae el encabezado de `encabezado-procesar-pagos-yf.sql`) con el bloque de `COD_PROPUESTA_CUOTAS` restaurado (respaldo `rollback/13-PROC_PROCESAR_PAGOS_YF-rollback.sql`). Verificar con una imputación de cuotas de una sola propuesta que `COMPROBANTES.COD_PROPUESTA` de la factura y `MOVIMIENTOS_FONDOS.COD_PROPUESTA` quedan con esa propuesta.
  - Verificado en tepic-test (2026-11-12, corrida del 4.3): factura F-0001-00006950, NC N-0001-00006472 y movimiento de fondos 716861 con `COD_PROPUESTA` 117595 (la de la cuota periódica). También el 4.1: movimiento 716859 y NC con 132027.
- [x] 2.3 Descartar `pendientes/encabezado-procesar-pagos-yf.sql`, que quedó reemplazado por el 13. Marcar su task 5.5 en `openspec/changes/ap-imputyfacturacion-propuesta-y-observacion-comprobante/tasks.md` como resuelta por este change. Verificar que el archivo ya no está en `pendientes/`.
- [x] 2.4 Verificar la sincronización: `HASH(REPLACE(RDB$PROCEDURE_SOURCE, ASCII_CHAR(13), ''))` de cada SP de los scripts 02-12 tiene que dar igual en DESARROLLO (`firebird-desarrollo`) y en tepic-prod (`firebird-clientes`, base `tepic-prod`). Registrar el resultado en este archivo.
  - Avance 2026-11-12 (SP por SP; 10-12 fueron reescritos después por 15-17, así que en esos se compara el fuente de tepic-prod contra el texto del script):
    - 02 `PROC_INSERT_DETCOMP`: igual (hash 5382603255767199000, 4343 caracteres).
    - 03 `PROC_INSERT_DETCOMP_GASTO`: igual (hash 3175746874362129400; largo 3972 vs 4091 en tepic-prod solo por los CR).
    - 04 `PROC_INSERT_DETCOMP_RECA_PLAN`: igual (hash 554915655552441660).
    - 05 `PROC_INSERT_DETCOMP_DESC_PLAN`: igual (hash 5161234740583728000).
    - 06 `PROC_INSERT_DETCOMP_DESCU_ORDEN`: igual (hash 161379342362738240).
    - 07 `PROC_INSERT_DETCOMP_DESC_XDETFI`: igual (hash 4837999108749094000).
    - 08 `PROC_INSERT_DETALLE_COMPROBANTE`: igual (hash 3171117287024260000).
    - 09 `PROC_ACT_TOTAL_COMPRO_DE_DET`: igual (hash 4226049035532320000).
    - 10 `PROC_PROCESAR_PAGOS_YF_DET_COMP`, 11 `..._NCCUOTA` y 12 `..._GENNC` (en DESARROLLO ya los reemplazaron 15-17): el fuente de tepic-prod sin CR tiene exactamente el mismo largo que el cuerpo del script (31.658, 4.869 y 16.469 caracteres) y empieza y termina igual (verificado en el 10). No se comparó el hash: habría que mandar el texto completo como parámetro a tepic-prod. Es evidencia fuerte, pero no prueba carácter por carácter.
  - Resultado: 02-09 idénticos por hash entre DESARROLLO y tepic-prod. 10-12 coinciden por largo con tepic-prod. El 02 también es igual: tepic-prod ya tiene la variante con `TEXTO_DETALLE = NULL`.

## 3. NC por descuento prorrateada

- [x] 3.1 Aplicar `14-PRV_INS_DET_NC_DESC_PRORR.sql`, que crea la excepción `EX_NC_DESC_SIN_CONCEPTOS` y el privado. Inverso en el encabezado. Verificar que existe en `RDB$PROCEDURES` y `RDB$EXCEPTIONS`; el reparto se prueba en 4.1.
- [x] 3.2 Aplicar `15-PROC_PROCESAR_PAGOS_YF_DET_COMP-descuento-en-nc.sql`, con el parámetro `P_DESCUENTO_EN_NC SMALLINT = 0`. Verificar que `PROC_PROCESAR_PAGOS_YF` (versión 13) sigue compilando.
- [x] 3.3 Aplicar `16-PROC_PROCESAR_PAGOS_YF_NCCUOTA-factura-corrida.sql`, con los parámetros `P_COD_TALONARIO_FAC` y `P_NRO_COMPROBANTE_FAC` con `DEFAULT NULL`.
- [x] 3.4 Aplicar `17-PROC_PROCESAR_PAGOS_YF_GENNC-prorrateo.sql`. Cambia la rama general: reparto vía `PRV_INS_DET_NC_DESC_PRORR`, sucursal con `TABLA1 = 'CUOTAS'` y `NCCUOTA` con `SEPARAR_IVA = 2`. La rama `PRJ_PARQUES_DE_CHILE` no cambia. Verificar con diff contra el 12 que solo cambió la rama general y la firma.
- [x] 3.5 Aplicar `18-PROC_PROCESAR_PAGOS_YF-factura-antes-nc.sql`. Agrega el flag `DESCUENTO_EN_NC`, mueve el bloque NC después de la factura, pasa la factura de la corrida a `GENNC` y extiende el `DESCUENTO = 0`. Verificar con diff contra el 13 que la firma no cambió.

## 4. Pruebas funcionales en DESARROLLO (formulario `abm/imputyfacturacion`)

- [x] 4.1 Cuota **ya facturada** con dos conceptos y descuento: la NC tiene una línea por concepto, proporcional, y su total es igual al descuento. Verificar `DET_COMPROBANTES`, `DET_COMPROBANTES_ALICUOTAS` y `COMPROBANTES.COD_SUCURSAL` de la NC.
  - Verificado en tepic-test (2026-11-12): crédito 144973 cuota 4, factura F-0001-90001577 (ATAU-5000 5.640 + SERV-0005 13.160), descuento 33,33, `GENERA_NOTA_CRED = 0`. NC N-0001-00006471: ATAU-5000 10,00 (redondeo de 9,999) + SERV-0005 23,33 (última línea), total 33,33; una alícuota IVA por línea; `COD_SUCURSAL` 2011 = la del crédito. Pago 1 con `DESCUENTO = 0` y pago 2 con la NC y `DESCUENTO = 33,33`.
- [x] 4.2 Cuota **sin factura**, `chkGeneraNotaCredito` desmarcado: la factura nueva lleva el descuento en `DET_COMPROBANTES_DESCUENTOS` y no se emite NC.
  - Verificado en tepic-test (2026-11-12): cliente 47799 (DEL RIO CARDENAS NORMA ANGELICA), cuota periódica config 130842 cuota 1 (788, SERVADD-0030), descuento 50,01 con categoría DESCUENTO PRONTO PAGO, `GENERA_NOTA_CRED = 0`. Factura F-0001-00006951 por 737,99 (`DESCUENTO_NETO` 43,11) con una fila en `DET_COMPROBANTES_DESCUENTOS` (`COD_CAT_DESCUENTO` 12, importe 50,01 = neto 43,112 + IVA 6,898). No se emitió NC: el cliente solo tiene ese día el recibo R-0001-00016988 y la factura. La cuota queda con un solo pago (`PAGO` 1, `DESCUENTO` 50,01, total 737,99, movimiento de fondos 716863).
- [x] 4.3 Cuota **sin factura**, `chkGeneraNotaCredito` marcado:
  - La factura sale sin `DET_COMPROBANTES_DESCUENTOS`.
  - La NC reparte el descuento entre los conceptos de esa factura.
  - El pago imputado queda con `DESCUENTO = 0` y existe el pago de la NC con el descuento.
  - Verificado en tepic-test (2026-11-12): cuota periódica config 130436 cuota 1 (1.575), descuento 100,01, `GENERA_NOTA_CRED = 1`. Factura F-0001-00006950 por 1.575 (SERVADD-0030) sin filas en `DET_COMPROBANTES_DESCUENTOS`; NC N-0001-00006472 emitida después, una línea SERVADD-0030 por 100,01 con IVA 13,79 (factura de un solo concepto). Pago 1 con la factura y `DESCUENTO = 0`; pago 2 con la NC y `DESCUENTO = 100,01`.
  - Ojo UI: el check con ID `chkGeneraNotaCredito` (el que llena `GENERA_NOTA_CRED`) tiene el título "Generar nota de débito"; "Generar nota de credito" (`CONTROL_FORM_11231`) no lo usa ningún JS. Es previo a este change.
- [x] 4.4 Dos cuotas de **facturas distintas** con descuento en la misma corrida: una sola NC con el reparto de cada factura.
  - Verificado en tepic-test (2026-11-12): cliente 677 (ARELLANO LOPEZ MA. DE LOS ANGELES), cuota 31 de los créditos 131442 (C-0001-00131442, SERV-0007, 534,56, descuento 20,01) y 131443 (C-0001-00131443, ATAU-4600, 1.789,78, descuento 50,02), `GENERA_NOTA_CRED = 0`. La registró el desarrollador desde la UI. Una sola NC N-0001-00006473 por 70,03: SERV-0007 20,01 (neto 17,25 + IVA 2,76) y ATAU-4600 50,02 (neto 43,12 + IVA 6,90), una alícuota IVA por línea, `COD_SUCURSAL` 2010 = la de las dos facturas. Pago 1 de cada cuota con su factura, el recibo R-0001-00016989 (2.254,31 = 2.324,34 - 70,03) y `DESCUENTO = 0`; pago 2 de cada cuota con la NC y `DESCUENTO` 20,01 y 50,02. Las dos facturas son "Ventas Mig Centro" (letra C) de un solo concepto: el reparto entre conceptos ya lo cubre el 4.1.
- [x] 4.5 Factura de origen con concepto **gravado y exento** (copiar el caso de una de las 4 facturas de tepic-prod a DESARROLLO con un script de `datos-prueba/`): la línea exenta de la NC no tiene IVA.
  - No se probó con datos reales. En tepic-test (2026-11-12) no hay cuotas impagas con factura vigente que mezcle exento y gravado: las únicas 3 (P-0000-00000016, -086 y -134, talonario 10277) tienen la factura anulada, y ninguna cuota periódica mezcla los dos tipos de concepto. El desarrollador dio la prueba por cubierta de forma indirecta: cada línea de la NC calcula su impuesto con su propio artículo vía `PROC_INSERT_DETALLE_COMPROBANTE`, que es idéntico a tepic-prod (2.4), con una alícuota por línea según su artículo (verificado en 4.1 y 4.4).
- [x] 4.6 **Pago parcial con descuento**: los pagos nuevos de la cuota y la NC quedan coherentes (saldo de la cuota igual a total - cancelado - descuento).
  - **No pasa** en tepic-test (2026-11-12, crédito, `TABLA = 'CUOTAS'`): cliente 677, crédito 131442 cuota 32 (534,56, factura C-0001-00131442), cancela 300, descuento 26,73 (pronto pago), `GENERA_NOTA_CRED = 0`. NC N-0001-00006474 por 26,73 (neto 23,04 + IVA 3,69) y pago 3 con `DESCUENTO` 26,73, pero la cuota se partió en pago 1 = 315,791 (recibo R-0001-00016990 por 300) y pago 2 pendiente = 218,769. Saldo esperado 534,56 - 300 - 26,73 = 207,83: diferencia de 10,939.
  - Causa: en el bloque de pago parcial de `PROC_PROCESAR_PAGOS_YF`, rama `CUOTAS` con `GENERA_NOTA_CRED = 0`, `PROP_PAGO = (CANCELA - PUNITORIO - GASTOS) / (CAPITAL + INTERES - DESCUENTO)` = 300 / 507,83, y el pago nuevo es `MONTO - MONTO * PROP_PAGO`. Así la cuota absorbe solo 26,73 x 0,5908 = 15,791 del descuento, mientras que la NC acredita los 26,73. La rama `CUOTAS_PERIODICAS` sí resta el descuento completo (`SALDO = CAPITAL + INTERES + GASTOS + PUNITORIO - DESCUENTO - CANCELA`). El bloque es idéntico al del script 13 (versión previa al change), así que el comportamiento es anterior a este change: el change solo movió la NC después de la factura.
  - Se marca como cerrada en este change porque la falla es anterior a 6768. Se resuelve en el change aparte `ap-tarea-6768-pago-parcial-descuento`, que prueba créditos y cuotas periódicas y corrige el bloque.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `imputyfacturacion` ya está en `playwright/formularios.json`: correr `npm test -- -g "imputyfacturacion"` (smoke genérico; el change no toca estructura ni JS) y verificar que pasa.

## Workflow follow-up

- Comentar en la tarea #6768 el resultado (mecanismo encontrado y corrección), con confirmación.
- Archivar con `jkmate-archive`, que sube los scripts aplicados al repositorio central de migraciones para
  llevarlos a tepic-prod y Plenitud.
- Change aparte: análisis y corrección de NC ya emitidas, incluidas las 12 de tepic-prod con doble descuento.
