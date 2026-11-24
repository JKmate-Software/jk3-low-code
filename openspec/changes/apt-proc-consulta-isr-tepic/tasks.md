# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`), bajo la excepción de la
memoria `trabajo-en-tepic-prod`. Los scripts están en `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/`.

- Las reglas de `jkmate-apply` aplican igual: ok sobre el grupo mostrado, una sentencia por
  `execute-query` con `change: "apt-proc-consulta-isr-tepic"`, y parar en el primer error.
- Al terminar, cada script pasa a `aplicados/`.
- Se necesitan los objetos `TMP_` de `apt-isr-intelsis-cruce-importes` (se borran ≈ 2026-11-28). Este
  change se aplica antes de esa fecha.

## 1. Tablas permanentes

- [x] 1.1 Aplicar `01-isr-tablas.sql` (4 sentencias: `ISR_AJUSTES`, `ISR_ABONOS_MIG` y sus `COMMENT ON TABLE`). Verificación: `RDB$RELATIONS` muestra las dos tablas; `RDB$RELATION_FIELDS` muestra 6 y 17 columnas; `RDB$RELATION_CONSTRAINTS` muestra `PK_ISR_AJUSTES`.
- [x] 1.2 Aplicar `02-isr-ajustes-carga.sql` (1 sentencia). Verificación: `SELECT CONCEPTO, COUNT(*), SUM(IMPORTE)` agrupado sobre `ISR_AJUSTES` da lo mismo que sobre `TMP_ISR_AJUSTES` (total 3.444, todas con `EJERCICIO` 2025).
- [x] 1.3 El desarrollador corre `03-isr-abonos-mig-carga.sql` en SQLHammer (INSERT, COMMIT y 4 índices) y avisa el tiempo. Verificación (por MCP): `SELECT MOV, ORIGEN_CRED, COUNT(*), SUM(IMPORTE)` agrupado da lo mismo en `ISR_ABONOS_MIG` y en `TMP_ABONOS_MIG_MOV` (total 1.252.761); `RDB$INDICES` muestra `UQ_ISR_ABONOS_MIG_MOV`, `IX_ISR_ABONOS_MIG_DOC`, `IX_ISR_ABONOS_MIG_CRED` e `IX_ISR_ABONOS_MIG_PROP`, todos activos.

## 2. SP PROC_CONSULTA_ISR_TEPIC

- [x] 2.1 Aplicar `04-proc-consulta-isr-tepic.sql` (1 sentencia). Verificación: `RDB$PROCEDURES` muestra `PROC_CONSULTA_ISR_TEPIC` con `RDB$VALID_BLR` = 1 y 2 parámetros de entrada; `RDB$DEPENDENCIES` del SP muestra `ISR_ABONOS_MIG` e `ISR_AJUSTES` y ningún objeto `TMP_`.
- [x] 2.2 Casos testigo con `SELECT ... FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31') WHERE ...`. Primero se prueba un caso por MCP; si tarda, el desarrollador corre la consulta. Verificación: crédito 114951 (BR2013) con `ABONOS_TOTAL_ANT` 6.412,93 y `ABONOS_TOTAL_ANIO_ACT` 112,07; contrato 134037 (CEN6475) con `ABONOS_TOTAL_ANIO_ACT` 9.397,72 y `BONIFICACIONES_ANIO_ACT` 352,34; MA9946 con `SALDO_TOTAL` 108.612,00. Son los mismos valores que da la v10.
- [x] 2.3 Equivalencia con la v10 (design D6). El desarrollador corre en SQLHammer, para `('2025-12-31', '2024-12-31')`, `COUNT(*)` y `SUM` de las 16 columnas de importe más `NETO` y `EXENTO`, sobre `PROC_CONSULTA_ISR_TEPIC` y sobre `TMP_PROC_COBROS_ACT`. El agente le pasa la consulta armada. Verificación: los dos devuelven 21.363 filas, y cada suma difiere en menos de 0,01.

## 3. Documentación

