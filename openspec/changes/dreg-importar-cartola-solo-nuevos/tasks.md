## 0. Alcance

Base (`PROC_LIST_VISTA_PREVIA_CARTOLA`, `PROC_IMPORT_CARTOLA`) y JS del formulario `abm/ImportarCartola`
(1111210215, eventos existentes). Los scripts van en `db-scripts/ImportarCartola/` (ISO-8859-1). Se archiva
**después** de `dreg-importar-cartola-entendible`, `dreg-importar-cartola-excel`,
`dreg-importar-cartola-lineas-al-pie` y `dreg-importar-cartola-entidades-html`.

## 1. Base de datos

- [x] 1.1 Extraer el DDL vigente de `PROC_LIST_VISTA_PREVIA_CARTOLA` (`RDB$PROCEDURE_SOURCE` o `extract_ddl`),
  con `SET TERM`, a `db-scripts/ImportarCartola/rollback/10-PROC_LIST_VISTA_PREVIA_CARTOLA-rollback.sql`.
  Verificar 1 sentencia con `partir-sql.ps1` y que el largo del fuente coincida con
  `aplicados/20261119-03-PROC_LIST_VISTA_PREVIA_CARTOLA.sql`.
- [x] 1.2 Aplicar `db-scripts/ImportarCartola/pendientes/10-PROC_LIST_VISTA_PREVIA_CARTOLA.sql`.
- [x] 1.3 Extraer el DDL vigente de `PROC_IMPORT_CARTOLA` a
  `db-scripts/ImportarCartola/rollback/11-PROC_IMPORT_CARTOLA-rollback.sql` y verificarlo igual que 1.1
  (contra `aplicados/20261120-04-PROC_IMPORT_CARTOLA.sql`).
- [x] 1.4 Aplicar `db-scripts/ImportarCartola/pendientes/11-PROC_IMPORT_CARTOLA.sql`.
- [ ] 1.5 Verificar (hecho sin grabar: vista previa y una importación que no escribe, formato 14, período 724; falta la importación que sí agrega filas, a probar en pantalla):
  - período sin cartola → importa todo, `LINEAS_YA_IMPORTADAS = 0`;
  - mismo texto otra vez → `LINEAS = 0`, `LINEAS_YA_IMPORTADAS = N`, sin duplicados;
  - texto con 2 líneas más → agrega solo 2;
  - dos líneas idénticas en el archivo con una en el período → agrega 1;
  - filas del período fuera del archivo (dentro del rango) → `EXISTENTES_AUSENTES` correcto y sin borrar;
  - período con una fila conciliada → importa sin error y la conciliada sigue;
  - período cerrado → `RESULTADO = 0`;
  - regresión: `&amp;`, fecha con hora, pie del archivo.

## 2. Formulario `abm/ImportarCartola`

- [x] 2.1 En `FORM_SCRIPTS.js` (evento existente, editable): `mostrarResumenCartola` informa "N nuevas, M ya
  importadas" y las ausentes (`EXISTENTES_AUSENTES`); `consultarVistaPrevia` ignora la fila de resumen sin
  `NRO_LINEA` al llenar la grilla; `grabarImportacionCartola` suma "M ya estaban" al mensaje final y avisa si no
  hubo nada nuevo. Escribir el código completo y releerlo en frío contra el original.
- [x] 2.2 Verificar sin compilar estructura (solo JS de evento existente): relectura del `.js` y prueba en
  pantalla en la tarea 4.2.

## 3. Despliegue y documentación

- [ ] 3.1 Script de despliegue único `docs/despliegues/ImportarCartola-solo-nuevos.sql` (UTF-8, acentos reales):
  paso 0 de verificación, respaldo, los dos `CREATE OR ALTER`, verificación y reversión; y actualizar los pasos
  de `docs/despliegues/futuro64-test/ImportarCartola.sql`.
- [ ] 3.2 `tutorial-conciliacion-bancaria.md` (§4.1: reimportar agrega lo nuevo) y
  `auditoria-conciliacion-bancaria.md` (hallazgo nuevo; relación con F-17).

## 4. Pruebas

- [ ] 4.1 **Testing automatizado (Playwright):** `abm/ImportarCartola` ya está en `playwright/formularios.json`
  (smoke genérico); toolchain no instalada, queda pendiente.
- [ ] 4.2 **Verificación manual** (confirmación del desarrollador): importar `FORMATO CORREGIDO.xlsx` en un
  período, volver a importarlo y ver "0 nuevas"; con un archivo con movimientos agregados, ver que entran solo
  los nuevos y que la vista previa avisa las ya importadas.
