## 1. Respaldo

- [x] 1.1 Extraer el DDL vigente de `PROC_SET_CLIENTE_PRECONFIG` con `extract_ddl` (`jk3-DESARROLLO`) a `db-scripts/solicitudes_posibles_editar/rollback/proc_set_cliente_preconfig_edad-rollback.sql`, envuelto en `SET TERM`. Verificar que tiene los 8 parámetros (con `COD_USUARIO`) y los dos `UPDATE` (`PRE_CONFIG_CLIENTE` y `CONFIG_CUOTA_PER_CLI_TEMP`). Si difiere de lo que asume el script de 2.1, actualizar 2.1 antes de seguir.

## 2. Base de datos

- [x] 2.1 Aplicar `db-scripts/solicitudes_posibles_editar/pendientes/proc_set_cliente_preconfig_edad.sql` (`CREATE OR ALTER` de `PROC_SET_CLIENTE_PRECONFIG` que calcula `EDAD` con `PROC_CALC_EDAD(:FECHA_NACIMIENTO, CURRENT_DATE)`). Verificar con `describe-procedure` que el SP compila (`validBlr: true`), mantiene los 8 parámetros de entrada y `RESULTADO`/`MENSAJE` de salida, y que el código incluye `P.EDAD = :V_EDAD`.

## 3. Verificación

- [x] 3.1 Verificar el cálculo con `SELECT E.EDAD FROM PROC_CALC_EDAD(<fecha>, DATE '2026-11-26') E` para los tres casos del spec: 06/03/1996 → 30, 10/12/1977 → 48, 26/11/2000 → 26.
- [x] 3.2 En el formulario (vista previa o navegador), cambiar la fecha de nacimiento de un integrante de `GRILLA_SOLICITUDES` y guardar. Verificar con un `SELECT` sobre `PRE_CONFIG_CLIENTE` por `COD_CONFIGURACION`/`COD_CLIENTE`/`ORDEN` que `FECHA_NACIMIENTO` y `EDAD` quedaron consistentes, que los demás campos y `CONFIG_CUOTA_PER_CLI_TEMP.COD_CATEGORIA_AFILIADO` tienen lo que se cargó, y que la `EDAD` de las otras filas de la configuración no cambió. Restaurar después la fecha original del dato de prueba.
  - Verificado el 2026-11-27 en DESARROLLO: configuración 37448, `ORDEN` 1073766657, fecha 10/12/1977 → `EDAD` 48; las otras 7 filas sin cambios. El desarrollador decidió no restaurar la fecha (base de desarrollo).

## 4. Testing automatizado (Playwright)

- [x] 4.1 `solicitudes_posibles_editar` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (no hay spec que escribir). Correr `npm test -- -g "solicitudes_posibles_editar"` y verificar que pasa.
