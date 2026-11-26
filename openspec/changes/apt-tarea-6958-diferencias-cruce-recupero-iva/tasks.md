# Tasks

Base: tepic-prod (`firebird-clientes`, `base: "tepic-prod"`), por la excepción vigente hasta ~2026-12-01.
`jkmate-apply` pide la confirmación del desarrollador sobre los scripts antes de aplicarlos.

## 1. Prorrateo del traslado en PROC_LIST_RECUPERO_IVA

- [ ] 1.1 Respaldar la versión vigente: verificar que `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` de `PROC_LIST_RECUPERO_IVA` en tepic-prod sea 24.559 y dejar en `db-scripts/PROC_LIST_RECUPERO_IVA/rollback/05-proc-list-recupero-iva-prorrateo-traslado-rollback.sql` el `CREATE OR ALTER` completo de esa versión (cuerpo de `aplicados/20261123-03-proc-list-recupero-iva-plazo-meses-credito.sql`). Verificación: el archivo existe y su cuerpo coincide con `RDB$PROCEDURE_SOURCE`.
- [ ] 1.2 Antes de aplicar, guardar los totales de referencia de septiembre: `SELECT TIPO, COUNT(*), SUM(TOTAL), SUM(IVA) FROM PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30') GROUP BY TIPO`. Aplicar `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/05-proc-list-recupero-iva-prorrateo-traslado.sql`. Verificación: `RDB$VALID_BLR = 1`.
- [ ] 1.3 Verificar el caso y el alcance en septiembre: las filas de T-AC00-00016853 suman `TOTAL` 636 (48,50 en H-0009-00074299 y 587,50 en H-0009-00077054). Contra 1.2: cantidad de filas y totales iguales por `TIPO`, salvo CREDITOS, que baja 636 en `TOTAL` y 87,72 en `IVA`. Anotar el tiempo de ejecución contra los 3 min 35 s de referencia.

## 2. Clasificación NC_COMPENSADA en PROC_LIST_CRUCE_RECUPERO_IVA

- [ ] 2.1 Respaldar la versión vigente: verificar que `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` de `PROC_LIST_CRUCE_RECUPERO_IVA` sea 9.348 y dejar en `db-scripts/exportador_excel/rollback/05-proc-list-cruce-recupero-iva-nc-compensada-rollback.sql` el `CREATE OR ALTER` de esa versión (cuerpo de `aplicados/20261125-02-proc-list-cruce-recupero-iva.sql`). Verificación: el archivo existe y coincide con `RDB$PROCEDURE_SOURCE`.
- [ ] 2.2 Aplicar `db-scripts/exportador_excel/pendientes/05-proc-list-cruce-recupero-iva-nc-compensada.sql`. Verificación: `RDB$VALID_BLR = 1`; con rango invertido sigue devolviendo `RESULTADO = 0`.
- [ ] 2.3 Verificar septiembre con `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')`: CLIENTES CONTADO ya no lista el movimiento 677711 y su diferencia total baja a 0,12. En IVA TRASLADADO, H-0009-00074299 y 77054 ya no aparecen; las tres NC N-0001 y sus facturas S salen como `NC_COMPENSADA` con sus diferencias; las G-0001 siguen como `SOLO_MAYOR`. `SUM(DIFERENCIA)` por cuenta sigue igual a la diferencia entre el reporte y el mayor (IVA: 1.934,57 - 87,72 = 1.846,85). Registrar en esta task el resumen por cuenta y clasificación para la contadora.
- [ ] 2.4 Actualizar `docs/explorations/tarea-6958-diferencias-cruce-recupero-iva.md` marcando A y B como resueltas, con los totales nuevos de 2.3. Verificación: la tabla de causas refleja los importes vigentes.

## 3. Testing

- [ ] 3.1 Testing automatizado (Playwright): `abm/exportador_excel` no tiene entorno configurado para tepic-prod en `playwright/local/` (solo `DESARROLLO.json`) y los paneles 914 y 929 existen solo ahí. Dejar constancia en esta task; lo cubre la 3.2. Si se configura el entorno: `npm test -- -g "exportador_excel"`.
- [ ] 3.2 Testing con Claude in Chrome (tepic-prod, `abm/exportador_excel?MODULO=MOD_ESTADI`): elegir el panel 929 en `cbPaneles`, `btnConstruir`, cargar 01/09/2026 a 30/09/2026 y `btnExportar`. Verificar que la descarga trae la columna `CLASIFICACION` con `NC_COMPENSADA` y sin errores en la consola. La descarga la acepta el desarrollador.
- [ ] 3.3 Verificación manual: la contadora confirma con el Excel de septiembre que las diferencias restantes coinciden con las causas C a G de la exploración. Requiere confirmación explícita del desarrollador.

## Workflow follow-up

- Archivar con `jkmate-archive` y subir ambos SPs al repositorio de migraciones al cerrar la excepción tepic-prod.
