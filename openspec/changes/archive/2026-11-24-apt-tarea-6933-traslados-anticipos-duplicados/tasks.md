# Tasks

Bases: los SP del formulario (scripts 04 y 05) siguen el flujo normal en **DESARROLLO**
(`firebird-desarrollo`) y llegan a tepic-prod por el repositorio de migraciones. La corrección de
datos (scripts 01–03) se aplica en **tepic-prod** (`firebird-clientes`, base `tepic-prod`) con ok
puntual del desarrollador para cada paso (design.md D9). Sus objetos son temporales. En tepic-prod el
registro en `aplicados/` se hace a mano con encabezado `Base: tepic-prod | Modo: firebird-clientes`.

## 1. Corrección de datos: objetos temporales (tepic-prod)

- [x] 1.1 Aplicar `db-scripts/generar_traslado_anticipo_cl/pendientes/01-tablas-fix-traslados-ant-cli.sql` en tepic-prod; verificar con `SELECT COUNT(*)` que `FIX_TRASL_ANT_CLI_CASOS` y `FIX_TRASL_ANT_CLI_RESP` existen y están vacías.
- [x] 1.2 Aplicar `db-scripts/generar_traslado_anticipo_cl/pendientes/02-proc-fix-traslados-ant-cli.sql` en tepic-prod; verificar que `PROC_FIX_TRASLADOS_ANT_CLI` compila (`RDB$PROCEDURES`, `RDB$VALID_BLR = 1`).

## 2. Corrección de datos: simulación, aplicación y listado (tepic-prod)

- [x] 2.1 Paso 1 de `pendientes/03-ejecutar-fix-traslados-ant-cli.sql` (`P_SIMULAR = 1`) con el `COD_USUARIO` que indique el desarrollador; verificar que no cambió ningún movimiento ni cuota (`FIX_TRASL_ANT_CLI_RESP` vacía) y que los casos testigo quedan así: A-H001-00032420 → T-AC00-00253061 `OK`, T-AC00-00015176 `DUPLICADO` ($85.365), T-AC00-00015531 `CERO`; A-H001-00032378 → T-AC00-00014194 `DUPLICADO`; A-P000-00004747 → T-AC00-00016295 `DUPLICADO`; A-H004-00032311 → T-AC00-00014581 `EXCESO` ($62.000); A-H001-00032465 → tres `OK` sin `MANUAL`.
- [x] 2.2 Paso 2 (revisión): mostrarle al desarrollador el detalle, el total de ajuste y los `MANUAL` con su motivo; cotejar el total de ajuste con lo relevado en la exploración ($120.230 de A + $87.475 de B). Seguir solo con su ok explícito sobre ese resultado.
- [x] 2.3 Paso 3 (`P_SIMULAR = 0`) y `COMMIT`; verificar con el paso 4 que no quedan filas `PENDIENTE`, que la segunda simulación no encuentra casos nuevos (salvo `MANUAL`) y que: las cuotas 145527/0/1 y /0/2 apuntan a 291734 (T-AC00-00253061); T-AC00-00015176 y T-AC00-00015531 tienen `COD_MOVIMIENTO_FONDO_ASOC` y `COD_MOVIMIENTO_TRAS_ANT` en `NULL`; T-AC00-00014581 quedó en $62.000 (cabecera, dos renglones y `COMPROBANTES.NETO`) y existe su movimiento de exceso por $62.000 con el mismo `COD_ASIENTO_CONTABLE`.
- [x] 2.4 Verificar que ningún cobro tiene traslados vigentes que superen sus renglones pasivos con `HABER` en más de $1 (misma condición que la validación nueva de `PROC_GEN_MOV_TRASL_ANT_CLI_JK3`), fuera de los `MANUAL`; si aparece alguno, analizarlo con el desarrollador antes de pasar a la sección 4.
  - 2026-11-24: un solo caso, A-E002-00052582 ($1.500, sin renglón pasivo: HABER directo a `151 CLIENTES CONTADO`) con T-AC00-00016446 ($1.500, sin asiento, 6 cuotas). Por decisión del desarrollador se omite por ahora; no se modificó.
- [x] 2.5 Exportar los pasos 5a, 5b y 5c a `docs/explorations/tarea-6933-traslados-anticipos-listado-contable.md` (resumen por mes y par de cuentas, detalle y casos manuales, con la regla del asiento: DEBE la cuenta del renglón haber, HABER la del renglón debe); verificar que la suma del resumen coincide con `SUM(IMPORTE_AJUSTE)` de los `APLICADO`.
- [x] 2.6 Registrar 01–03 en `db-scripts/generar_traslado_anticipo_cl/aplicados/AAAAMMDD-...sql` con encabezado `Change: apt-tarea-6933-traslados-anticipos-duplicados | Task: <n> | Base: tepic-prod | Modo: firebird-clientes | Aplicado: AAAA-MM-DD`; verificar que no quedan en `pendientes/`.

