# Tasks

Sin formulario que tocar: el cambio es solo de base (lector de cartola). Script en
`db-scripts/ImportarCartola/` (ISO-8859-1). Se archiva **después** de `dreg-importar-cartola-entendible`,
`dreg-importar-cartola-excel` y `dreg-importar-cartola-lineas-al-pie` (la spec que modifica nace en
`dreg-importar-cartola-excel`).

## 1. Base de datos

- [x] 1.1 Extraer el DDL vigente de `PRV_LEER_LINEAS_CARTOLA` (`extract_ddl` de `jk3-DESARROLLO` o
  `RDB$PROCEDURE_SOURCE`), con `SET TERM`, a
  `db-scripts/ImportarCartola/rollback/08-PRV_LEER_LINEAS_CARTOLA-rollback.sql`. Verificar 1 sentencia con
  `partir-sql.ps1` y que coincida con `aplicados/20261204-07-PRV_LEER_LINEAS_CARTOLA.sql` (mismo largo de
  fuente en `RDB$PROCEDURES`).
- [x] 1.2 Aplicar `db-scripts/ImportarCartola/pendientes/08-PRV_LEER_LINEAS_CARTOLA.sql`.
- [x] 1.3 Verificar por `PRV_LEER_LINEAS_CARTOLA` (formato 15, 3 líneas de encabezado + datos), sin grabar
  nada (el filtro de `firebird-desarrollo` puede bloquear `"` y `;` dentro de textos de prueba: no
  esquivarlo, cambiar los datos de prueba):
  - línea con `villafa&amp;e/juan marcelo / 0028785610   - var / 20287856106` → se lee con importe 19500 y
    concepto con `&` (sin error);
  - misma línea con `&` simple → igual resultado;
  - `&amp;&amp;000...` → `&&000...` (varias entidades en la misma línea);
  - línea sin entidades → igual que antes;
  - regresión del change anterior: pie con texto en la fecha y en un importe → `SIN_FECHA = 1`; fecha con
    hora; fecha inválida en medio → `EX_CARTOLA_FECHA_INVALIDA` con la línea.
  Dejar documentados los resultados.

## 2. Despliegue y documentación

- [ ] 2.1 Actualizar el paso 01 de `docs/despliegues/futuro64-test/ImportarCartola.sql` con el lector nuevo
  (mismo texto que el script 08, en UTF-8 con acentos reales) y dejar un script de despliegue para bases con
  el circuito ya implementado (por ejemplo `docs/despliegues/ImportarCartola-entidades-html.sql`: paso 0 de
  verificación, respaldo, un paso con `COMMIT`, verificación y reversión).
- [ ] 2.2 `tutorial-conciliacion-bancaria.md` §4.1 (los textos con `&`, `<`, `>` o comillas se leen bien) y
  `auditoria-conciliacion-bancaria.md`: hallazgo F-23 con su estado.

## 3. Testing

- [ ] 3.1 **Testing automatizado (Playwright):** `abm/ImportarCartola` (1111210215) ya figura en
  `playwright/formularios.json`: lo cubre el smoke genérico. No hay cambio de pantalla; correr
  `npm test -- -g "ImportarCartola"` desde el toolchain de Playwright (ver `playwright/README.md`; nunca
  `npm install` sobre `Z:`). Si el toolchain no está instalado, dejarlo indicado.
- [ ] 3.2 **Verificación manual** (confirmación del desarrollador): en Importar Cartola, vista previa e
  importación con `FORMATO CORREGIDO.xlsx` y el formato 15: sin error, con los 6 conceptos con `&` bien
  leídos y grabados.

## Workflow follow-up

- Despliegue en FUTURO testing y en las bases de clientes con el script actualizado (lo corre el
  desarrollador en SQLHammer).
- Si aparecen otras entidades (`&apos;`, numéricas): ampliar la lista de `REPLACE` en un change aparte.
- Archivar después de los tres changes de Importar Cartola anteriores.
