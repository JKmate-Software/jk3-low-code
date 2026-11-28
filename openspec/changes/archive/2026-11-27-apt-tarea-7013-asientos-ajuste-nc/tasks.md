# Tasks

Bases y scripts:

- **Bases** (`firebird-clientes`):
  - `base: "tepic-test"`: copia del 25/11/2026 con los asientos regenerados de #6957 y #6979. Solo
    lectura.
  - `base: "tepic-prod"`: estructura, staging, carga y controles.
- **Scripts:** en `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`. Son bases de cliente y quedan fuera del
  flujo de `pendientes/`:
  - [tepic-test-01-calcular-ajuste.sql](../../../db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-test-01-calcular-ajuste.sql);
  - [tepic-prod-02-estructura.sql](../../../db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-prod-02-estructura.sql);
  - [tepic-prod-03-datos-ajuste.sql](../../../db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-prod-03-datos-ajuste.sql)
    (se genera en 2.1);
  - [tepic-prod-04-controles.sql](../../../db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-prod-04-controles.sql);
  - [tepic-prod-05-rollback.sql](../../../db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-prod-05-rollback.sql)
    (solo si hay que revertir).
- **Ejecución (design D7):**
  - **DDL y datos en prod:** con ok del desarrollador por script, lo corre el agente con el parámetro
    `change`. Si `validateSql` lo rechaza, lo corre el desarrollador a mano y confirma. No se reescribe.
  - **Carga de asientos:** un solo ok para los 19, después de que los controles PRE den bien.
  - **Consultas de lectura:** sin `change`.
- **Prod fuera de la excepción vigente:** la carga de asientos no está entre lo que cubre la excepción de
  tepic-prod. Cada escritura lleva su ok puntual.

## 1. Cálculo en la copia (tepic-test)

- [x] 1.1 Correr A1 a A4, B1 a B4 y C1 y C2 de `tepic-test-01`, una por vez y sin `UNION` (design D2).
  Guardar los resultados en el scratchpad de la sesión (JSON), porque se usan en 2.1, 3.2 y 4.2. Con ellos,
  calcular `DIF = debió − vigente` por cuenta (A) y por centro de costo (B), redondeado a 2 decimales y sin
  ceros.

  Verificación:
  - A: 19 combinaciones (origen, período), 8 `NCD` y 11 `NCP`;
  - en cada una, Σ`DIF` = 0 y Σ`DIF > 0` igual al "Ajuste debe" del Excel del período (ver PRE-2 en
    `tepic-prod-04`);
  - totales al debe: `NCD` 737.041,26 (suma de los 8 períodos del Excel; la 4104 sola da 732.500,08) y `NCP` 237.134,36.
- [x] 1.2 Controles D1 a D3 de `tepic-test-01` (design D3), cruzando A y B:
  - **D1:** cada origen y período cierra;
  - **D2:** en cada cuenta con imputación, Σ de B es igual al `DIF` de A (±0,01);
  - **D3:** no hay filas de B cuya cuenta no esté en A;
  - además, el neto de A1/A3 es igual al `NETO_DET` de C1/C2 por período y cuenta.

  Si D2 o D3 tienen filas, se para y se decide con el desarrollador antes de seguir (design D3).

  Verificación: D1, D2 y D3 sin filas, o la decisión del desarrollador anotada en esta task.

## 2. Estructura y staging en tepic-prod

- [x] 2.1 Generar `tepic-prod-03-datos-ajuste.sql` con los `DIF` de 1.1, en el formato del encabezado del
  archivo: un `INSERT ... VALUES` por fila, sin `DELETE`. Completar el encabezado con la cantidad de filas y
  los totales. Mostrárselo al desarrollador.

  Verificación:
  - la cantidad de `INSERT` es igual a la de filas de A y B;
  - Σ`DIF > 0` por origen da 737.041,26 (`NCD`) y 237.134,36 (`NCP`), y la 4104 de `NCD` suma 732.500,08;
  - el archivo no tiene `UNION` ni `DELETE` fuera de los comentarios.
