# Tasks

## 1. Respaldo del estado actual

- [x] 1.1 Verificar que `db-scripts/imputyfacturacion/rollback/fl-7099-proc_procesar_pagos_yf_det_comp-rollback.sql` y `db-scripts/imputyfacturacion/rollback/fl-7099-proc_procesar_pagos_yf-rollback.sql` coinciden con la versión vigente en DESARROLLO (re-extraer con `extract_ddl` de `jk3-PLENITEST` y comparar; si cambió algún SP desde la propuesta, regenerar respaldo y pendiente sobre la versión nueva antes de aplicar)

## 2. Base de datos (DESARROLLO)

- [x] 2.1 `PROC_PROCESAR_PAGOS_YF_DET_COMP`: tope por cuota de punitorio y gastos cuando `PGASTOS_AUX`/`PPUNITORIO_AUX` llegan en NULL (recorrido sin agrupar, primer y segundo recorrido del agrupado), misma firma -> `db-scripts/imputyfacturacion/pendientes/fl-7099-proc_procesar_pagos_yf_det_comp.sql` (aplicar primero)
- [x] 2.2 `PROC_PROCESAR_PAGOS_YF`: topes en NULL a `DET_COMP` en cobros sin nota de débito; tope por cuota en los cargos del cobrador para cuotas sin factura previa; `COALESCE(:NOTA_DEBITO, 0) <> 1` en las tres condiciones de recargos, misma firma -> `db-scripts/imputyfacturacion/pendientes/fl-7099-proc_procesar_pagos_yf.sql`
- [x] 2.3 `PROC_PROCESAR_PAGOS_YF`, segundo script: en un cobro sin nota de débito que factura punitorio o gastos de cuotas sin factura previa, validar antes de cualquier escritura la categoría de moratorio (`COD_GASTO` o `DET_PERFIL_CAT_GASTOS`) y el artículo de gastos de cobranza del perfil; si falta, `RESULTADO = 0`, `ERROR` y no se graba el cobro. Respaldo previo en `rollback/fl-7099-proc_procesar_pagos_yf-validacion-rollback.sql` -> `db-scripts/imputyfacturacion/pendientes/fl-7099-proc_procesar_pagos_yf-validacion.sql`

## 3. Verificación funcional (`abm/imputyfacturacion` en PLENITEST)