- [x] 3.1 Sumar al documento `docs/explorations/isr-intelsis-cruce-importes-diferencias.md`, en "Estado para retomar", que la v10 quedó como `PROC_CONSULTA_ISR_TEPIC`, con las tablas `ISR_AJUSTES` e `ISR_ABONOS_MIG`, y el resultado de 2.3. Verificación: la sección nombra los 3 objetos y el resultado de la comparación.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas SQL de los grupos 1 y 2. Verificación: `git status` no muestra cambios fuera de `openspec/changes/apt-proc-consulta-isr-tepic/`, `db-scripts/PROC_CONSULTA_ISR_TEPIC/` y `docs/explorations/`.
- [x] 4.2 Verificación manual: el desarrollador confirma que `PROC_CONSULTA_ISR_TEPIC` reemplaza a `PROC_COBROS_ACT` en el uso que le dan (reportes gerenciales, cruces con otros informes). Verificación: confirmación explícita del desarrollador (2026-11-22: "PROC_CONSULTA_ISR_TEPIC es lo que se necesita"; pidió sumar `PROC_COBROS_ACT` a la lista de objetos a borrar).

## 5. Consumidores de PROC_COBROS_ACT (tarea 6893, agregado 2026-11-23)

`JKMT_DONDE_SE_USA` no los encontró, pero en tepic-prod el panel 913 "ISR" (`PANELES.CONSULTA_SQL`) y
su webservice 111741876 (`PROC_COBROS_ACT`, `DATASET_SQL`) llamaban a `PROC_COBROS_ACT`.

- [x] 5.1 Aplicar en tepic-prod `aplicados/20261123-05-panel-isr-proc-consulta-isr-tepic.sql` (2 sentencias: `UPDATE PANELES` del panel 913 y `UPDATE METODOS_WEBSERVICES` del ws 111741876, que pasa a llamarse `PROC_CONSULTA_ISR_TEPIC`). El ws va por UPDATE directo porque `modificar_webservice` de `jk3-TEPIC` escribe en `JARDINESTEPICDEV`, no en tepic-prod. Verificación: el panel y el ws nombran `PROC_CONSULTA_ISR_TEPIC`; los parámetros del ws (`FECHA_HASTA`, `FECHA_CORTE`) no cambian; el SP devuelve filas para `('2025-12-31', '2024-12-31')`.
- [x] 5.2 En dev (`JARDINESTEPICDEV`), el ws 111741876 se dejó con `PROC_COBROS_ACT` (versión 3, porque el SP nuevo no existe en dev). Verificación: `METODOS_WEBSERVICES` de dev, `COD_MODIFICACION` 3, muestra `PROC_COBROS_ACT`.

## 6. Limpieza de objetos temporales (heredada de apt-isr-intelsis-cruce-importes)

- [ ] 6.1 ≈ 2026-11-28, con ok propio, ejecutar en tepic-prod `openspec/changes/archive/2026-11-23-apt-isr-intelsis-cruce-importes/sql-prod/99-tmp-drop.sql` (21 sentencias: los 18 `TMP_` más `PROC_COBROS_ACT` y, desde 2026-11-23, `TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK` de la tarea 6904, con respaldo en `99-rollback-proc-cobros-act.sql` de la misma carpeta). Antes, exportar `TMP_CUOTAS_INFLADAS`; `TMP_ISR_AJUSTES` ya está copiada en `ISR_AJUSTES`. Requiere la task 5.1 (sin consumidores de `PROC_COBROS_ACT`). Verificación: `RDB$RELATIONS`/`RDB$PROCEDURES` no devuelven ninguno de los 21 objetos.

## Workflow follow-up

- `PROC_COBROS_ACT` se elimina junto con los `TMP_`: quedó como primera sentencia de `archive/2026-11-23-apt-isr-intelsis-cruce-importes/sql-prod/99-tmp-drop.sql` (task 6.1 de este change, 21 sentencias), con respaldo en `sql-prod/99-rollback-proc-cobros-act.sql`. Desde la task 5.1 de este change ya no tiene consumidores en tepic-prod (el panel 913 y el ws 111741876 usan `PROC_CONSULTA_ISR_TEPIC`).
- En la migración a dev (≈ 2026-12-01): llevar también el panel 913 y el ws 111741876 a `PROC_CONSULTA_ISR_TEPIC`, que la migración de esquema no los cubre.
- Al terminar la excepción de tepic-prod (≈ 2026-12-01), el desarrollador sube `ISR_AJUSTES`, `ISR_ABONOS_MIG` y `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones (la carga de datos de las tablas no va por migración de esquema).
- Change posterior: regla E+1 (los ajustes de saldo de E se descuentan de los abonos de E+1) y redondeo del saldo calculado.
- Archivar con `jkmate-archive`.
