## Why

Importar un extracto cuyo texto trae un `&` falla en la vista previa y en la importación con
`Conversion error from string "0028785610-20287856106" At procedure 'PRV_LEER_LINEAS_CARTOLA' line: 308`.
Caso real: formato 15 (santander), archivo `FORMATO CORREGIDO.xlsx`, 6 conceptos afectados. El banco manda
la `ñ` como `&` ("villafa&e", "espa&on", "Pago de honorarios - &&000...").

El texto llega al procedure con el `&` convertido en `&amp;` (reproducido en DESARROLLO llamando a
`PRV_LEER_LINEAS_CARTOLA(15, ...)` con `&amp;`; con `&` simple lee bien). Con separador `;`, el `;` de la
entidad corta la celda: el resto del concepto cae en la columna siguiente (el importe) y el `CAST` a
numérico falla. No es un problema del formato ni de `LEER_EXCEL_CARTOLA` (que ya decodifica el XML y
reemplaza el separador dentro de los textos).

## What Changes

- `PRV_LEER_LINEAS_CARTOLA` **decodifica las entidades HTML de cada línea** (`&lt;`, `&gt;`, `&quot;`,
  `&#39;`, `&amp;`, esta última al final para no decodificar dos veces) **antes de recortar y separar
  columnas**, tanto en la pasada previa como en la pasada normal. Así el concepto se lee y se graba con su
  `&` original, para Excel y para CSV.
- Sin cambios de firma, de formato, de formularios ni de tablas.
- No se identifica la capa que agrega el `&amp;` (lo más probable es el envío del texto por el webservice);
  el arreglo en el lector es independiente de cuál sea y no depende de tocar el framework.

## Capabilities

### New Capabilities
<!-- Ninguna. -->

### Modified Capabilities
- `ImportarCartola/importacion-cartola-con-formato`: agrega el requisito de textos con entidades HTML.
  Esa spec todavía no está en `openspec/specs/` (la crea `dreg-importar-cartola-excel`, aún sin archivar):
  archivar este change **después** de ese y de `dreg-importar-cartola-lineas-al-pie`.

## Impact

- **Base de datos (DESARROLLO)**: `PRV_LEER_LINEAS_CARTOLA` (modifica; misma firma). Script en
  `db-scripts/ImportarCartola/pendientes/08-PRV_LEER_LINEAS_CARTOLA.sql` (ISO-8859-1), con respaldo del DDL
  vigente en `rollback/` (task 1.1).
- **Consumidores** (dependencias de la base; `JKMT_DONDE_SE_USA` no devuelve filas por ser un SP privado):
  `PROC_IMPORT_CARTOLA` y `PROC_LIST_VISTA_PREVIA_CARTOLA` (riesgo **MEDIO**: cambia solo la lógica interna,
  misma firma), usados por el formulario `abm/ImportarCartola` (1111210215) vía webservice. Sin cambios de
  formulario ni de eventos.
- **Comportamiento**: un texto que contenga literalmente `&amp;`, `&lt;`, etc. se grabaría decodificado
  (`&`, `<`). Es raro en extractos bancarios y es el comportamiento deseado.
- **Despliegue**: para otras bases, ampliar `docs/despliegues/ImportarCartola-lineas-al-pie.sql` o un script
  nuevo equivalente, y el paso 01 de `docs/despliegues/futuro64-test/ImportarCartola.sql`.
- **Documentación**: tutorial (§4.1) y hallazgo F-23 en `auditoria-conciliacion-bancaria.md`.
- **Testing**: `abm/ImportarCartola` ya figura en `playwright/formularios.json` (smoke genérico); sin cambio
  de pantalla. La verificación de datos va por `PRV_LEER_LINEAS_CARTOLA` / `PROC_LIST_VISTA_PREVIA_CARTOLA`
  con texto de prueba.
