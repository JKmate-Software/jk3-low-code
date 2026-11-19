## 1. Base de datos

- [x] 1.1 Antes de cualquier cambio, extraer el DDL vivo de `PROC_GET_COMP_PROVEEDORES_FIL` en
  DESARROLLO con `isql -ch <charset> -x` (byte-exacto; extraído con `extract_ddl` de
  `jk3-DESARROLLO`, cuerpo solo ASCII, mismo criterio que el rollback de PROC_INDEXAR_MES) a
  `db-scripts/ver_comprobantes_proveedores/rollback/agregar-nro-documento-soporte-comp-proveedores-rollback.sql`.
  Verificar que el archivo contiene el `CREATE OR ALTER PROCEDURE` completo y que su `RETURNS`
  termina en `COD_PROVEEDOR` (sin `TIENE_PDF`/`TIENE_XML`, ver design.md - Context). Si ya los
  tuviera, el desfase cambió: frenar y revisar el script de 1.2 antes de seguir.
- [x] 1.2 Script `db-scripts/ver_comprobantes_proveedores/pendientes/agregar-nro-documento-soporte-comp-proveedores.sql`
  (`CREATE OR ALTER PROCEDURE PROC_GET_COMP_PROVEEDORES_FIL`: la versión de
  `aplicados/20260915-agregar-tiene-pdf-xml-comp-proveedores.sql` + `NRO_DOCUMENTO_SOPORTE INTEGER`
  al final de `RETURNS`, del `SELECT` dinámico y del `INTO`). Una vez aplicado por `jkmate-apply`,
  verificar con `query_database` sobre `RDB$PROCEDURE_PARAMETERS` que las salidas terminan en
  `TIENE_PDF`, `TIENE_XML`, `NRO_DOCUMENTO_SOPORTE`, y que
  `SELECT FIRST 5 * FROM PROC_GET_COMP_PROVEEDORES_FIL(<cod_usuario>, NULL, NULL, '2026-09-28', '2026-09-28', NULL, NULL, NULL, 1073741850, NULL, NULL)`
  devuelve filas sin error. Hecho: aplicado a mano por el desarrollador el 2026-11-03, registrado
  en `aplicados/20261103-agregar-nro-documento-soporte-comp-proveedores.sql` (respaldo:
  `rollback/20261103-agregar-nro-documento-soporte-comp-proveedores-rollback.sql`); con usuario 44
  devuelve 129247 y 129248 con los cuatro campos nuevos.

## 2. Columna de grilla

- [x] 2.1 Agregar a `GRILLA_COMP_PROV` (control 100203798) del formulario 1002011707 la columna
  `CAMPO` `NRO_DOCUMENTO_SOPORTE`, `TITULO` "Nro. Documento Soporte", INPUT TEXT
  (`COD_TIPO_CONTROL` 1), `RESPONSIVE` `col-md-4`, no editable, no oculta, sin `CLASE` numérica,
  `POSICION` 3, con `agregar_columna_grilla` + `modificar_columna_grilla`. Anotar el ID devuelto
  (`CONTROL_GRID_100203798_<n>`). Hecho: `ORDEN` 12, `CONTROL_GRID_100203798_12`. (Corrección
  respecto de la propuesta: en columnas de grilla `ORDEN` es el identificador interno que usa
  `ordenColumna` y no se toca; la ubicación visual la da solo `POSICION`, según
  `skills/add_column.md` del formulario.)
- [x] 2.2 Si `agregar_columna_grilla` no corrió las siguientes, ajustar `POSICION` con
  `modificar_columna_grilla` (de la última a la primera, por `ordenColumna`): `VER_XML` (10) → 10,
  `VER_PDF` (9) → 9, `COD_COMPROBANTE_PROVEEDOR` (8) → 8, `TOTAL` (6) → 7, `FECHA` (5) → 6,
  `DESCP_TIPO_COMPROBANTE` (4) → 5, `RAZON_SOCIAL` (3) → 4. No tocar ninguna otra propiedad de esas
  columnas.
- [x] 2.3 `compilar_y_previsualizar` del formulario 1002011707 y esperar `exitoso: true`. Después,
  con lectura fresca: en `form.json`, la columna nueva aparece con el ID de 2.1 y las propiedades
  de 2.1, y `POSICION`/`ORDEN` de todas las columnas de `GRILLA_COMP_PROV` coinciden con 2.2 sin
  repetidos. En `form.html`, el encabezado "Nro. Documento Soporte" figura entre "Nro. Comprobante"
  y "Proveedor".

## 3. Testing automatizado (Playwright)

- [x] 3.1 `ver_comprobantes_proveedores` (1002011707) ya está en `playwright/formularios.json`: lo
  cubre el smoke genérico `playwright/specs/_smoke.spec.js` y no hay spec puntual que escribir.
  Correr `npm test -- -g "ver_comprobantes_proveedores"` desde `playwright/` (toolchain según
  `playwright/README.md`, sin `npm install`) y verificar que pasa en verde. Es un smoke: que el
  formulario abra no prueba el contenido de la columna (eso lo cubre la sección 4).

## 4. Verificación manual

- [x] 4.1 Cargar el dato de prueba
  `db-scripts/ver_comprobantes_proveedores/datos-prueba/nro-documento-soporte-escenario.sql`
  (comprobante 129248 con `NRO_DOCUMENTO_SOPORTE` 990001, 129247 sin dato). En el formulario,
  filtrar por proveedor (`COD_PROVEEDOR` 1073741850) y fecha 28/09/2026 con un usuario que tenga
  autorizado el tipo 1073741876. Confirmar, con captura o descripción explícita del desarrollador:
  la fila 129248 muestra `990001` sin separador de miles, la fila 129247 muestra la celda vacía (sin
  `null`/`undefined`), la consola no muestra errores y el orden de columnas es el del spec. Al
  terminar, correr la limpieza del encabezado del dato de prueba. Hecho 2026-11-03 con captura del
  desarrollador: 129248 (`0-0000-00000000`) muestra `990001`, 129247 (`1-0000-00000011`) celda
  vacía, columna entre "Nro. Comprobante" y "Proveedor", `COD_COMPROBANTE_PROVEEDOR` oculta, consola
  sin errores de la grilla.
- [x] 4.2 Con un filtro que traiga comprobantes con y sin PDF/XML, confirmar (captura o descripción
  explícita) que los botones "Ver PDF"/"Ver XML" aparecen solo donde corresponde y que el resto de
  las columnas y los filtros (número, fecha, importe, proveedor, CUIT, talonarios, tipos) dan los
  mismos resultados que antes. Hecho 2026-11-03 con captura del desarrollador: filtro solo por fecha
  25/04/2025 trae los 6 comprobantes que devuelve el SP; "Ver XML" solo en 129175/129177 (MEGA
  OFFICE) y 129176 (DATA MODE), sin botón en los 3 sin adjunto; proveedor + fecha (4.1) también
  filtra bien. En DESARROLLO no hay comprobantes recientes con PDF para probar ese botón. El dato de
  prueba de 4.1 ya se limpió (129248 de nuevo en NULL).
