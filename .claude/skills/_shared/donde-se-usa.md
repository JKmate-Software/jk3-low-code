# Impacto con JKMT_DONDE_SE_USA (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-client-validate` y `jkmate-client-quote`.
Para un SP, además de `JKMT_DONDE_SE_USA`, seguí "Consumidores Delphi" (al final).

## Cuándo

Siempre que la solución **modifique** un SP, webservice, browser o reporte que ya existe. Si solo se
crean objetos nuevos, no aplica: no hay consumidores previos.

## Cómo

Con `firebird-desarrollo` (fallback: `query_database` de `jk3-*`; ver `_shared/firebird-mcp.md`),
una llamada por objeto:

```sql
SELECT * FROM JKMT_DONDE_SE_USA(<PROCEDIMIENTO_IN>, <WEBSERVICE_IN>, <REPORTE_IN>, <BROWSER_IN>)
```

Un solo parámetro según el tipo (SP → `PROCEDIMIENTO_IN`, webservice → `WEBSERVICE_IN`, reporte →
`REPORTE_IN`, browser → `BROWSER_IN`) y el resto en `NULL`; no combines varios en la misma llamada.

El resultado (columnas `WEBSERVICE`, `PROCESO`, `NOMBRE_FUNCION`, `CONTROL`, `BROWSER`, `REPORTE`)
lista quién consume el objeto. Para un SP ya expande dos niveles (SP → webservice que lo llama →
formulario que llama a ese webservice).

Es búsqueda de texto (`CONTAINING`) sobre el código guardado, no dependencia estructural: puede traer
falsos positivos con nombres cortos o genéricos y solo ve la última versión de cada evento. Tratalo
como evidencia fuerte, no como verdad absoluta.

## Riesgo por consumidor (lo usa jkmate-propose)

Según el tipo de cambio en el objeto modificado; si combina varios, el más alto:

| Tipo de cambio | Riesgo |
|---|---|
| Agregar o quitar parámetro de entrada | ALTO |
| Quitar campo de resultado (columna de salida) | ALTO |
| Renombrar parámetro o campo de resultado | ALTO |
| Cambiar tipo/dominio de un parámetro o campo existente | ALTO |
| Cambiar solo lógica interna, misma firma | MEDIO |
| Agregar campo de resultado | BAJO |

## Consumidores Delphi (solo SPs)

`JKMT_DONDE_SE_USA` no ve el sistema Delphi. Cuando el objeto modificado es un **SP**, revisá
también la copia local del código Delphi (sync e índice: `tools/delphi-sync/README.md`):

1. Leé `DELPHI_SRC_PATH` de `.env` (raíz del repo).
   - Falta o está vacía: el desarrollador no usa código Delphi (p. ej. programadores externos).
     Seguí solo con `JKMT_DONDE_SE_USA` **sin mencionar Delphi** en ningún lado.
   - Definida, pero no existe `<DELPHI_SRC_PATH>\_indice\sp-usos.json`: avisá en una línea ("No pude
     revisar consumidores Delphi: falta el índice en `<DELPHI_SRC_PATH>`; corré
     `tools\delphi-sync\sync-delphi.ps1`") y seguí solo con `JKMT_DONDE_SE_USA`.
2. Buscá el SP (en mayúsculas) como clave de `sp-usos.json`. Cada aparición trae `unidad`, `archivo`
   (relativo a `DELPHI_SRC_PATH`), `formulario`, `componente`, `linea`, `texto` y `proyecto`. Con
   `Grep` sobre el JSON (`"<SP>":`) alcanza; no hace falta leer el archivo entero.
3. **Respaldo por búsqueda directa**: si `fecha` de `_indice\meta.json` tiene más de un día, o el SP
   no figura en `sp-usos.json` (p. ej. se creó en DESARROLLO después del último indexado), confirmá
   con una búsqueda de palabra completa sin distinguir mayúsculas sobre `.pas`/`.dfm`:
   `rg -w -i <SP> "<DELPHI_SRC_PATH>" -g "*.pas" -g "*.dfm" -n` (o `Grep` con `-i` y el patrón
   `\b<SP>\b`). Lo que encuentre se reporta como consumidor Delphi igual que lo del índice, aclarando
   que salió de la búsqueda directa.
4. Reportá cada consumidor Delphi con la **misma tabla de riesgo** de arriba (por unidad/formulario:
   ej. "`abmclientes.pas` / `TFrmClientes`, componente `spGrabar` (riesgo ALTO): llama a `PROC_X`, que
   suma un parámetro de entrada"), con la nota de que **un cambio en un consumidor Delphi implica
   recompilar y redistribuir ese ejecutable**: no se corrige desde JK3.

Limitaciones (decilas si el resultado sale vacío y el cambio es de riesgo ALTO):

- Es búsqueda de texto, como `JKMT_DONDE_SE_USA`: un SP invocado con el nombre armado por
  concatenación (`'PROC_' + sufijo`) no aparece. Ausencia en el índice es evidencia, no prueba.
- Nombres cortos o genéricos pueden dar falsos positivos: mostrá la línea (`texto`) para que el
  desarrollador juzgue.
- Es la versión de la última sincronización con JEDI VCS: no ve cambios sin enviar al VCS.
