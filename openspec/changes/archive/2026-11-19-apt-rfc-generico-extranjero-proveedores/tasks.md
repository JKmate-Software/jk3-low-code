# Tasks

## 1. Base de datos — PROC_VALIDAR_INSERT_PROVEEDORES

- [x] 1.1 Verificar que `db-scripts/proveedores/rollback/PROC_VALIDAR_INSERT_PROVEEDORES-rfc-generico-rollback.sql` coincide con el DDL vigente en DESARROLLO (`extract_ddl` de `jk3-TEPIC`, procedure `PROC_VALIDAR_INSERT_PROVEEDORES`); si difiere, reextraerlo antes de aplicar. Verificación: el cuerpo del respaldo es idéntico al DDL extraído.
- [x] 1.2 Aplicar `db-scripts/proveedores/pendientes/PROC_VALIDAR_INSERT_PROVEEDORES-rfc-generico.sql` (agrega `XEXX010101000` a la condición de RFC genéricos, misma firma). Verificación: `extract_ddl` muestra `IN ('XAXX010101000', 'XEXX010101000')`.
- [x] 1.3 Verificar el SP por `firebird-desarrollo` con `SELECT * FROM PROC_VALIDAR_INSERT_PROVEEDORES(NULL, NULL, '<rfc>', <cod_proveedor>)`: `XEXX010101000` y `XAXX010101000` con un `COD_PROVEEDOR` cualquiera → `VALIDO = 1`; un `CUIT` existente no genérico con `COD_PROVEEDOR = NULL` → `VALIDO = 0`; ese mismo `CUIT` con su propio `COD_PROVEEDOR` → `VALIDO = 1`.

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): `abm/proveedores` ya está en `playwright/formularios.json`; el smoke genérico lo cubre (el change no toca el formulario). Correr `npm test -- -g "proveedores"` y verificar que pasa.
- [x] 2.2 Verificación manual en `abm/proveedores` (DESARROLLO, con PRJ_MEXICO, `ES_PERSONA` sin marcar): grabar dos proveedores con RFC `XEXX010101000` (alta) y modificar un tercero a ese RFC, sin aviso de duplicado; confirmar que un RFC no genérico repetido sigue mostrando "Ya existe un proveedor con el mismo NIT o nro de documento". Requiere confirmación del desarrollador (captura o descripción de lo visto).

## Workflow follow-up

- Archivar el change con `jkmate-archive` (subir la migración del SP a ClienteFlutterMigraciones).
