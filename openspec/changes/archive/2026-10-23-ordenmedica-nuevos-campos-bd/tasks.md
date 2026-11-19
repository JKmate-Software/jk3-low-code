## 1. Verificación previa y respaldo

- [x] 1.1 Justo antes de aplicar, repetir en `AREVALO64_FINISHED` (`firebird-lectura`) la consulta del 2026-10-22, que dio todo OK y 0 filas en ambas tablas: consultar `RDB$RELATION_FIELDS`/`RDB$FIELDS` de `ORDENES_MEDICAS` y `DET_ORDENES_MEDICAS` y confirmar: ninguna de las 11 columnas nuevas existe todavía, `DET_ORDENES_MEDICAS.PRACTICA` y `DIAGNOSTICO` son `VARCHAR(100)`, y existe el dominio `T_BOOLEAN` (`CHECK (VALUE IN (0,1))`). Si algo difiere, ajustar `db-scripts/ordenmedica/pendientes/nuevos-campos-ordenes-medicas.sql` antes de seguir.
- [x] 1.2 Listar desde `RDB$DEPENDENCIES` los SPs, vistas y triggers que dependen de `ORDENES_MEDICAS` y de `DET_ORDENES_MEDICAS.PRACTICA`/`DIAGNOSTICO`. Revisado el 2026-10-22 en `AREVALO64_FINISHED`: no hay vistas. Los SPs que usan `PRACTICA`/`DIAGNOSTICO` son `PROC_INSERTA_DET_ORDEN_MEDICA` (parámetros de entrada en `VARCHAR(100)`) y `PROC_GET_ORDENES_MEDICAS` (salidas `DIAGNOSTICO`/`EXAMEN` en `VARCHAR(100)`). No bloquean el `ALTER`. Su ampliación queda para la tarea del SP de grabación y lectura (ver design.md - Risks).
- [x] 1.3 Extraer el DDL actual de `ORDENES_MEDICAS` y `DET_ORDENES_MEDICAS` (`isql -ch <charset> -x`, o `extract_ddl` de `jk3-DESARROLLO`) a `db-scripts/ordenmedica/rollback/nuevos-campos-ordenes-medicas-rollback.sql`. El encabezado debe tener los `ALTER TABLE ... DROP` de las 11 columnas agregadas y la aclaración de que `PRACTICA`/`DIAGNOSTICO` no vuelven a 100.

## 2. Script de BD

- [x] 2.1 Aplicar `db-scripts/ordenmedica/pendientes/nuevos-campos-ordenes-medicas.sql` (13 `ALTER TABLE`, en orden) por el flujo de `jkmate-apply`, junto con su respaldo de la task 1.3. Al terminar, moverlo a `db-scripts/ordenmedica/aplicados/AAAAMMDD-nuevos-campos-ordenes-medicas.sql` con el encabezado de trazabilidad, y renombrar el respaldo con la misma fecha.

## 3. Verificación

- [x] 3.1 Repetir la consulta de la task 1.1 y confirmar las 8 columnas nuevas de `ORDENES_MEDICAS` y las 3 de `DET_ORDENES_MEDICAS` (todas nullable), y `PRACTICA`/`DIAGNOSTICO` con `RDB$CHARACTER_LENGTH = 200`.
- [x] 3.2 Confirmar que la cantidad de filas de ambas tablas y los valores de `PRACTICA`/`DIAGNOSTICO` coinciden con los de antes del script (contar o tomar una muestra en la task 1.1).

## 4. Testing

- [X] 4.1 Testing automatizado (Playwright): `1000010195-ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`) y no hay spec que escribir. Correr `npm test -- -g "ordenmedica"` con el toolchain externo (sin `npm install` en el repo) y confirmar que el formulario abre después del cambio de esquema.
- [X] 4.2 Verificación manual: abrir una orden médica existente en `1000010195-ordenmedica`, grabarla sin cambios y confirmar que no hay errores (la grabación real no la cubre el smoke). Requiere confirmación del desarrollador (captura o descripción de lo visto).
