## Context

`PRV_LEER_LINEAS_CARTOLA(P_COD_FORMATO, P_TEXTO)` (db-scripts/ImportarCartola/aplicados/20261119-01)
lee la cartola línea por línea, celda por celda, y lo usan `PROC_IMPORT_CARTOLA` y
`PROC_LIST_VISTA_PREVIA_CARTOLA`. En la celda de tipo `Fecha` hace `PROC_LIMPIAR_NUMERO` (acepta 100
caracteres) y después `PROC_FECHA_STR_TO_DATE`, cuyo parámetro `FECHA_STR` es `VARCHAR(10)`: una celda
que, ya limpia, supera 10 caracteres (fecha con hora, fila de pie con números) produce "string right
truncation expected length 10, actual 21". Hoy solo se omiten las líneas con la fecha vacía
(`SIN_FECHA`); el resto de las celdas de una línea de pie (`CAST(... AS NUMERIC)`) también puede romper.

Restricciones del repo: Firebird 3 sin `WHEN ... DO` (no se capturan excepciones), identificadores de
hasta 31 caracteres, `PRV_` para privados, scripts ISO-8859-1 en `db-scripts/`.

## Goals / Non-Goals

**Goals:** que un pie de extracto o una fecha con hora no rompan la vista previa ni la importación; que
un dato malo en medio del detalle dé un mensaje claro y no un error de longitud; sin configuración
nueva en el formato.

**Non-Goals:** campo "líneas finales a saltar" en el formato (no hace falta con la lectura
automática; se retoma si aparece un caso); reconocer el pie en formatos sin columna de fecha;
validar fechas imposibles (31/02): siguen fallando en `PROC_FECHA_STR_TO_DATE` como hasta ahora.

## Decisions

**D1 — Pie = lo que viene después de la última fecha válida.** Es la regla más simple que no requiere
configurar y que no pierde movimientos: una línea de datos real siempre tiene fecha, y un pie nunca
tiene una fecha válida después. *Alternativa*: campo "líneas finales a saltar" en el formato → depende de
que el banco no cambie la cantidad de líneas al pie, suma columna de tabla, control, validación, guía,
analizador y despliegue.

**D2 — Helper privado `PRV_VALIDAR_FECHA_LINEA`.** Recibe la línea ya recortada, el separador de
columnas, el delimitador de cadena, el número de la columna `FECHA` y el separador de fecha del
formato; devuelve `CELDA` (texto de la celda, hasta 100), `FECHA_TEXTO` (hasta 10) y `VALIDA`. Lo usan
la pasada previa y la pasada normal, para no duplicar la extracción de la celda. Valida sin
`SIMILAR TO` con separador dinámico: el texto antes del primer espacio, sin el separador, debe ser solo
dígitos (4 a 8) y la diferencia de largo con el original debe ser exactamente 2 separadores (o 6 a 8
dígitos si el formato no tiene separador); total hasta 10 caracteres. Es un filtro previo, no una
conversión completa.

**D3 — Dos pasadas en `PRV_LEER_LINEAS_CARTOLA`.** Pasada previa (solo con columna `FECHA`): recorre las
líneas de datos (mismas reglas de líneas vacías y de encabezado que la pasada normal) y guarda el
`NRO_LINEA` de la última con fecha válida. Pasada normal: después de recortar la línea, valida la fecha;
inválida y `NRO_LINEA` mayor que la última válida → `SIN_FECHA = 1`, `SUSPEND`, `CONTINUE` **antes**
de leer las demás celdas; inválida, no vacía y anterior a la última válida → excepción
`EX_CARTOLA_FECHA_INVALIDA` con número de línea y valor; vacía → como hoy (`SIN_FECHA`). Sin ninguna
fecha válida, todas las líneas quedan como sin fecha y la vista previa muestra su mensaje existente
("ninguna línea del archivo tiene fecha").

**D4 — Fecha con hora.** En la rama de tipo `Fecha` se corta la celda en el primer espacio y se limita
a 100 caracteres antes de `PROC_LIMPIAR_NUMERO`. Un guard final lanza la misma excepción si, ya
limpia, supera 10 caracteres (cubre columnas de fecha que no son `FECHA`).

**D5 — Excepción propia.** Firebird no permite capturar errores; un `RAISE` con mensaje propio es la
vía para el error claro. `CREATE OR ALTER EXCEPTION EX_CARTOLA_FECHA_INVALIDA` con mensaje base y el
detalle en el texto de `EXCEPTION ... 'texto'`. La pantalla ya muestra el error de la lectura como
"No se pudo leer el archivo con este formato: ...".

## Risks / Trade-offs

- [Una fecha mal escrita en la **última** línea de datos se ignora como pie] → el aviso de líneas
  ignoradas (`LINEAS_SIN_FECHA`) en la vista previa y el mensaje final la hacen visible.
- [Un pie con una fecha válida (p. ej. "Saldo al 30/11/2021") se tomaría como dato] → queda como límite
  documentado; ahí corresponde el campo explícito de líneas finales (otro change).
- [Costo de la pasada previa] → recorre el archivo dos veces; el archivo máximo es 4 MB y solo extrae
  una celda por línea.
- [Formato sin columna de fecha] → sin cambios; documentado en el tutorial.

## Migration Plan

1. Respaldo del DDL vigente de `PRV_LEER_LINEAS_CARTOLA` en `rollback/`.
2. Scripts 05 (excepción), 06 (helper) y 07 (lector) con confirmación del grupo (`jkmate-apply`).
3. Pruebas por `PROC_LIST_VISTA_PREVIA_CARTOLA` con texto de prueba; regresión con los formatos de
   prueba existentes.
4. FUTURO testing: se reemplaza el paso 01 de `docs/despliegues/futuro64-test/ImportarCartola.sql`.
Rollback: restaurar el lector desde `rollback/` y `DROP PROCEDURE PRV_VALIDAR_FECHA_LINEA` y
`DROP EXCEPTION EX_CARTOLA_FECHA_INVALIDA` (en ese orden, después de restaurar el lector).
