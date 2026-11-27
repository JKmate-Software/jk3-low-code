# Tasks

Base: tepic-prod (`firebird-clientes`, `base: "tepic-prod"`), por la excepción vigente hasta ~2026-12-01.
`jkmate-apply` pide la confirmación del desarrollador sobre los scripts antes de aplicarlos.

## 1. Prorrateo del traslado en PROC_LIST_RECUPERO_IVA

- [x] 1.1 Respaldar la versión vigente: verificar que `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` de `PROC_LIST_RECUPERO_IVA` en tepic-prod sea 24.559 y dejar en `db-scripts/PROC_LIST_RECUPERO_IVA/rollback/05-proc-list-recupero-iva-prorrateo-traslado-rollback.sql` el `CREATE OR ALTER` completo de esa versión (cuerpo de `aplicados/20261123-03-proc-list-recupero-iva-plazo-meses-credito.sql`). Verificación: el archivo existe y su cuerpo coincide con `RDB$PROCEDURE_SOURCE`.
- [x] 1.2 Antes de aplicar, guardar los totales de referencia de septiembre: `SELECT TIPO, COUNT(*), SUM(TOTAL), SUM(IVA) FROM PROC_LIST_RECUPERO_IVA('2026-09-01', '2026-09-30') GROUP BY TIPO`. Aplicar `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/05-proc-list-recupero-iva-prorrateo-traslado.sql`. Verificación: `RDB$VALID_BLR = 1`.
- [x] 1.3 Verificar el caso y el alcance en septiembre: las filas de T-AC00-00016853 suman `TOTAL` 636 (48,50 en H-0009-00074299 y 587,50 en H-0009-00077054). Contra 1.2: cantidad de filas y totales iguales por `TIPO`, salvo CREDITOS, que baja 636 en `TOTAL` y 87,72 en `IVA`. Anotar el tiempo de ejecución contra los 3 min 35 s de referencia.
  - Resultado (2026-11-26): T-AC00-00016853 suma 636 (H-0009-00074299 48,50 / IVA 6,69; H-0009-00077054 587,50 / IVA 81,03). CREDITOS 9.036 filas, `TOTAL` 6.597.578,09 -> 6.596.942,09 (-636), `IVA` 439.561,16 -> 439.473,44 (-87,72). COMPROBANTES CONTADO (140 / 53.390 / 7.364,36), CTA CTE CONTADO (339 / 2.351.623 / 284.168,23), MANTENIMIENTO (775 / 2.643.061,75 / 364.558,30) y PUNITORIOS (289 / 49.250,12 / 0) sin cambios. Tiempo: unos 4 min 8 s medidos desde el agente (incluye la ida y vuelta del MCP), contra 3 min 35 s de referencia.

## 2. Clasificación NC_COMPENSADA en PROC_LIST_CRUCE_RECUPERO_IVA

