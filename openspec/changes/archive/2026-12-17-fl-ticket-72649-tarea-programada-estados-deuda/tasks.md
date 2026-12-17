# Tasks

## 1. Base de datos (DESARROLLO)

- [x] 1.1 Crear `PROC_ACT_EST_DEU_DIAS_X_CODCF` con `db-scripts/estados_deudas/pendientes/fl-72649-06-proc-act-est-deu-dias-x-codcf.sql` (SP nuevo, inverso en el encabezado; se aplica con la confirmación de jkmate-apply) y verificar que figura en `RDB$PROCEDURES`
- [x] 1.2 Verificar el SP en DESARROLLO sin modificar datos: `EXECUTE PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF(NULL)` devuelve `RESULTADO = 0` con el mensaje del parámetro, y con un código inexistente (p. ej. `-1`) devuelve `RESULTADO = 0` nombrando el código
  - 2026-12-17: verificado con isql local (la tool MCP no devuelve salidas de EXECUTE PROCEDURE): NULL da RESULTADO 0 "Falta el parametro P_COD_CONFIGURACION."; -1 da RESULTADO 0 "No existe la solicitud -1 en CONFIG_CUOTAS_PERIODICAS."; ACTUALIZADA 0 en ambos; con ROLLBACK.

## 2. Tarea programada genérica (`docs/despliegues/tareas-programadas/`)

- [x] 2.1 Escribir `actualizar-estados-deuda.bat` según design.md (parámetros base y generador obligatorios, `ISC_USER`/`ISC_PASSWORD`/`JK_ISQL`/`JK_LOG_DIAS`, `isql -o` a `logs\ejecutar_<generador>_<ts>.sql`, ejecución con `-e -m` a `logs\<generador>_<ts>.log`, códigos 0/1/2, limpieza con `forfiles`); verificar que sin parámetros o sin `ISC_PASSWORD` termina con código 1 sin conectarse a ninguna base
  - 2026-12-17: probado en una copia en el scratchpad: sin parámetros, sin ISC_PASSWORD, generador inexistente, JK_ISQL inexistente y base inaccesible terminan con código 1 sin ejecutar nada (la base inaccesible deja el error de isql en el ejecutar_*.sql). Se agregó .gitignore con logs/.
- [x] 2.2 Escribir `generar-estados-deuda-x-dias.sql` (líneas `EXECUTE PROCEDURE PROC_ACT_EST_DEU_DIAS_X_CODCF(<cod>); COMMIT;` con el filtro de `PROC_ACT_EST_DEU_X_DIAS`, y el `SELECT` de resumen por estado al final) y `generar-estados-deuda-honduras.sql` (adaptado de `workspace/generar_script_cuotas_per.sql`, sin `OUTPUT`); verificar que el SELECT del generador de días corre por `firebird-desarrollo` y devuelve las líneas esperadas
  - 2026-12-17: en DESARROLLO el SELECT de días devuelve 0 filas (hoy ningún estado tiene rango; las líneas reales se ven en 3.1) y el de resumen corre; el de Honduras genera líneas (ej. PROC_ACT_EST_DEU_CUOPER_X_CODCF(4); COMMIT;).
- [x] 2.3 Escribir `README.md` de la carpeta: qué hace, contrato del generador y cómo sumar el de un cliente nuevo, instalación en el server (carpeta, `setx` de `ISC_PASSWORD` para la cuenta de la tarea, `JK_ISQL`), `schtasks /Create` nocturno con una sola instancia, lectura de logs y códigos de salida, rollback; verificar que los comandos citados coinciden con los nombres y parámetros del `.bat`
- [x] 2.4 Actualizar el paso 6 de `docs/despliegues/zunda/fl-72649-README.md` para que apunte a `docs/despliegues/tareas-programadas/` con `generar-estados-deuda-x-dias.sql`, agregar la migración nueva al paso 1 y el `DROP` del SP al rollback; verificar releyendo el archivo

## 3. Prueba integrada en DESARROLLO

- [x] 3.1 Con el ok del desarrollador (modifica datos de DESARROLLO): cargar `db-scripts/estados_deudas/datos-prueba/fl-72649-estados-deuda-prueba.sql`, correr `actualizar-estados-deuda.bat <DESARROLLO> generar-estados-deuda-x-dias.sql` con el isql local y verificar código 0, el log con las 3 solicitudes de prueba y el resumen, y que cada una quedó en el estado de su rango (SELECT por `firebird-desarrollo`); después correr el bloque LIMPIEZA del fixture y verificar que no queda ningún estado `PRUEBA 72649`
  - 2026-12-17: fixture cargado con isql (solicitudes 243143, 471014 y 628769, con 473, 0 y 47 días). El .bat, corrido desde una copia en el scratchpad contra 10.0.0.32/3050:H:\jakemate\ImpTest\PLENITUD_TEST.fdb, terminó con código 0: 3 líneas, ACTUALIZADA 1/0/1 y resumen 1 por estado. Las solicitudes quedaron en MOROSO (91 sin tope), AL DIA (0-0) y 2 A 3 MESES (31-90). Con un generador de prueba con una línea inválida el .bat siguió con la siguiente y terminó con código 2, con Statement failed en el log. LIMPIEZA corrida: 0 estados PRUEBA 72649, 0 estados con rango y las 3 solicitudes de vuelta en ACTIVO (1).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Sin formularios tocados: no hay spec ni smoke nuevo que correr (`abm/estados_deudas` no cambia). Verificar con `git status` que el change no modificó nada bajo `JK3-ADA/Forms/`
  - 2026-12-17: git status (carpeta real) sin cambios bajo JK3-ADA/Forms/.

## Workflow follow-up

- Archivar con jkmate-archive y subir la migración del SP (va después de la 144).
- Instalación en Zunda a cargo del desarrollador, siguiendo `docs/despliegues/zunda/fl-72649-README.md`.
- Mensaje al cliente en el ticket #72649 solo al cierre, si aplica.
