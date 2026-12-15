## 1. Preparación

- [x] 1.1 Capturar el DDL actual de `PROC_ACT_CLIENTES_PRE_CONFIG` con `extract_ddl` (tool MCP `jk3-DESARROLLO`) y guardarlo como referencia de rollback — verificado que el DDL capturado coincide con el que se ve hoy en la base

## 2. Redactar el nuevo DDL de `PROC_ACT_CLIENTES_PRE_CONFIG`

> Nota descubierta durante el apply: no existe una tool MCP para modificar un procedure (a diferencia de `modificar_webservice`/`modificar_browser`), y `query_database` está restringida a SELECT. El procedure se aplica igual que el backfill: como script manual en `db-scripts/crm/pendientes/` (ver design.md — Decisions/Migration Plan).

- [x] 2.1 Rama de alta (`COD_CLIENTE_EXISTENTE = 0`): declarar variables `COD_TIPO_MASCOTA`/`COD_RAZA_MASCOTA`/`COLOR_MASCOTA`/`ES_MASCOTA`, agregarlas al `SELECT ... INTO` de `PRE_CONFIG_CLIENTE`, calcular `ES_MASCOTA = IIF(COD_TIPO_MASCOTA IS NOT NULL OR COD_RAZA_MASCOTA IS NOT NULL, 1, NULL)` y agregar las 4 columnas al `INSERT INTO CLIENTES(...)` — verificado contra los escenarios de `specs/pre_config_cliente/sincronizacion-datos-mascota-cliente/spec.md` (Requirement: alta de cliente)
- [x] 2.2 Rama de actualización (`COD_CLIENTE_EXISTENTE <> 0`): agregar los mismos 3 campos al `SELECT ... INTO`, recalcular `ES_MASCOTA` con el mismo criterio OR, y agregar las 4 columnas al `UPDATE CLIENTES SET ...` con `COALESCE(:CAMPO_NUEVO, CLIENTES.CAMPO)` para preservar el valor existente — verificado contra los escenarios de `specs/pre_config_cliente/sincronizacion-datos-mascota-cliente/spec.md` (Requirement: actualización de cliente existente)
- [x] 2.3 Guardar el `CREATE OR ALTER PROCEDURE` completo en `db-scripts/crm/pendientes/act-clientes-pre-config-sync-mascota.sql` — archivo creado, no ejecutado

## 3. Redactar el script de backfill de datos

- [x] 3.1 Redactar el `UPDATE` genérico (join `PRE_CONFIG_CLIENTE` → `CONFIG_CUOTA_PER_CLIENTES` por `COD_CONFIGURACION`+`ORDEN` → `CLIENTES` por `COD_CLIENTE` — corregido durante el apply: `PRE_CONFIG_CLIENTE.COD_CLIENTE` directo no es confiable, ver `design.md`; condición `COD_TIPO_MASCOTA IS NOT NULL OR COD_RAZA_MASCOTA IS NOT NULL`, `COALESCE` para no pisar datos existentes; resuelto con subconsultas correlacionadas por ser Firebird, con desempate por `COD_CONFIGURACION DESC` para los casos de un mismo `COD_CLIENTE` con más de una fila de mascota) tal como quedó definido en `design.md` — validado contra DESARROLLO: 7 casos con el join correcto (el join directo daba 25, falsos positivos)
- [x] 3.2 Guardar el script en `db-scripts/crm/pendientes/backfill-mascota-clientes-pre-config.sql`, incluyendo el `SELECT` de conteo previo (comentado, para que el desarrollador lo corra antes del `UPDATE`) que cubre la revisión de `CLIENTES.ES_MASCOTA = 0` explícito pedida en el riesgo de `design.md`

## 4. Confirmación y aplicación manual (a cargo del desarrollador)

- [x] 4.1 Mostrado al desarrollador el contenido de `act-clientes-pre-config-sync-mascota.sql` — confirmado explícitamente, sin cambios
- [x] 4.2 Mostrado al desarrollador el contenido de `backfill-mascota-clientes-pre-config.sql` — se detectó y corrigió un error real de join (`PRE_CONFIG_CLIENTE.COD_CLIENTE` directo no es confiable; corregido a pasar por `CONFIG_CUOTA_PER_CLIENTES`), y con la versión corregida se confirmó explícitamente
- [x] 4.3 El desarrollador aplicó el procedure en DESARROLLO y el backfill en el entorno de testing. Ambos archivos movidos a `db-scripts/crm/aplicados/20260910-*.sql`
- [x] 4.4 Releído el procedure en frío con `extract_ddl` contra DESARROLLO (post-aplicación) y confirmado que las 4 columnas de mascota están presentes en ambas ramas (INSERT y UPDATE), coincidiendo exactamente con lo redactado en el script

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): no aplica — este change no modifica ningún formulario/UI, es exclusivamente un stored procedure y un script de datos
- [x] 5.2 Testing con Claude in Chrome: no aplica por el mismo motivo (sin superficie de UI a ejercitar)
- [x] 5.3 Verificación manual: el desarrollador ejercitó el flujo de confirmación de venta con un beneficiario con datos de mascota en el entorno de testing (como parte de validar el backfill) y confirmó explícitamente que el resultado es correcto
