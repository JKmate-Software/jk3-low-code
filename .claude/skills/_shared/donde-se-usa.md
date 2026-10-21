# Impacto con JKMT_DONDE_SE_USA (referencia compartida de los skills jkmate-*)

No es un skill: lo leen `jkmate-explore`, `jkmate-propose`, `jkmate-client-validate` y `jkmate-client-quote`.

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
