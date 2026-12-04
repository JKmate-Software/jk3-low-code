# Tasks

Base: tepic-prod (`firebird-clientes`, `base: "tepic-prod"`), por la excepción vigente hasta 2026-12-31.
`jkmate-apply` pide la confirmación del desarrollador sobre el script antes de aplicarlo.
**Requiere** el grupo 1 de `apt-tarea-7106-punitorios-sin-factura-hija` aplicado (script 06).

## 1. Contrato por propuesta en PROC_LIST_RECUPERO_IVA

- [ ] 1.1 Respaldar la versión vigente: verificar que `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` de `PROC_LIST_RECUPERO_IVA` en tepic-prod sea 25.546 (versión del script 06) y dejar en `db-scripts/PROC_LIST_RECUPERO_IVA/rollback/07-proc-list-recupero-iva-contrato-por-propuesta-rollback.sql` el `CREATE OR ALTER` de esa versión (el aplicado del script 06). Verificación: el archivo existe y su cuerpo mide 25.546.
- [ ] 1.2 Guardar la referencia de octubre (`SELECT TIPO, COUNT(*), SUM(TOTAL), SUM(IVA) FROM PROC_LIST_RECUPERO_IVA('2026-10-01', '2026-10-31') GROUP BY TIPO`) y aplicar `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/07-proc-list-recupero-iva-contrato-por-propuesta.sql`. Verificación: `RDB$VALID_BLR = 1` y `CHAR_LENGTH(RDB$PROCEDURE_SOURCE) = 26852`.
- [ ] 1.3 Verificar octubre contra 1.2: R-0001-00016208 (crédito 148531) con `NRO_CONTRATO = 43906`, `FECHA_CONTRATO = 2013-11-30`, `SUCURSAL = 'PARQUE'` y `CONDICION_VENTA` sin cambio; crédito 142303 con su contrato; filas, `SUM(TOTAL)` y `SUM(IVA)` iguales por `TIPO`. Registrar resultados y tiempo en esta task.

## 2. Testing

- [ ] 2.1 Testing automatizado (Playwright): `abm/exportador_excel` no tiene entorno tepic-prod; dejar constancia. Lo cubren 1.3 y 2.2.
- [ ] 2.2 Verificación manual: la contadora exporta el Recupero de IVA de octubre 2026 y confirma contrato, fecha y sucursal de R-0001-00016208. Requiere confirmación explícita del desarrollador.

## Workflow follow-up

- Archivar con `jkmate-archive`; `PROC_LIST_RECUPERO_IVA` lo sube el desarrollador al repositorio de migraciones al cerrar la excepción tepic-prod.
