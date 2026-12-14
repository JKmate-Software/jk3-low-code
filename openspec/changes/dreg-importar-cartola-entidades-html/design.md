## Context

`PRV_LEER_LINEAS_CARTOLA(P_COD_FORMATO, P_TEXTO)` (db-scripts/ImportarCartola/aplicados/20261204-07) separa
cada línea con `SPLIT_STRING_DELIMITADOR` y mapea las celdas por número de columna. Si una celda trae
`&amp;` y el separador del formato es `;`, la entidad parte la celda en dos; las columnas siguientes se
corren y el importe recibe texto, con el error `Conversion error from string "..."` del `CAST`.

Reproducción en DESARROLLO: `PRV_LEER_LINEAS_CARTOLA(15, ...)` con
`...De villafa&amp;e/juan marcelo / 0028785610   - var / 20287856106;19500;...` da el error exacto; con `&`
simple lee bien. El valor del error (`0028785610-20287856106`) es el resto del concepto limpiado por
`PROC_LIMPIAR_NUMERO`, que es lo que cae en la columna del importe.

Restricciones del repo: Firebird 3 sin `WHEN ... DO`, scripts ISO-8859-1 en `db-scripts/`.

## Goals / Non-Goals

**Goals:** que un `&` (o `<`, `>`, `"`, `'`) en el texto de una cartola no corra columnas, para Excel y CSV;
que el concepto se grabe con el carácter original; sin tocar formato, formulario ni tablas.

**Non-Goals:** encontrar y corregir la capa que codifica el texto en el envío (framework del webservice);
decodificar otras entidades (`&apos;`, numéricas distintas de `&#39;`); cambiar `LEER_EXCEL_CARTOLA`.

## Decisions

**D1 — Decodificar en el lector, por línea.** Es el único punto por el que pasan Excel y CSV, la vista
previa y la importación, y no depende de qué capa codifica. *Alternativa*: decodificar en el JS antes de
enviar o en el framework → no se sabe dónde ocurre y cada cambio queda fuera de este repo o de este
formulario.

**D2 — Antes de recortar y separar.** Los conteos de caracteres a quitar (`CANT_IZQUIERDA_EXCLUIR`,
`CANT_DERECHA_EXCLUIR`) los configura el usuario sobre el texto que ve (`&` = 1 carácter), y la entidad
no debe llegar a `SPLIT_STRING_DELIMITADOR`. Se aplica a `V_LINEA_PRE` (pasada previa) y a `V_LINEA`
(pasada normal) justo antes de su `SUBSTRING`.

**D3 — Orden de `REPLACE`.** `&lt;`, `&gt;`, `&quot;`, `&#39;` y por último `&amp;`: así `&amp;lt;` queda
`&lt;` (una decodificación) y no `<`. Ojo: ese resultado contiene un `;` que, con separador `;`, se toma como
separador como cualquier otro `;` sin comillas en el texto; es un caso patológico (texto con una entidad
literal) que no se resuelve acá.

**D4 — Sin captura de errores ni excepciones nuevas.** Es una transformación de texto; no hay caso de
error.

## Risks / Trade-offs

- [Un texto con `&amp;` literal se graba como `&`] → raro en extractos y deseable; documentado.
- [`REPLACE` sobre BLOB por línea, cinco veces, dos pasadas] → archivo máximo de 4 MB y líneas cortas; costo
  despreciable frente a la lectura celda por celda. Se verifica con el archivo real de 540 filas.
- [No se corrige la causa en origen] → queda anotado en la propuesta; si aparecen otras entidades se amplía
  la lista.

## Migration Plan

1. Respaldo del DDL vigente de `PRV_LEER_LINEAS_CARTOLA` en `rollback/` (task 1.1).
2. Script 08 con confirmación del grupo (`jkmate-apply`).
3. Pruebas con texto de prueba por `PRV_LEER_LINEAS_CARTOLA` y regresión con los casos del change anterior
   (pie, fecha con hora, fecha inválida en medio).
4. Bases con el circuito ya desplegado: se corre el script nuevo a mano (lo prepara task 2.1).
Rollback: restaurar el lector desde `rollback/`.
