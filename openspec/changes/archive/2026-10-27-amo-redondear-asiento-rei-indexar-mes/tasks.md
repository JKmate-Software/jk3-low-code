## 1. Preparación (con la versión actual del procedure)

- [x] 1.1 Respaldo del estado actual: volver a extraer `PROC_INDEXAR_MES` con `extract_ddl` de `jk3-DESARROLLO` y confirmar que coincide con `db-scripts/correcion_monetaria/rollback/proc-indexar-mes-redondeo-2-decimales-rollback.sql` (escrito al proponer, 2026-10-27); si difiere, regenerar el respaldo con el DDL vigente antes de seguir. Verificación: el cuerpo del archivo de rollback es igual al DDL extraído.
- [x] 1.2 Cargar el escenario de prueba `db-scripts/correcion_monetaria/datos-prueba/rei-redondeo-escenario.sql` en DESARROLLO (datos descartables, sin pasar por `pendientes/`). Verificación: `SELECT COD_INDICE, MES, INDICE FROM DET_INDICES WHERE COD_INDICE IN (3, 4) AND ANIO = 2024 AND MES IN (9, 10)` devuelve 4 filas y existe el asiento `DESCRIPCION = 'PRUEBA REI REDONDEO 6429'` con 3 renglones.
- [x] 1.3 Línea base con el procedure actual: `SELECT COD_CUENTA, COD_CUENTA_IMPUTA, ITEM, SALDO_CUENTA, AJUSTE, SALDO_CUENTA_TOTAL, ERROR FROM PROC_INDEXAR_MES('2024-10-15', 49, 23, 0)` con `query_database` (`GRABA = 0`, no escribe). Verificación: anotar el resultado en esta task; se espera que los `AJUSTE` sin redondear de las cuentas 1659 y 1073742143 redondeados por separado no sumen el `SALDO_CUENTA_TOTAL` redondeado (desbalance de 0,01 con los saldos actuales).
  - Resultado (2026-10-27, escenario cargado: asiento de prueba 96655):
    - 1659 (índice 4): `SALDO_CUENTA` 2500.49, `INDICE` 0.12245449, `AJUSTE` 306.1962196668237 → se grabaría 306.20.
    - 1073742143 (índice 3): `SALDO_CUENTA` 1500.07, `INDICE` 0.16665006, `AJUSTE` 249.9867507624626 → 249.99.
    - Contrapartida en 1654 (`COD_CUENTA_IMPUTA` del último índice recorrido): `SALDO_CUENTA_TOTAL` 556.1829704292863 → 556.18.
    - Renglones 306.20 + 249.99 = 556.19 contra 556.18: desbalance de 0,01, reproducido.

## 2. Base de datos

- [x] 2.1 Aplicar `db-scripts/correcion_monetaria/aplicados/20261027-proc-indexar-mes-redondeo-2-decimales.sql` (`CREATE OR ALTER PROCEDURE PROC_INDEXAR_MES`, misma firma; respaldo de la 1.1 en `rollback/20261027-proc-indexar-mes-redondeo-2-decimales-rollback.sql`). Verificación: `extract_ddl` muestra `AJUSTE_RED`/`TOTAL_RED` y el encabezado de comentario, y `SELECT RDB$PARAMETER_NAME, RDB$PARAMETER_TYPE, RDB$FIELD_SOURCE FROM RDB$PROCEDURE_PARAMETERS WHERE RDB$PROCEDURE_NAME = 'PROC_INDEXAR_MES' ORDER BY RDB$PARAMETER_TYPE, RDB$PARAMETER_NUMBER` devuelve los mismos 4 parámetros de entrada y 20 de salida que antes.
  - Aplicado a mano por el desarrollador en DESARROLLO el 2026-10-27 (`firebird-desarrollo` no conectado). El `RDB$PROCEDURE_SOURCE` resultante coincide byte a byte con el cuerpo del script (7037 bytes, mismo `HASH()`), contiene `AJUSTE_RED`, `TOTAL_RED` y el encabezado. Parámetros: mismos nombres, orden, tipos, largos y escalas que antes (4 de entrada, 20 de salida).

## 3. Verificación funcional en DESARROLLO

- [x] 3.1 Vista previa con la versión nueva: repetir la consulta de la 1.3. Verificación: `AJUSTE` y `SALDO_CUENTA_TOTAL` tienen a lo sumo 2 decimales, la suma de los `AJUSTE` de las cuentas es igual al `SALDO_CUENTA_TOTAL` de la fila de contrapartida, y cada `AJUSTE` difiere del de la línea base en a lo sumo 0,005 (spec: "Vista previa coincidente con lo grabado", "Diferencia con el cálculo anterior acotada al redondeo").
  - Resultado (2026-10-27): 1659 `AJUSTE` 306.2 (base 306.19622, dif. 0.00378); 1073742143 `AJUSTE` 249.99 (base 249.98675, dif. 0.00325); contrapartida `SALDO_CUENTA_TOTAL` 556.19 = 306.20 + 249.99. `SALDO_CUENTA` e `INDICE` iguales a la línea base.
