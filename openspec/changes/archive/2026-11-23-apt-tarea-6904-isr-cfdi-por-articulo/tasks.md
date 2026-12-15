# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`), bajo la excepción de la
memoria `trabajo-en-tepic-prod`. Valen las reglas de `jkmate-apply`:
- ok sobre el grupo mostrado;
- una sentencia por `execute-query`, con `change: "apt-tarea-6904-isr-cfdi-por-articulo"`;
- parar en el primer error.

Las consultas sobre el SP completo o tablas grandes las corre el desarrollador en SQLHammer; el agente
le pasa el SQL armado. Por MCP solo se consultan las tablas `TMP_ISR_V2_*` (memoria
`consultas-pesadas-firebird`).

## 1. Preparación

- [x] 1.1 Extraer el fuente vigente de `PROC_CONSULTA_ISR_TEPIC` en tepic-prod (`RDB$PROCEDURES.RDB$PROCEDURE_SOURCE` y `RDB$PROCEDURE_PARAMETERS`, por `firebird-clientes`; no sirve `extract_ddl` de `jk3-TEPIC`, que apunta a dev) y guardarlo como `CREATE OR ALTER PROCEDURE` completo con `SET TERM` en `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/20261123-01-proc-consulta-isr-tepic-cfdi-articulo-rollback.sql`. Verificación: el archivo existe y declara los 2 parámetros de entrada y las mismas columnas de salida que `aplicados/20261121-04-proc-consulta-isr-tepic.sql`.
- [x] 1.2 Comparar el cuerpo del rollback contra `aplicados/20261121-04-proc-consulta-isr-tepic.sql`. Si difieren, parar y regenerar `aplicados/20261123-01-proc-consulta-isr-tepic-cfdi-articulo.sql` sobre la versión vigente, con el mismo cambio m. Verificación: diff vacío del cuerpo (fuera de espacios), o script regenerado y su diff contra el rollback limitado al encabezado, la descripción y la línea del cambio m.
- [x] 1.3 Línea de base antes de aplicar. El desarrollador corre en SQLHammer `COUNT(*)` y `SUM` de las 16 columnas de importe más `NETO` y `EXENTO` de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`, con la consulta que le pasa el agente. Verificación: resultado anotado en la tarea o en la conversación (21.363 filas).

## 2. SP y validación

- [x] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/aplicados/20261123-01-proc-consulta-isr-tepic-cfdi-articulo.sql` (1 sentencia). Verificación: `RDB$PROCEDURES` muestra `PROC_CONSULTA_ISR_TEPIC` con `RDB$VALID_BLR` = 1 y su fuente contiene `cambio m`.
- [x] 2.2 El desarrollador agrega `TMP_ISR_V2_JK.CFDI_SP_NUEVO` y la llena con un `MERGE` desde `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` por `COD_CONTRATO`. El agente deja el script en `workspace/ISR/carga-v2/05-cfdi-sp-nuevo.sql`, con un control al final. Verificación: el control da 21.363 filas con `CFDI_SP_NUEVO`.
- [x] 2.3 Validar por MCP sobre las `TMP_`. Verificación: `CFDI_SP_NUEVO = CFDI_ART` en las 20.548 filas con `CFDI_ART`. En las 815 de ATAU-5000, `CFDI_SP_NUEVO` es el folio del renglón ATAU-4820 del Excel del mismo `MOVID`. En total, las 21.363 filas tienen un renglón de `TMP_ISR_V2_EXCEL` (`EXCLUIR` = 0) con el mismo `MOVID` y folio, y no queda ningún `CFDI_SP_NUEVO` NULL.
- [x] 2.4 Repetir la consulta de 1.3 con el SP corregido (la corre el desarrollador). Verificación: 21.363 filas y cada suma difiere en menos de 0,01 de la línea de base.

## 3. Documentación

- [x] 3.1 Escribir `docs/explorations/isr-intelsis-v2-depurado-cfdi.md` con:
  - el diff entre las versiones del Excel (−14 filas duplicadas, sin otros cambios en los datos de 2025, columnas nuevas);
  - las 5 filas excluidas y por qué (CEN6267 CXC y las 4 de $1);
  - el resultado del cruce de CFDI antes y después del cambio m.

  Verificación: el documento tiene esas tres secciones con las cantidades de 2.3.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas del grupo 2. Verificación: `git status` no muestra cambios fuera de `openspec/changes/apt-tarea-6904-isr-cfdi-por-articulo/`, `db-scripts/PROC_CONSULTA_ISR_TEPIC/` y `docs/explorations/`.
- [x] 4.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/12/2025 y corte 31/12/2024, y confirma que carga. Verificación: el contrato MA5060 muestra el folio 2953CEF7-… en el ATAU-4600 y A64F61BC-… en el SERV-0007, como en el Excel. Requiere confirmación del desarrollador, con captura o una descripción de lo visto.

## 5. Limpieza

- [x] 5.1 Borrado de `TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK` transferido (2026-11-23, a pedido del desarrollador) a la limpieza de diciembre: quedan como las sentencias 20 y 21 de `openspec/changes/archive/2026-11-23-apt-isr-intelsis-cruce-importes/sql-prod/99-tmp-drop.sql` (task 6.1 de `apt-proc-consulta-isr-tepic`). Verificación: el script termina con los dos `DROP TABLE` y su encabezado dice 21 sentencias.

## 6. Cambio n: los 4 contratos de contado de $1 (agregado 2026-11-23)

El desarrollador aclaró que MA8796, MA8824, BR4273 y BR4737 son ventas de dos productos, cada uno con su folio e importe. Los productos de $1 existen en JK como contratos de contado sin crédito (129644, 129819, 134083 y 137194), y el SP los deja afuera porque solo informa contratos con crédito.

- [x] 6.1 Respaldo de la versión vigente (con el cambio m) en `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/20261123-02-proc-consulta-isr-tepic-contado-1-rollback.sql`, generado desde `aplicados/20261123-01-...`. Verificación: el largo del cuerpo (25.546) es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod.
- [x] 6.2 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/aplicados/20261123-02-proc-consulta-isr-tepic-contado-1.sql` (1 sentencia, cambio n). Verificación: `RDB$VALID_BLR` = 1 y el fuente contiene `cambio n`.
- [x] 6.3 El desarrollador corre en SQLHammer la consulta de la línea de base y la consulta de los 4 contratos que le pasa el agente. Verificación:
  - La línea de base da 21.367 filas.
  - Cada suma difiere de `linea-base-1.3.txt` solo por lo que aportan los 4 contratos.
  - Los 4 contratos salen con el folio y el artículo del renglón del Excel, total 1 (0,996 en el Excel para los ATAU-4820) y `SALDO_TOTAL` 0.
- [x] 6.4 Actualizar `docs/explorations/isr-intelsis-v2-depurado-cfdi.md` (sección 2 y pendientes): las 4 filas de $1 dejan de ser diferencia. Verificación: el documento muestra que solo queda CEN6267.

## Workflow follow-up

- Archivar antes `apt-proc-consulta-isr-tepic` (dueño de la capability `proc_consulta_isr_tepic/consulta-isr`, con la task 6.1 pendiente) y después este change.
- Avisar a Intelisis y Contabilidad que falta quitar la copia CXC de CEN6267.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones al terminar la excepción de tepic-prod (≈ 2026-12-01).