## 3. Corrección de la causa: respaldo de los SP (DESARROLLO)

- [x] 3.1 Extraer con `extract_ddl` el DDL vigente de `PROC_GET_MOV_TRASL_CLI` y `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` (envuelto en `SET TERM`) a `db-scripts/generar_traslado_anticipo_cl/rollback/proc-get-mov-trasl-cli-rollback.sql` y `rollback/proc-gen-mov-trasl-ant-cli-jk3-rollback.sql`; verificar que el largo de `RDB$PROCEDURE_SOURCE` en DESARROLLO sigue igual al de tepic-prod (4814 y 5311 al 2026-11-24) y, si difiere, avisar antes de seguir porque los scripts 04/05 parten de la versión de producción.

## 4. Corrección de la causa: SP (DESARROLLO)

- [x] 4.1 Aplicar `pendientes/04-proc-get-mov-trasl-cli.sql` en DESARROLLO; verificar con `SELECT * FROM PROC_GET_MOV_TRASL_CLI(NULL, <desde>, <hasta>)` sobre un rango con datos que no hay dos filas con el mismo `COD_CREDITO` + cobro + `FECHA_APLICACION`, que ningún `MONTO_IMPUTADO` es ≤ 0 y que, comparado con la versión anterior (rollback) en el mismo rango, los créditos con un único comprobante vigente dan el mismo importe.
- [x] 4.2 Aplicar `pendientes/05-proc-gen-mov-trasl-ant-cli-jk3.sql` en DESARROLLO; verificar con un lote de prueba: (a) un traslado normal se genera y marca sus cuotas; (b) repetir `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` con el mismo `FILTRO` devuelve `RESULTADO = 0` con el mensaje de anticipo ya trasladado; (c) un lote cuyo cobro ya tiene un traslado vigente por el total devuelve `RESULTADO = 0` con el mensaje del cobro; (d) un grupo en $0 no genera movimiento.
- [x] 4.3 Probar el circuito en el formulario `abm/generar_traslado_anticipo_cl` de DESARROLLO (`BTN_ACTUALIZAR` → seleccionar → `BTN_PROCESAR`, y un segundo `BTN_PROCESAR` sobre la misma grilla); verificar que el segundo muestra el mensaje del SP y no crea traslado.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `generar_traslado_anticipo_cl` ya está en `playwright/formularios.json`: el smoke genérico lo cubre, sin spec nuevo. Correr `npm test -- -g "generar_traslado_anticipo_cl"` contra DESARROLLO y verificar que pasa (solo confirma que el formulario abre y sus controles responden; no valida el traslado).

## 6. Pase a producción de los SP

- [ ] 6.1 Subir 04 y 05 al repositorio de migraciones (lo ofrece `jkmate-archive`) y, con el ok del desarrollador, aplicarlos en tepic-prod desde ClienteFlutterMigraciones; verificar en tepic-prod que el largo de `RDB$PROCEDURE_SOURCE` de ambos SP coincide con DESARROLLO.
- [ ] 6.2 Con los SP ya en tepic-prod, volver a simular `PROC_FIX_TRASLADOS_ANT_CLI(1, ...)` y verificar que no hay casos nuevos generados entre la corrección y el pase; si los hay, repetir 2.2–2.5 para esos casos.

## 7. Cierre de la corrección (tepic-prod)

- [ ] 7.1 Confirmar con el desarrollador que contabilidad registró los asientos de ajuste y que el listado de Recupero de IVA de los meses afectados cierra contra el mayor para los casos corregidos (al menos A-H001-00032420).
- [ ] 7.2 En tepic-prod, en este orden: `DROP PROCEDURE PROC_FIX_TRASLADOS_ANT_CLI`, `DROP TABLE FIX_TRASL_ANT_CLI_RESP`, `DROP TABLE FIX_TRASL_ANT_CLI_CASOS` (con ok puntual; el listado ya quedó en `docs/` por 2.5); verificar en `RDB$RELATIONS`/`RDB$PROCEDURES` que no existen. Las tres sentencias quedaron al final de `openspec/changes/archive/2026-11-23-apt-isr-intelsis-cruce-importes/sql-prod/99-tmp-drop.sql` (lista unica de limpieza de tepic-prod, junto con ISR y DIOT).

## Workflow follow-up

- Archivar el change con `jkmate-archive` (sincroniza las specs a `openspec/specs/generar_traslado_anticipo_cl/` y ofrece la subida de 04/05 al repositorio de migraciones).
- Reversión de datos, si hiciera falta antes de 7.2: `db-scripts/generar_traslado_anticipo_cl/rollback/fix-traslados-ant-cli-revertir.sql`, con ok explícito.
