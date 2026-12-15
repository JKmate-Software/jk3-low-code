# Tasks

`jkmate-apply` pide la confirmación del desarrollador sobre cada grupo de scripts antes de aplicarlos.
Grupo 1 en tepic-prod (excepción vigente hasta 2026-12-31); grupo 2 en DESARROLLO; grupo 3 en tepic-prod
con ok puntual (decisión del 2026-12-03). En tepic-prod, nada de `EXISTS` correlacionados en las consultas
de verificación.

## 1. Reporte: punitorios sin factura hija (tepic-prod)

- [ ] 1.1 Respaldar la versión vigente: verificar que `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` de `PROC_LIST_RECUPERO_IVA` en tepic-prod sea 25.951 y dejar en `db-scripts/PROC_LIST_RECUPERO_IVA/rollback/06-proc-list-recupero-iva-punitorios-sin-hija-rollback.sql` el `CREATE OR ALTER` de esa versión (cuerpo de `aplicados/20261126-05-proc-list-recupero-iva-prorrateo-traslado.sql`). Verificación: el archivo existe y su cuerpo mide 25.951.
- [ ] 1.2 Guardar la referencia de octubre (`SELECT TIPO, COUNT(*), SUM(TOTAL), SUM(IVA) FROM PROC_LIST_RECUPERO_IVA('2026-10-01', '2026-10-31') GROUP BY TIPO`) y aplicar `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/06-proc-list-recupero-iva-punitorios-sin-hija.sql`. Verificación: `RDB$VALID_BLR = 1` y `CHAR_LENGTH(RDB$PROCEDURE_SOURCE) = 25546`.
- [ ] 1.3 Verificar octubre contra 1.2: ninguna fila `PUNITORIOS` con `NRO_COMPROBANTE_FACTURA_HIJA` o `UUID`; el punitorio del crédito 133576 cuota 24 (227,28) sin hija; `SUM(TOTAL)` y `SUM(IVA)` iguales por `TIPO`; filas iguales salvo PUNITORIOS (igual o menor); R-0002-00007602 sigue con H-0009-00093129 en CREDITOS. Registrar resultados y tiempo en esta task.

## 2. Proceso de facturas hijas y limpieza (DESARROLLO)

- [ ] 2.1 Respaldar `PROC_GENERAR_FACTURAS_HIJAS_MOV` de DESARROLLO con `extract_ddl` en `db-scripts/generar_facturas_hijas/rollback/01-proc-generar-facturas-hijas-mov-sin-punitorio-rollback.sql` (envuelto en `SET TERM`). Verificación: `CHAR_LENGTH(RDB$PROCEDURE_SOURCE) = 4831` antes de extraer y el archivo existe.
- [ ] 2.2 Aplicar `db-scripts/generar_facturas_hijas/pendientes/01-proc-generar-facturas-hijas-mov-sin-punitorio.sql` en DESARROLLO. Verificación: `RDB$VALID_BLR = 1` y la firma sigue con 8 entradas y 7 salidas.
- [ ] 2.3 Probar el proceso en DESARROLLO con un recibo que cobre capital y punitorio del mismo crédito y otro que cobre solo punitorio (buscar casos con `FECHA_RENDICION` reciente y hija aún nula, o armar el dato en `db-scripts/generar_facturas_hijas/datos-prueba/` si no hay): ejecutar `PROC_GENERAR_FACTURAS_HIJASXFIL` para ese movimiento y verificar los escenarios de `specs/generar_facturas_hijas/hija-sin-cuotas-punitorio/spec.md` (hija por el capital, punitorio sin hija, sin hija en 0). Registrar los casos en esta task.
- [ ] 2.4 Llevar el proceso corregido a tepic-prod por el repositorio de migraciones: el desarrollador sube el DDL de 2.2 (ClienteFlutterMigraciones, con su ok sobre la previsualización) y lo aplica en tepic-prod desde la GUI. El agente no aplica el script 01 en tepic-prod. Verificación: `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` de `PROC_GENERAR_FACTURAS_HIJAS_MOV` en tepic-prod igual al de DESARROLLO.

## 3. Limpieza de datos

- [ ] 3.1 DESARROLLO: contar las cuotas a limpiar (4.709 medidas el 2026-12-03) y generar `db-scripts/generar_facturas_hijas/rollback/02-limpiar-factura-hija-cuotas-punitorio-desarrollo-rollback.sql` con un `UPDATE CUOTAS SET COD_TALONARIO_FACTURA_HIJA = ..., NRO_COMPROBANTE_FACTURA_HIJA = ... WHERE COD_CREDITO = ... AND CUOTA = ... AND PAGO = ...` por cuota (un `SELECT` que arme las sentencias). Verificación: cantidad de sentencias = conteo.
- [ ] 3.2 DESARROLLO: aplicar `db-scripts/generar_facturas_hijas/pendientes/02-limpiar-factura-hija-cuotas-punitorio.sql`. Verificación: el conteo de control da 0 y `TMP_HIST_CUOTAS` sumó tantas filas como el conteo de 3.1.
- [ ] 3.3 tepic-prod (solo con 2.4 hecha): contar (4.899 el 2026-12-03) y generar `db-scripts/generar_facturas_hijas/rollback/02-limpiar-factura-hija-cuotas-punitorio-tepic-prod-rollback.sql` como en 3.1. Verificación: cantidad de sentencias = conteo.
- [ ] 3.4 tepic-prod: con ok puntual del desarrollador, aplicar el script 02 con `firebird-clientes` (`base: "tepic-prod"`). Verificación: conteo de control 0; H-0009-00079044 sigue con total 2.367,46 y sus cuotas de capital; la cuota 24 del crédito 133576 sin hija.

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): `abm/generar_facturas_hijas` y `abm/exportador_excel`; con `npm test -- -g "generar_facturas_hijas"` en DESARROLLO si está en `playwright/formularios.json` (smoke genérico). tepic-prod no tiene entorno Playwright: dejar constancia; el reporte lo cubren 1.3 y 4.2.
- [ ] 4.2 Verificación manual: la contadora exporta el Recupero de IVA de octubre 2026 y confirma que la hoja PUNITORIOS ya no trae factura hija ni UUID. Requiere confirmación explícita del desarrollador.

## Workflow follow-up

- Archivar con `jkmate-archive` (la migración de `PROC_GENERAR_FACTURAS_HIJAS_MOV` ya se subió en 2.4); `PROC_LIST_RECUPERO_IVA` lo sube el desarrollador al cerrar la excepción tepic-prod.
- Aplicar después el change `apt-tarea-7106-contrato-por-propuesta-recupero-iva` (su script 07 parte del 06).