- [x] 2.1 Respaldar la versión vigente: verificar que `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` de `PROC_LIST_CRUCE_RECUPERO_IVA` sea 9.348 y dejar en `db-scripts/exportador_excel/rollback/05-proc-list-cruce-recupero-iva-nc-compensada-rollback.sql` el `CREATE OR ALTER` de esa versión (cuerpo de `aplicados/20261125-02-proc-list-cruce-recupero-iva.sql`). Verificación: el archivo existe y coincide con `RDB$PROCEDURE_SOURCE`.
- [x] 2.2 Aplicar `db-scripts/exportador_excel/pendientes/05-proc-list-cruce-recupero-iva-nc-compensada.sql`. Verificación: `RDB$VALID_BLR = 1`; con rango invertido sigue devolviendo `RESULTADO = 0`.
- [x] 2.3 Verificar septiembre con `PROC_LIST_CRUCE_RECUPERO_IVA('2026-09-01', '2026-09-30')`: CLIENTES CONTADO ya no lista el movimiento 677711 y su diferencia total baja a 0,12. En IVA TRASLADADO, H-0009-00074299 y 77054 ya no aparecen; las tres NC N-0001 y sus facturas S salen como `NC_COMPENSADA` con sus diferencias; las G-0001 siguen como `SOLO_MAYOR`. `SUM(DIFERENCIA)` por cuenta sigue igual a la diferencia entre el reporte y el mayor (IVA: 1.934,57 - 87,72 = 1.846,85). Registrar en esta task el resumen por cuenta y clasificación para la contadora.
  - Resultado (2026-11-26), `SUM(DIFERENCIA)` por cuenta y clasificación:

    | Cuenta | Clasificación | Filas | Diferencia | Causa |
    |---|---|---|---|---|
    | CLIENTES CONTADO | REDONDEO | 19 | 0,13 | G |
    | CLIENTES CONTADO | SOLO_MAYOR | 1 | -0,01 | G (T-AC00-00017183) |
    | **CLIENTES CONTADO** | | **20** | **0,12** | ya no aparece el mov. 677711 |
    | IVA TRASLADADO | SOLO_MAYOR | 5 | 1.157,39 | C1 (NC G-0001) |
    | IVA TRASLADADO | SOLO_REPORTE | 4 | 948,98 | D 824,83 + E 124,15 |
    | IVA TRASLADADO | IMPORTE_DISTINTO | 5 | -257,59 | C2 -257,20 + F -0,39 |
    | IVA TRASLADADO | NC_COMPENSADA | 6 | -0,01 | B (3 NC N-0001 + 3 facturas S) |
    | IVA TRASLADADO | REDONDEO | 205 | -1,92 | G |
    | **IVA TRASLADADO** | | **225** | **1.846,85** | = 1.934,57 - 87,72 |

    H-0009-00074299 y 77054 ya no figuran (IMPORTE_DISTINTO quedó con las 2 hijas de C2 y las 3 de F). El MCP no
    devolvió la columna `LIST` con los comprobantes por fila; el detalle se confirma con el Excel en la 3.2.
- [x] 2.4 Actualizar `docs/explorations/tarea-6958-diferencias-cruce-recupero-iva.md` marcando A y B como resueltas, con los totales nuevos de 2.3. Verificación: la tabla de causas refleja los importes vigentes.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): `abm/exportador_excel` no tiene entorno configurado para tepic-prod en `playwright/local/` (solo `DESARROLLO.json`) y los paneles 914 y 929 existen solo ahí. Dejar constancia en esta task; lo cubre la 3.2. Si se configura el entorno: `npm test -- -g "exportador_excel"`.
  - Constancia (2026-11-26): no se corrió Playwright; sin entorno tepic-prod. Lo cubre la 3.2.
- [x] 3.2 Testing con Claude in Chrome (tepic-prod, `abm/exportador_excel?MODULO=MOD_ESTADI`): elegir el panel 929 en `cbPaneles`, `btnConstruir`, cargar 01/09/2026 a 30/09/2026 y `btnExportar`. Verificar que la descarga trae la columna `CLASIFICACION` con `NC_COMPENSADA` y sin errores en la consola. La descarga la acepta el desarrollador.
  - Resultado (2026-11-26): lo exportó el desarrollador a mano (no con Claude in Chrome, sin revisión de consola):
    `workspace/ISR/Control Recupero de IVA vs Mayor_20261126_142243.xlsx`, hoja Datos con 245 filas. Coincide con
    la 2.3 por cuenta y clasificación. `NC_COMPENSADA`: N-0001-00004390 (+502,41) / S-0002-00000070 (-502,42),
    N-0001-00004407 (+107,59) / S-0003-00000039 (-107,59), N-0001-00004408 (+65,52) / S-0003-00000038 (-65,52).
    `SOLO_MAYOR` de IVA: G-0001-00000040, 41, 42, 44 y 45. No figuran el mov. 677711 ni H-0009-00074299 / 77054.
- [x] 3.3 Verificación manual: la contadora confirma con el Excel de septiembre que las diferencias restantes coinciden con las causas C a G de la exploración. Requiere confirmación explícita del desarrollador.
  - Resultado (2026-11-26): la contadora confirmó con el Excel de septiembre (confirmación del desarrollador).

## Workflow follow-up

- Archivar con `jkmate-archive` y subir ambos SPs al repositorio de migraciones al cerrar la excepción tepic-prod.