- [x] 2.2 Con ok, correr `tepic-prod-02-estructura.sql` (pasos 1 a 3). Anotar en
  `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md` (Confirmados):
  - `TMP_T7013_CARGAR_AJUSTE`, `TMP_EX_T7013_CONTROL`, `TMP_T7013_AJ_CC` y `TMP_T7013_AJ_CUENTA`, en ese
    orden;
  - condición para borrarlos: change archivado y la contadora ya no pide revertir;
  - sentencias: paso 99 del script 02.

  `TEPIC_AJUSTES_NC_T7013` no se anota, porque queda como traza.

  Verificación:
  - `RDB$RELATIONS` muestra las 3 tablas;
  - `RDB$PROCEDURES` muestra `TMP_T7013_CARGAR_AJUSTE` con `RDB$VALID_BLR = 1`;
  - `RDB$EXCEPTIONS` muestra `TMP_EX_T7013_CONTROL`;
  - las 4 filas están en `objetos-a-borrar.md`.
- [x] 2.3 Con ok sobre el archivo generado en 2.1, correr `tepic-prod-03-datos-ajuste.sql` con
  `execute-batch-queries`, en tandas de hasta 20 `INSERT` y con `change`. Si una tanda tiene errores, se
  para y se informa cuáles filas faltan.

  Verificación: `COUNT(*)` de `TMP_T7013_AJ_CUENTA` y `TMP_T7013_AJ_CC` igual a las filas de A y B.

## 3. Controles previos (tepic-prod)

- [x] 3.1 Correr PRE-2 y PRE-3 de `tepic-prod-04`.

  Verificación:
  - PRE-2: 19 filas, todas con `SUMA_DIF = 0` y `AJUSTE_DEBE` igual al Excel por período;
  - PRE-3: `CERRADO = 0`, `ACTIVO = 1` y rango del ejercicio de 2026-01-01 a 2026-12-31.
- [x] 3.2 Correr PRE-1a y PRE-1b de `tepic-prod-04` y compararlas fila por fila con C1 y C2 de 1.1.

  Verificación: los dos resultados son idénticos (`N_ASIENTOS`, `NETO_DET` y `NETO_CC` por origen, período
  y cuenta). Si algo difiere, se para y se informa qué asientos cambiaron después del 25/11.

## 4. Carga de los asientos de ajuste (tepic-prod)

- [x] 4.1 Con un ok para los 19, ejecutar `SELECT * FROM TMP_T7013_CARGAR_AJUSTE('<origen>', <período>)`:
  - orden: primero `NCD` 202601 a 202608, después `NCP` 202601 a 202611;
  - una llamada por asiento, con `change`;
  - se para al primer error;
  - si choca `UK_ASIENTOS` por `CODIGO` (otro usuario grabó al mismo tiempo), se reintenta ese asiento una
    vez.

  Verificación: cada llamada devuelve `COD_ASIENTO`, `CODIGO`, `TOTAL_DEBE = TOTAL_HABER` igual al Excel
  del período, y `N_IMPUT > 0` donde el staging tiene imputación.
- [x] 4.2 Correr POST-1, POST-2a, POST-2b y POST-3 de `tepic-prod-04`.

  Verificación:
  - POST-1: 19 filas;
  - POST-2a y POST-2b: 0 filas;
  - POST-3: para cada origen, período y cuenta, `NETO_DET` (PRE-1a/1b) + `NETO_AJUSTE` es igual al neto
    debió de A2/A4, con ±0,01. Se informan las diferencias si las hay.

## 5. Cierre

- [x] 5.1 Dejar en `docs/explorations/7013-asientos-ajuste-nc.md`:
  - la tabla de los 19 asientos cargados (origen, período, `COD_ASIENTO`, `CODIGO`, fecha y total);
  - el resultado de los controles;
  - cómo revertir (script 05);
  - la advertencia de no regenerar ni volver a importar a contabilidad las NC de los dos universos (design,
    Risks);
  - los casos para la contadora: 3974, cuentas que entran o salen, y la 4104 duplicada en la #6979.

  Verificación: el archivo existe y su tabla coincide con POST-1.

## Testing

- **Testing automatizado (Playwright):** no aplica. No se tocan formularios.
- **Verificación manual:** el desarrollador o la contadora abre en el mayor un período ajustado (por
  ejemplo, 4104 en 2026-02) y comprueba que aparece el asiento `AJUSTE T7013 NC DOBLES 2026-02` con el
  importe del Excel (160.269,61).

## Workflow follow-up

- La limpieza de los objetos `TMP_T7013_*` la hace `apt-limpieza-fin-excepcion-tepic-prod`.
- Archivar con `jkmate-archive` cuando 5.1 esté entregado.