- [x] 3.2 Generar el asiento (`GRABA = 1`) desde `abm/correcion_monetaria` con el botón GENERAR (`CONTROL_FORM_10038878`, webservice `Insertar_Indexar_Mes`): fecha 15/10/2024, ejercicio EJ 2024 (49), empresa 23. Verificación: el formulario no muestra error y devuelve el `COD_ASIENTO` nuevo.
  - 2026-10-27, hecho a mano por el desarrollador (con capturas): empresa FUTURO S.A, EJ 2024, fecha 15/10/2024 → "Se generó el asiento de ajuste." y se abrió el modal "Asiento de ajuste" (`abm/ingreso_asientos`) con 306,20 / 249,99 / 556,19, Total Debe = Total Haber = $ 556,19, Diferencia $ 0,00. En la base: `COD_ASIENTO` 96656, `CODIGO` 124256.
- [x] 3.3 Sobre el `COD_ASIENTO` de la 3.2: `SELECT COUNT(*) FROM DET_ASIENTOS WHERE COD_ASIENTO = <nuevo> AND (DEBE <> ROUND(DEBE, 2) OR HABER <> ROUND(HABER, 2))` devuelve 0, `SELECT SUM(DEBE) - SUM(HABER) FROM DET_ASIENTOS WHERE COD_ASIENTO = <nuevo>` devuelve 0, los `DEBE`/`HABER` coinciden con la vista previa de la 3.1, y `ASIENTOS.DESCRIPCION = 'R.E.I. MES: 9/2024'`, `FECHA = 2024-10-31` y las leyendas `COEF. R.E.I. ...` mantienen el formato anterior.
  - Resultado sobre 96656: 0 renglones con terceros decimales; `SUM(DEBE) - SUM(HABER)` = 0. Renglones: 1659 DEBE 306.20, 1073742143 DEBE 249.99, contrapartida 1654 HABER 556.19 (igual a la vista previa de la 3.1). `DESCRIPCION` 'R.E.I. MES: 9/2024', `FECHA` 2024-10-31, `TIPO_ASIENTO` 'Diario', `ES_AJUSTE` 1; leyendas `COEF. R.E.I. 0.12245449` / `COEF. R.E.I. 0.16665006`, mismo formato que el asiento anterior 96649 (`COEF. R.E.I. 0.10000002`).
- [x] 3.4 Validaciones intactas: volver a ejecutar `SELECT ERROR FROM PROC_INDEXAR_MES('2024-10-15', 49, 23, 0)`. Verificación: devuelve `ERROR = 'EL ASIENTO DEL MES YA EXISTE'`.
  - 2026-10-27: devuelve `'EL ASIENTO DEL MES YA EXISTE'`.
- [x] 3.5 Limpiar el escenario con `db-scripts/correcion_monetaria/datos-prueba/rei-redondeo-limpieza.sql`. Verificación: no quedan el asiento `PRUEBA REI REDONDEO 6429`, el asiento R.E.I. de 9/2024 (31/10/2024, empresa 23) ni los `DET_INDICES` 9/2024 y 10/2024 de los índices 3 y 4.
  - 2026-10-27, corrido a mano por el desarrollador: 0 asientos y 0 renglones de 96655/96656, 0 `DET_INDICES` de 9-10/2024 en los índices 3 y 4. Los asientos de ajuste previos (96649, 96650, 96651) siguen intactos.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Smoke de los dos consumidores del procedure, que ya están en `playwright/formularios.json` (`correcion_monetaria`, `no_usar_ajustes_monetarios`), sin spec nuevo: `npm test -- -g "correcion_monetaria"` y `npm test -- -g "no_usar_ajustes_monetarios"`. Verificación: ambos en verde (smoke: el formulario abre y sus controles responden; no es aval del cálculo, que cubre la sección 3).
  - 2026-10-27, con el SP nuevo aplicado: `npm test -- -g "correcion_monetaria|no_usar_ajustes_monetarios" --project=DESARROLLO` (un solo filtro para los dos) → 2 passed (`100384993-correcion_monetaria`, `100841231-no_usar_ajustes_monetarios`), 0 fallas, 0 entornos inalcanzables, exit 0.

## 5. Testing con Claude in Chrome

- [x] 5.1 La task 3.2 se ejercita con Claude in Chrome sobre la instancia DESARROLLO (abrir `abm/correcion_monetaria`, cargar fecha/ejercicio/empresa, GENERAR y leer el mensaje y el `COD_ASIENTO`). Si no está disponible, la 3.2 la hace el desarrollador a mano y confirma con captura o descripción explícita de lo visto.
  - Claude in Chrome no estaba disponible en la sesión: la 3.2 la hizo el desarrollador a mano y la confirmó con dos capturas (mensaje de éxito y modal del asiento balanceado).
