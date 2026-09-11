## Context

Ver `proposal.md` (Why) para la motivación. Resumen técnico necesario para entender la decisión:

`PROC_GET_VALORES_VARIABLE` alimenta `FRAMEFORMGEN_llenarFormulario` (evento
`1000010306-FORM_SCRIPTS.js`) desde `cargarVariables()` (`100385004-FORM_SCRIPTS.js`). Esa misma
función JS también la alimenta un segundo call-site, `Get_Resp_Form_Ser_Sep` →
`PROC_GET_RESP_FORM_HIST_SERVSEP`, que lee las respuestas ya guardadas del checklist desde
`HIST_FORM_TEMAS_ITEMS_TEMAS` (keyed por `COD_ITEM_TEMA`, sin ningún concepto de variable) vía
`INNER JOIN` — si un item nunca fue contestado, no aparece en su resultado. Ese segundo camino ya
funciona bien hoy y no tiene columna `COD_VARIABLE`.

`PROC_GET_VALORES_VARIABLE` resuelve `VALOR_CHAR`/`VALOR_NUM`/etc. con `LEFT JOIN VARIABLES` /
`LEFT JOIN VARIABLES_FORMATOS`, y usa `COALESCE(..., '')` / `COALESCE(..., 0)` para todas las
columnas `VALOR_*` — nunca devuelve `NULL`. Confirmado contra `METODOS_WEBSERVICES` /
`PROC_SIST_METODOS_WEBSERVICES`: el webservice que envuelve este SP está linkeado exclusivamente a
`100385004-formulario_servicio_sepelios`, no hay otro consumidor.

## Goals / Non-Goals

**Goals:**
- Que un item sin variable asociada conserve su valor por defecto al cargar el checklist, para
  cualquier TIPO.
- Que el fix no dependa de que el JS distinga "vacío por falta de variable" de "vacío porque la
  variable todavía no tiene valor" — ambigüedad que hoy no se puede resolver con los datos que
  llegan al cliente.

**Non-Goals:**
- No se busca cambiar cómo se resuelven variables con valor ya guardado (sigue igual).
- No se busca tocar el camino de respuestas ya guardadas del checklist
  (`Get_Resp_Form_Ser_Sep`/`PROC_GET_RESP_FORM_HIST_SERVSEP`).
- No se busca corregir en este change el bug de precedencia de operadores (`||`/`&&`) que existe en
  `FRAMEFORMGEN_llenarFormulario` para los tipos `Memo`/`Caracter`/`Numérico`/`Entero` — queda sin
  efecto práctico porque, con este fix, el SP nunca vuelve a mandar una fila "ambigua" para esos
  tipos cuando no hay variable.

## Decisions

**Decisión: filtrar en el SP (`WHERE IT.COD_VARIABLE IS NOT NULL`), no tocar el JS.**

Alternativa considerada y descartada: agregar una condición sobre `COD_VARIABLE` (o un flag nuevo)
dentro de `FRAMEFORMGEN_llenarFormulario`, la función JS compartida que pinta los valores. Se
descartó porque esa función también la alimenta `Get_Resp_Form_Ser_Sep` (respuestas ya guardadas),
cuyo SP (`PROC_GET_RESP_FORM_HIST_SERVSEP`) no tiene columna `COD_VARIABLE` — llegaría `undefined`,
y `undefined != null` es `false` en JS, así que cualquier condición sobre esa columna dentro de la
función compartida hubiera bloqueado la carga de TODAS las respuestas ya guardadas del checklist.
Eso es una regresión mucho peor que el bug original.

Filtrando en el `WHERE` del SP en cambio: `PROC_GET_VALORES_VARIABLE` deja de devolver fila para
items sin variable, así que ni siquiera llegan al call-site de `cargarVariables()` — el control
simplemente no se toca ahí, y conserva lo que dejó `FRAMEFORMGEN_crearFormulario`. Cero cambios de
JS, cero riesgo para el otro call-site (que ni usa este SP).

**Decisión: alcance ampliado a todos los TIPO, no solo Caracter/`VALOR_CHAR`.**

El ticket 74327 y la tarea 5884 hablan puntualmente de `VALOR_CHAR`, pero la causa raíz
(`LEFT JOIN` + `COALESCE` a vacío en vez de `NULL`) es la misma para `VALOR_NUM`, `VALOR_BOOLEAN` y
`VALOR_FECHA`. Filtrar por `WHERE` resuelve los cinco tipos con un solo cambio, sin costo adicional
de implementación ni de riesgo — decisión confirmada explícitamente con el desarrollador en vez de
abrir una tarea aparte para el resto de los tipos.

**Por qué el `LEFT JOIN` estaba así:** el único uso real de `LEFT JOIN VARIABLES` en el SP es
`COALESCE(V.TIPO_DATO, it.TIPO)` — devolver un `TIPO` aunque no haya variable. Ese fallback de
`TIPO` no requiere que la fila exista cuando no hay variable; agregar el filtro al `WHERE` no le
quita ninguna función real al `LEFT JOIN` porque, con el filtro, esas filas ya no se generan.

## Risks / Trade-offs

- [Riesgo] El único consumidor confirmado del webservice es `100385004`, pero esa verificación es
  contra el estado actual de `PROC_SIST_METODOS_WEBSERVICES` — si en el futuro se linkea a otro
  formulario que sí dependiera de recibir fila para items sin variable, este cambio le afectaría. →
  Mitigación: no aplica una mitigación de código; queda documentado acá como supuesto explícito del
  fix, verificable de nuevo con la misma consulta si se sospecha una regresión en otro formulario.
- [Riesgo] Cambiar el contrato de cuántas filas devuelve el SP (menos filas que antes) podría
  sorprender a cualquier código futuro que asuma "una fila por cada item del formulario". → 
  Mitigación: se documenta explícitamente en la spec (`formulario_servicio_sepelios/valor-defecto-items-sin-variable`)
  que el SP omite items sin variable a propósito.

## Migration Plan

- Script `CREATE OR ALTER PROCEDURE PROC_GET_VALORES_VARIABLE` en
  `db-scripts/formulario_servicio_sepelios/pendientes/`, aplicado tras confirmación explícita del
  desarrollador (regla de seguridad de datos del repo).
- Sin pasos de rollback especiales: `CREATE OR ALTER` es reversible con el DDL original (documentado
  en `proposal.md`/este `design.md`) si hiciera falta revertir.
- Sin migración de datos — no cambia ningún esquema de tabla, solo la lógica de un SP de lectura.
