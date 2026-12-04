# Tasks

Sin formulario que tocar: el cambio es solo de base (lector de cartola). Scripts en
`db-scripts/ImportarCartola/` (ISO-8859-1). Se archiva **después** de `dreg-importar-cartola-entendible`
y `dreg-importar-cartola-excel` (la spec que modifica nace en este último).

## 1. Base de datos

- [x] 1.1 Extraer el DDL vigente de `PRV_LEER_LINEAS_CARTOLA` (`RDB$PROCEDURE_SOURCE` + parámetros por
  `firebird-desarrollo`, o `extract_ddl`), con `SET TERM`, a
  `db-scripts/ImportarCartola/rollback/07-PRV_LEER_LINEAS_CARTOLA-rollback.sql`. Verificar 1 sentencia
  con `partir-sql.ps1` y que coincida con `aplicados/20261119-01-PRV_LEER_LINEAS_CARTOLA.sql`.
- [x] 1.2 Aplicar `db-scripts/ImportarCartola/pendientes/05-EX_CARTOLA_FECHA_INVALIDA.sql`. Verificar la
  excepción en `RDB$EXCEPTIONS`.
- [x] 1.3 Aplicar `pendientes/06-PRV_VALIDAR_FECHA_LINEA.sql` (mismo grupo de confirmación que 1.2 y
  1.4). Verificar con `SELECT * FROM PRV_VALIDAR_FECHA_LINEA('02/11/2026 00:00:00;x', ';', '"', 1, '/')`
  (`VALIDA = 1`, `FECHA_TEXTO = 02/11/2026`) y con `'Total de movimientos:;1500'` (`VALIDA = 0`,
  `CELDA` con el texto).
- [x] 1.4 Aplicar `pendientes/07-PRV_LEER_LINEAS_CARTOLA.sql`.
- [x] 1.5 Verificar el lector por `PROC_LIST_VISTA_PREVIA_CARTOLA(<formato>, <texto>)` con un formato
  de prueba existente (columna `FECHA` con separador `/`, formato `DMA`), sin grabar nada:
  - 3 líneas de datos + 2 de pie ("Total de movimientos:" en la fecha y "Total" en un importe; y una
    fila con solo importes) → 3 movimientos y `LINEAS_SIN_FECHA = 2`, totales sin el pie;
  - fecha con hora ("02/11/2026 00:00:00") → se lee la fecha;
  - fecha inválida en medio ("xx/yy" con fechas válidas después) → error "Línea N: la fecha ... no
    tiene el formato del archivo", sin grabar;
  - celda de fecha vacía en medio → se ignora, sin error;
  - sin ninguna fecha válida → el mensaje existente "ninguna línea del archivo tiene fecha";
  - regresión: el texto de prueba de los formatos de Sudameris/Libro Continental da los mismos totales
    que antes; un formato sin columna `FECHA` lee todas las líneas.
  Dejar documentados los números.

## 2. Despliegue y documentación

- [x] 2.1 `docs/despliegues/futuro64-test/ImportarCartola.sql`: reemplazar el paso 01
  (`PRV_LEER_LINEAS_CARTOLA`) por la versión nueva y agregar antes la excepción y
  `PRV_VALIDAR_FECHA_LINEA` (mismo texto que los scripts 05 a 07, en UTF-8 con acentos reales y
  `COMMIT` por paso); actualizar el encabezado, la verificación previa (el lector actual de testing es
  lo que se reemplaza: respaldarlo) y la reversión.
- [x] 2.2 `tutorial-conciliacion-bancaria.md`: §4.1 (lo posterior a la última fecha se ignora y se
  informa; una fecha inválida en el medio se informa con su línea; una fecha con hora se lee como
  fecha), §2.1/§2.10 (los totales o notas al pie ya no hace falta quitarlos; límite: formato sin
  columna de fecha). `auditoria-conciliacion-bancaria.md`: hallazgo F-22 con su estado.

## 3. Testing

- [ ] 3.1 **Testing automatizado (Playwright):** `abm/ImportarCartola` (1111210215) ya figura en
  `playwright/formularios.json`: lo cubre el smoke genérico. No hay cambio de pantalla; correr
  `npm test -- -g "ImportarCartola"` desde el toolchain de Playwright (ver `playwright/README.md`;
  nunca `npm install` sobre `Z:`). Si el toolchain no está instalado, dejarlo indicado.
- [x] 3.2 **Verificación manual** (confirmación del desarrollador): en Importar Cartola, vista previa e
  importación con el Excel que falló: sin error, con el aviso de líneas sin fecha ignoradas, y con un
  Excel con la fecha con hora.

## Workflow follow-up

- Despliegue en FUTURO testing con el `.sql` actualizado (lo corre el desarrollador en SQLHammer).
- Si aparece un caso con pie que tiene fecha válida o un formato sin columna de fecha: change aparte
  con el campo "líneas finales a saltar" en `abm/formatos_cartolas_bancos`.
- Archivar después de los dos changes de Importar Cartola.
