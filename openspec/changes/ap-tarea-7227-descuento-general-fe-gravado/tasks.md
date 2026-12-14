# Tasks

## 1. Preparación

- [ ] 1.1 Extraer el estado actual de `PROC_FACT_CONVENIO_CONTRATOS_SS` en DESARROLLO con `extract_ddl` de `jk3-DESARROLLO` a `db-scripts/facturacion_contratos_ss_convenios/rollback/01-proc_fact_convenio_contratos_ss-rollback.sql`, con `SET TERM`. Verificar que el archivo compila a simple vista y tiene la misma firma (9 parámetros, 4 salidas).
- [ ] 1.2 Reconciliar con plenitud-prod: comparar el SP de DESARROLLO con el de `firebird-clientes` `base: "plenitud-prod"` (producción tiene la validación `TIPOS_VENCIMIENTOS.FACTURAR_A_EMPRESA = 0` y llama a `PROC_PROGRAMAR_NOTIF_FACT_CONTR`). Mostrar las diferencias al desarrollador y, si decide alinear DESARROLLO, ajustar `pendientes/01-proc_fact_convenio_contratos_ss-descuento-por-renglon.sql` antes del ok de `jkmate-apply`. Verificación: la decisión queda anotada en design.md (Risks).

## 2. SP: descuento por renglón

- [ ] 2.1 Aplicar `db-scripts/facturacion_contratos_ss_convenios/pendientes/01-proc_fact_convenio_contratos_ss-descuento-por-renglon.sql` en DESARROLLO (con el ok de `jkmate-apply`). Verificar con `SELECT RDB$PROCEDURE_SOURCE ... CONTAINING 'ORDEN_RENGLON'` que quedó la versión nueva y que `RDB$VALID_BLR` = 1.
- [ ] 2.2 Escribir el fixture `db-scripts/facturacion_contratos_ss_convenios/datos-prueba/02-semi-descuento-por-renglon.sql`: un lote en `SEMI_FILTRO_FACT_CONVENIOS` (`SELECCION = 1`) de un contrato SS de DESARROLLO cuya configuración tenga en `CUOTAS_PERIODICAS_SERVICIOS` un servicio no gravado y PLENIPET (gravado), con `DESCUENTO_APLICADO` > 0, más una cuota con descuento y `SELECCION = 0`. Verificación: `LIST_DET_TOTAL_CONTRATOS_SS` del lote devuelve los dos servicios con su descuento.
- [ ] 2.3 Ejecutar `PROC_FACT_CONVENIO_CONTRATOS_SS` sobre el lote (o `BTN_GENERAR_FACTURA` en `abm/facturacion_contratos_ss_convenios`) y verificar en el comprobante generado: una fila de `DET_COMPROBANTES_DESCUENTOS` por renglón con `ORDEN_DETALLE` = `ORDEN` del renglón y `TABLA_DETALLE` 'DET_COMPROBANTES'; la de PLENIPET con `NETO` + `IVA_DISCRIMINADO` y su alícuota negativa en `DET_COMPROBANTES_ALICUOTAS`; la no gravada en `NO_GRAVADO`; la cuota no seleccionada no suma; `COMPROBANTES.DESCUENTO_NETO`/`DESCUENTO_NO_GRAVADO`/`IVA`/`TOTAL` cuadran con los renglones (escenarios de `specs/facturacion_contratos_ss_convenios/descuento-por-renglon/spec.md`).
- [ ] 2.4 Repetir 2.3 con PLENIPET en el medio de tres servicios (caso M-0012-00790034) y verificar que el resultado es el mismo que con PLENIPET al final.
- [ ] 2.5 Verificar con `PROC_GET_TOT_FE_COLOMBIA`, `PROC_GET_ITE_FE_COLOMBIA` y `PROC_GET_DSC_FE_COLOMBIA` sobre el comprobante de 2.3 que la base imponible es la suma de las bases de las líneas y que no queda ningún descuento general (`ORDEN_DETALLE` NULL).

## Testing automatizado (Playwright)

- `abm/facturacion_contratos_ss_convenios` ya está en `playwright/formularios.json`: lo cubre el ritual smoke genérico, `npm test -- -g "facturacion_contratos_ss_convenios"`. El cambio es solo de SP; no hay spec nuevo.

## Verificación manual

- Generar una factura real de convenio en DESARROLLO desde el formulario y confirmar con el desarrollador (captura o descripción) que el comprobante muestra un descuento por servicio.

## Workflow follow-up

- Al archivar, subir el SP al repositorio central de migraciones para llevarlo a Plenitud.
- Avisar a Plenitud de los comprobantes aprobados desde marzo con el descuento clasificado como no gravado (proposal.md, Diagnóstico) para que contabilidad decida si corresponde ajustar.