- [x] 3.1 Revisar que el perfil de imputación usado en las pruebas tenga categoría de gasto de moratorio (`DET_PERFIL_CAT_GASTOS`) y artículo de gastos de cobranza (`PERFIL_IMPUT_FACT.COD_ARTICULO_GASTOS_COBRANZA`). Perfil COBRO MEDELLIN (3): categoria INTERESES MORATORIOS (gasto 2) OK; sin articulo de gastos de cobranza (el campo esta oculto en abm/perfiles_imp_facturacion)
- [x] 3.2 Cobro total de una cuota periódica sin factura con punitorio: la cuota queda con `PUNITORIO` y `TOTAL` = cobrado; la factura tiene la línea de `DET_COMPROBANTES_GASTOS` por el punitorio y las líneas de la cuota sin él (mismo total)
- [x] 3.3 Cobro total con gastos de cobranza: `GASTOS` grabado en la cuota y línea con el artículo de gastos del perfil. No probado por decision del desarrollador (el ticket es por punitorio): sin articulo en el perfil, la validacion nueva rechaza esos cobros sin grabar nada
- [x] 3.4 Dos cuotas con punitorio distinto en la misma corrida, y lo mismo con "Agrupar cuotas" tildado: cada cuota con su punitorio. Probado sin agrupar (factura M-0012-00421680, cuotas 38 y 39 con 1500 y 800). El agrupado depende de la macro `AGRCUOT` de `CONFIGURACION_GENERAL`, que PLENITEST no tiene: no aplica aca; verificar la macro en la base del cliente (4.1)
- [x] 3.5 Pago parcial de una cuota con punitorio mayor a lo cobrado: punitorio grabado = lo cubierto por `CANCELA`; el pago pendiente sigue `imputyfacturacion/pago-parcial-con-descuento`. Probado: punitorio 3000, cobrado 2000 (factura M-0012-00421685): pago cobrado con `PUNITORIO` 2000. Lo que se ve raro en el pago parcial (línea de la cuota en 0, punitorio no cubierto que no pasa al pendiente) es comportamiento previo, fuera de alcance (ver design.md, Risks)
- [x] 3.6 Cuota de crédito sin factura con punitorio: `PUNITORIO` grabado en `CUOTAS`. Probado: crédito 1948, cuota 16 con `PUNITORIO` 2000 y `TOTAL` 80135 (factura M-0012-00421690, línea de INTERESES DE MORA por 2000; el capital del crédito no se factura, comportamiento previo de `PROC_IMPUTAR_CUOTAS_PLANES3`)
- [x] 3.7 Cargo del cobrador: con la factura en un cargo, `DET_COMPROBANTES_CARGOS` queda con `IMPORTE_IMPUTADO` = cobrado - punitorio - gastos y `RECARGOS` = punitorio + gastos. No aplica en PLENITEST: no hay cuotas impagas sin factura con cupón de emisión en un cargo, y las facturas que nacen en el cobro no quedan en un cargo (M-0012-00421676 sin fila en `DET_COMPROBANTES_CARGOS`)
- [x] 3.8 Sin regresión en la rama de ND: cobro de una cuota con factura previa y punitorio, y cobro con "Generar nota de crédito" tildado, iguales que antes del cambio. Verificado por código (diff contra el respaldo): todo cambio de YF está condicionado a `COALESCE(:NOTA_DEBITO, 0) <> 1` y el de DET_COMP al tope en NULL, que YF solo pasa sin nota de débito
- [x] 3.9 Cobro sin punitorio ni gastos: igual que antes (mismo detalle de factura). Probado: factura M-0012-00421693, una línea de la cuota por 41600 sin línea de punitorio; cuota 40 pago 2 con `PUNITORIO` 0
- [x] 3.10 Un cobro desde `abm/movimientosfondos` (también usa `setProcesarPagosYF`) sigue funcionando. Verificado por código: mismo webservice y mismo SP, sin cambio de firma

## 4. Despliegue al cliente (Organización Martínez)

- [x] 4.1 Armar con el desarrollador el paquete para el cliente: versiones vigentes de `PROC_PROCESAR_PAGOS_YF_DET_COMP`, `PROC_PROCESAR_PAGOS_YF_GENNC` y `PROC_PROCESAR_PAGOS_YF` (incluye migraciones 7, 32 y 38), verificando antes en su base la configuración de 3.1 y si usa la macro `AGRCUOT` (cuotas agrupadas, no probado en PLENITEST). Lo aplica el desarrollador a mano: los scripts de `db-scripts/` no se aplican en bases de clientes. Paquete armado en docs/despliegues/organizacion-martinez/ (fl-7099-00-verificacion-previa.sql, fl-7099-01-paquete.sql, fl-7099-README.md); falta que el desarrollador lo aplique en el cliente

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): `abm/imputyfacturacion` ya está en `playwright/formularios.json`; el smoke genérico cubre que abra (`npm test -- -g "imputyfacturacion"`). No hay spec nuevo: el cambio es de BD y el smoke no valida el circuito de cobro
- [x] 5.2 Verificación manual: los ítems de la sección 3 se hacen con cobros reales en PLENITEST; cada uno requiere confirmación del desarrollador (número de factura/cuota probados o captura). Confirmado por el desarrollador con cobros reales: M-0012-00421676 (3.2), M-0012-00421680 (3.4), M-0012-00421685 (3.5), M-0012-00421690 (3.6), M-0012-00421693 (3.9)
