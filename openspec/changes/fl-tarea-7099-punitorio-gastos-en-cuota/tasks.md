# Tasks

## 1. Respaldo del estado actual

- [ ] 1.1 Verificar que `db-scripts/imputyfacturacion/rollback/fl-7099-proc_procesar_pagos_yf_det_comp-rollback.sql` y `db-scripts/imputyfacturacion/rollback/fl-7099-proc_procesar_pagos_yf-rollback.sql` coinciden con la versión vigente en DESARROLLO (re-extraer con `extract_ddl` de `jk3-PLENITEST` y comparar; si cambió algún SP desde la propuesta, regenerar respaldo y pendiente sobre la versión nueva antes de aplicar)

## 2. Base de datos (DESARROLLO)

- [ ] 2.1 `PROC_PROCESAR_PAGOS_YF_DET_COMP`: tope por cuota de punitorio y gastos cuando `PGASTOS_AUX`/`PPUNITORIO_AUX` llegan en NULL (recorrido sin agrupar, primer y segundo recorrido del agrupado), misma firma -> `db-scripts/imputyfacturacion/pendientes/fl-7099-proc_procesar_pagos_yf_det_comp.sql` (aplicar primero)
- [ ] 2.2 `PROC_PROCESAR_PAGOS_YF`: topes en NULL a `DET_COMP` en cobros sin nota de débito; tope por cuota en los cargos del cobrador para cuotas sin factura previa; `COALESCE(:NOTA_DEBITO, 0) <> 1` en las tres condiciones de recargos, misma firma -> `db-scripts/imputyfacturacion/pendientes/fl-7099-proc_procesar_pagos_yf.sql`

## 3. Verificación funcional (`abm/imputyfacturacion` en PLENITEST)

- [ ] 3.1 Revisar que el perfil de imputación usado en las pruebas tenga categoría de gasto de moratorio (`DET_PERFIL_CAT_GASTOS`) y artículo de gastos de cobranza (`PERFIL_IMPUT_FACT.COD_ARTICULO_GASTOS_COBRANZA`)
- [ ] 3.2 Cobro total de una cuota periódica sin factura con punitorio: la cuota queda con `PUNITORIO` y `TOTAL` = cobrado; la factura tiene la línea de `DET_COMPROBANTES_GASTOS` por el punitorio y las líneas de la cuota sin él (mismo total)
- [ ] 3.3 Cobro total con gastos de cobranza: `GASTOS` grabado en la cuota y línea con el artículo de gastos del perfil
- [ ] 3.4 Dos cuotas con punitorio distinto en la misma corrida, y lo mismo con "Agrupar cuotas" tildado: cada cuota con su punitorio
- [ ] 3.5 Pago parcial de una cuota con punitorio mayor a lo cobrado: punitorio grabado = lo cubierto por `CANCELA`; el pago pendiente sigue `imputyfacturacion/pago-parcial-con-descuento`
- [ ] 3.6 Cuota de crédito sin factura con punitorio: `PUNITORIO` grabado en `CUOTAS`
- [ ] 3.7 Cargo del cobrador: con la factura en un cargo, `DET_COMPROBANTES_CARGOS` queda con `IMPORTE_IMPUTADO` = cobrado - punitorio - gastos y `RECARGOS` = punitorio + gastos
- [ ] 3.8 Sin regresión en la rama de ND: cobro de una cuota con factura previa y punitorio, y cobro con "Generar nota de crédito" tildado, iguales que antes del cambio
- [ ] 3.9 Cobro sin punitorio ni gastos: igual que antes (mismo detalle de factura)
- [ ] 3.10 Un cobro desde `abm/movimientosfondos` (también usa `setProcesarPagosYF`) sigue funcionando

## 4. Despliegue al cliente (Organización Martínez)

- [ ] 4.1 Armar con el desarrollador el paquete para el cliente: versiones vigentes de `PROC_PROCESAR_PAGOS_YF_DET_COMP`, `PROC_PROCESAR_PAGOS_YF_GENNC` y `PROC_PROCESAR_PAGOS_YF` (incluye migraciones 7, 32 y 38), verificando antes en su base la configuración de 3.1. Lo aplica el desarrollador a mano: los scripts de `db-scripts/` no se aplican en bases de clientes

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): `abm/imputyfacturacion` ya está en `playwright/formularios.json`; el smoke genérico cubre que abra (`npm test -- -g "imputyfacturacion"`). No hay spec nuevo: el cambio es de BD y el smoke no valida el circuito de cobro
- [ ] 5.2 Verificación manual: los ítems de la sección 3 se hacen con cobros reales en PLENITEST; cada uno requiere confirmación del desarrollador (número de factura/cuota probados o captura)
