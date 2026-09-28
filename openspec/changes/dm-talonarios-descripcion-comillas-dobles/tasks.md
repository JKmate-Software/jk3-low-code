## 1. Script de datos

- [ ] 1.1 Escribir el script de `UPDATE` en `db-scripts/talonarios/pendientes/dm-fix-comillas-descripcion-talonarios.sql` (ver SQL en `design.md` - Decisions) y verificar que el archivo existe con ese contenido exacto. No ejecutarlo — la ejecución requiere confirmación explícita del desarrollador (ver `db-scripts/README.md` y `CLAUDE.md` - "Seguridad de datos").

## 2. Ejecución y verificación

- [ ] 2.1 Tras confirmación explícita del desarrollador, ejecutar el script (vía `query_database` si el agente puede, o manualmente por el desarrollador si no) y verificar con `SELECT COUNT(*) FROM TALONARIOS WHERE DESCRIPCION LIKE '%"%'` que el resultado sea 0.
- [ ] 2.2 Mover el archivo a `db-scripts/talonarios/aplicados/` con prefijo de fecha (`AAAAMMDD-dm-fix-comillas-descripcion-talonarios.sql`) y verificar que ya no quede en `pendientes/`.

## 3. Testing

Testing automatizado (Playwright): no aplica — este change no modifica ningún formulario, control ni evento de UI, es exclusivamente un script de datos sobre `TALONARIOS`.

Verificación manual: el conteo de registros con comillas dobles en `TALONARIOS.DESCRIPCION` antes/después de la ejecución (tarea 2.1) es la verificación de este change — no hay pantalla ni flujo de usuario que ejercitar. Requiere confirmación del desarrollador de que el conteo posterior dio 0.
