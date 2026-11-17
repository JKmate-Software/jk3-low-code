# Tasks

Base destino de todos los scripts: **tepic-prod**, con `firebird-clientes` y `base: "tepic-prod"`
(design.md D1). Los scripts se aplican con el ok puntual del desarrollador sobre el grupo, una
sentencia por `execute-query` con `change: "apt-diot-omitir-articulos"`, en orden y parando al primer
error.

## 1. Respaldo y verificación previa (tepic-prod, solo lectura)

- [ ] 1.1 Verificar que la fuente vigente de `PROC_EXPORTAR_DIOT` en tepic-prod (`RDB$PROCEDURES.RDB$PROCEDURE_SOURCE` y `RDB$PROCEDURE_PARAMETERS`) es igual a `db-scripts/exportar_diot/aplicados/20261116-04-proc_exportar_diot_no_objeto_por_categoria.sql`, sin contar CR/LF, y que `ARTICULOS.OMITIR_EN_DIOT` todavía no existe. Si la SP difiere, parar y rehacer `pendientes/03-proc_exportar_diot_omitir_articulos.sql` sobre la versión vigente.
- [ ] 1.2 Extraer el estado previo de `PROC_EXPORTAR_DIOT` desde tepic-prod a `db-scripts/exportar_diot/rollback/tepic-prod-03-proc_exportar_diot_omitir_articulos-rollback.sql` (un `CREATE OR ALTER` completo con `SET TERM` y un encabezado que diga que el `DROP` de la columna va después). Verificar que el archivo tiene 3 entradas y 54 salidas.
- [ ] 1.3 Escribir `db-scripts/exportar_diot/rollback/tepic-prod-02-articulos_omitir_en_diot_datos-rollback.sql` con `UPDATE ARTICULOS SET OMITIR_EN_DIOT = NULL WHERE COD_ARTICULO IN ('COMB-0003', 'IMP-0009');`. El estado previo es NULL porque la columna es nueva. Verificar que el archivo existe.
- [ ] 1.4 Guardar como línea base la salida de `PROC_EXPORTAR_DIOT(10, 2026, 1)` y los conteos por `ARTICULO` de `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` para `COMB-0003` e `IMP-0009` (hoy: 115 y 17), y verificar que `GOC9303301F4` tiene `VALOR_TOTAL_ACTOS_16` = 88325 y `P_COL_50` = 2518.

## 2. Columna y marca de artículos

- [ ] 2.1 Aplicar `db-scripts/exportar_diot/pendientes/01-articulos_omitir_en_diot.sql` y verificar con `RDB$RELATION_FIELDS` que `ARTICULOS.OMITIR_EN_DIOT` existe con dominio `T_BOOLEAN_NULL`.
- [ ] 2.2 Aplicar `db-scripts/exportar_diot/pendientes/02-articulos_omitir_en_diot_datos.sql` y verificar que `SELECT COD_ARTICULO FROM ARTICULOS WHERE OMITIR_EN_DIOT = 1` devuelve exactamente `COMB-0003` e `IMP-0009` (escenario "Artículos de IEPS marcados").

## 3. Exclusión en PROC_EXPORTAR_DIOT

- [ ] 3.1 Aplicar `db-scripts/exportar_diot/pendientes/03-proc_exportar_diot_omitir_articulos.sql` y verificar con `RDB$PROCEDURE_PARAMETERS` que la firma no cambió: 3 entradas y 54 salidas (escenario "Firma sin cambios").
- [ ] 3.2 Ejecutar `PROC_EXPORTAR_DIOT(10, 2026, 1)` y comparar con la línea base de 1.4. Verificar que `GOC9303301F4` tiene `VALOR_TOTAL_ACTOS_16` = 88325 y `P_COL_50` = 0, y que los proveedores sin renglones de `COMB-0003`/`IMP-0009` no cambian (escenarios "Proveedor con renglones IEPS y gravados" y "Proveedores sin renglones omitidos").
- [ ] 3.3 Verificar que `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` sigue devolviendo 115 renglones de `COMB-0003` y 17 de `IMP-0009` (escenario "Renglones de IEPS en el borrador"), y que los renglones de comisión bancaria (`ARTICULO` NULL) siguen sumando a sus proveedores (escenario "Comisiones bancarias").

## 4. Registro

- [ ] 4.1 Mover los tres scripts a `db-scripts/exportar_diot/aplicados/AAAAMMDD-<nombre>.sql` con el encabezado `-- Change: apt-diot-omitir-articulos | Task: <n.m> | Base: tepic-prod | Modo: firebird-clientes | Aplicado: AAAA-MM-DD`, renombrar los rollback con el mismo prefijo de fecha, y verificar que `pendientes/` no tiene scripts de este change.

## Testing

- **Testing automatizado (Playwright)**: no aplica. El change no toca ningún formulario de
  `playwright/formularios.json`: son una columna, un script de datos y una SP, verificados por SQL en
  las tasks 2.x y 3.x.

## Workflow follow-up

- Change aparte: checkbox `OMITIR_EN_DIOT` en el ABM de Artículos, para que el operador marque los artículos.
- Subida al repositorio de migraciones: la hace el desarrollador cuando termine los cambios de DIOT en tepic-prod (design.md D1).
- Archivar con `jkmate-archive` (sin ofrecer la subida de migraciones).
