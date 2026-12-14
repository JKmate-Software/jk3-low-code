## Context

`PROC_IMPORT_CARTOLA` borra `SEMI_CARTOLAS_BANCOS`/`CARTOLAS_BANCOS` del período y vuelve a grabar todo, y se
niega si hay movimientos conciliados. El banco actualiza el mismo extracto día a día; el usuario quiere subirlo
de nuevo y que entren solo los movimientos nuevos. El extracto no trae un identificador único por movimiento
confiable en todos los formatos (`COD_MOVIMIENTO_BANCO` a veces viene vacío o repetido).

## Goals / Non-Goals

**Goals:** completar la cartola del período sin duplicar ni tocar lo ya importado ni conciliado; avisar qué entra,
qué ya estaba y qué falta en el archivo.
**Non-Goals:** reemplazar o borrar una cartola (acción explícita aparte), corregir líneas que el banco cambió,
guardar huella o nombre del archivo, validar que la cuenta del archivo sea la del período (F-17).

## Decisions

**D1 — Modo automático, sin control nuevo.** Si el período tiene alguna fila en `CARTOLAS_BANCOS`, agrega; si no,
importa todo. Es lo que se pidió (decisión del desarrollador); un tilde "solo nuevos" se descartó.

**D2 — Clave de comparación** = `FECHA`, `DEBE`, `HABER`, `CONCEPTO`, `COD_MOVIMIENTO_BANCO` (nulos iguales entre
sí, importes con 0 por nulo). No incluye `SALDO` ni `GLOSA`. Con repeticiones, se numeran las líneas del archivo
por clave (`ROW_NUMBER() OVER (PARTITION BY clave ORDER BY NRO_LINEA)`) y una línea ya está importada si el
período tiene al menos tantas filas con esa clave como su número: el período con 1 y el archivo con 2 agrega 1.

**D3 — Lo que graba la misma importación no cuenta.** En `PROC_IMPORT_CARTOLA` el conteo de existentes se acota con
`NRO_CARTOLA <> V_COD_CARTOLA_IMPORTADA`, porque el cursor lee mientras se inserta y una línea recién grabada
haría pasar por "ya importada" a una repetida legítima.

**D4 — Sin helper compartido.** La numeración por clave se escribe en cada SP (import y vista previa): un SP
auxiliar unido por `NRO_LINEA` haría correr el lector una vez por fila (procedimiento seleccionable dentro de un
join). El `ROW_NUMBER` fuerza a leer el archivo una sola vez.

**D5 — Ausentes solo informativo.** `EXISTENTES_AUSENTES` = filas del período con fecha entre la mínima y la
máxima del archivo, menos las que coinciden. No se borra nada: una línea corregida por el banco entra como nueva
y la vieja queda (aviso de ausente), a resolver a mano.

**D6 — Período cerrado sigue bloqueando; conciliado ya no.** Al no borrar, lo conciliado queda intacto, así que la
restricción deja de tener sentido.

**D7 — Salidas nuevas siempre al final** de `RETURNS`, para no romper el webservice ni el JS existente.

## Risks / Trade-offs

- [No se puede reemplazar una cartola mal cargada] → fuera de alcance; el borrado explícito se propone aparte.
  Mientras tanto, se borra a mano en la base o se usa otro período.
- [Dos movimientos distintos con la misma clave que el banco no distingue] → se cuentan por cantidad; no se pierde
  ninguno.
- [Línea con concepto editado por el banco] → entra como nueva y la vieja se informa como ausente.
- [Costo del conteo por línea] → subconsulta por línea sobre el período (indexado por `COD_CONCILIACION_BANCARIA`);
  archivos de hasta 4 MB.

## Migration Plan

Aplicar `10` y `11` en DESARROLLO (con respaldo), actualizar el JS del formulario, probar; en otras bases, el
script único de `docs/despliegues/`. Reversión: ejecutar los respaldos de `rollback/` y restaurar el JS.
