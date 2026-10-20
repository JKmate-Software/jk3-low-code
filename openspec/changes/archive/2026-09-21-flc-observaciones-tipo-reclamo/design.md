## Context

Ver `proposal.md` - Why. `PROC_GET_TIPO_CAT_MENSAJE_X_COD` es un SP de solo lectura (dataset simple,
sin el contrato `RESULTADO`/`MENSAJE_ERROR` — no aplica, ese contrato es para SPs de alta/baja/
modificación invocados directamente por la app; este es un `FOR SELECT ... SUSPEND` de consulta),
invocado directo por el webservice `getTipoCategoriaFormReclamos` (`DATASET_SQL`). Hoy selecciona
`COD_TIPO_CATEGORIA_MENSAJE`, `DESCRIPCION` e `ICONO` de `TIPOS_CATEGORIAS_MENSAJES`, agrupando por
esas tres columnas tras el join con `CAT_MENSAJE`/`CAT_MENSAJE_ORIGENES_MENSAJES`.

## Goals / Non-Goals

**Goals:**
- Que `OBSERVACIONES` viaje del SP al JS con su valor real (texto u `null`), no que quede ausente del
  resultset.
- Que el JS de `crearListadoTiposReclamos` maneje ese valor con el mismo resguardo que ya usan
  `crearListadoCategoriasReclamos`/`crearListadoSubCategoriasReclamos` para su propio `OBSERVACIONES`
  local.

**Non-Goals:**
- No se carga ningún valor de `OBSERVACIONES` en `TIPOS_CATEGORIAS_MENSAJES` — los 3 tipos existentes
  quedan con `null` tal cual están; cargar contenido real es una tarea de datos/negocio, no de este
  change.
- No se toca el `ICONO` ni la lógica de `obtenerCategorias`/el resto del árbol de categorías —
  `crearListadoCategoriasReclamos`/`crearListadoSubCategoriasReclamos` ya resuelven este mismo patrón
  correctamente hoy, no requieren cambios.
- No se cambia la firma de entrada de `PROC_GET_TIPO_CAT_MENSAJE_X_COD` ni la del webservice
  `getTipoCategoriaFormReclamos` — solo se agrega una columna de salida.

## Decisions

### 1. Agregar `OBSERVACIONES` al `SELECT`/`GROUP BY`/`INTO` de `PROC_GET_TIPO_CAT_MENSAJE_X_COD`, nada más

Se agrega `T.OBSERVACIONES` a las tres partes del `FOR SELECT` (lista de columnas, `GROUP BY`,
variables de salida vía `INTO`), sin declarar parámetro de salida adicional en la cabecera del SP más
allá del que ya exige el `SUSPEND` (Firebird infiere los output params de la cláusula `RETURNS`, que
ya debe listar `OBSERVACIONES` si el SP la declara — el script de `ALTER PROCEDURE` reescribe la
cabecera completa, como exige Firebird para todo `ALTER PROCEDURE`).

**Alternativa descartada**: crear un SP nuevo (`PROC_GET_TIPO_CAT_MENSAJE_X_COD_V2` o similar) en vez
de alterar el existente. Se descarta por sobre-ingeniería: `JKMT_DONDE_SE_USA` muestra que este SP
también lo usan `abm/sac` (webservices `Get_Categoria_Mensj_Defecto` y `gtDatosTipoCatMensaje`) y
`abm/cat_mensaje` (mismo `gtDatosTipoCatMensaje`), no solo `ingreso_reclamo` (ver Impact en
`proposal.md`) — pero agregar una columna de salida no es un cambio breaking para ninguno de esos
consumidores, que leen por nombre de campo (`resultados[i].X`) y simplemente ignoran una columna que
no conocen. Duplicar el SP para evitar un riesgo que no existe solo fragmentaría el catálogo sin
necesidad.

### 2. Guard en JS igual al patrón ya usado en las otras dos funciones del árbol

`crearListadoTiposReclamos` pasa a declarar `let obs = resultados[i].OBSERVACIONES || '';` (mismo
nombre corto que ya usan las otras dos funciones para su variable local `OBSERVACIONES`, adaptado
porque acá `OBSERVACIONES` ya es el nombre del campo crudo — se usa `obs` para no sombrear) y a
concatenar `obs` en vez del campo crudo del resultado. `|| ''` cubre tanto `null` (valor real de la
columna) como `undefined` (por si el webservice omite el campo en algún registro), consistente con
que en las otras dos funciones el fallback también es simplemente string vacío, no un placeholder de
texto.

**Alternativa descartada**: mostrar un placeholder tipo "Sin observaciones" cuando está vacío. Se
descarta porque ninguna de las otras dos funciones del mismo asistente lo hace (dejan el espacio
simplemente vacío) — mantener el mismo comportamiento visual en los 3 niveles del árbol.

## Risks / Trade-offs

- [`ALTER PROCEDURE` reescribe la cabecera completa del SP; un error de tipeo en la cláusula
  `RETURNS`/`AS` podría dejar el SP en un estado inválido] → Mitigación: el script en
  `db-scripts/ingreso_reclamo/pendientes/` parte de un `SELECT RDB$PROCEDURE_SOURCE` de la versión
  actual (ya relevado en esta conversación) y solo agrega la columna nueva en los 3 puntos exactos
  (`SELECT`, `GROUP BY`, `INTO`) — cambio mínimo, revisable línea por línea antes de que el
  desarrollador lo ejecute.
- [Si en el futuro se agrega contenido a `OBSERVACIONES` con HTML/caracteres especiales, el JS lo
  concatena con `+` sin escapar, igual que ya hace con `DESCRIPCION`/`CATEGORIA` en las tres
  funciones] → Mitigación: no es un riesgo nuevo introducido por este change (es el mismo patrón que
  ya tiene todo el archivo para todos los campos de texto libre), fuera de alcance corregirlo acá.

## Migration Plan

1. Escribir el script `ALTER PROCEDURE` en
   `db-scripts/ingreso_reclamo/pendientes/agregar-observaciones-a-tipo-cat-mensaje.sql`.
2. Mostrárselo al desarrollador y esperar confirmación explícita antes de ejecutarlo.
3. Si el agente puede ejecutar (`query_database`/similar), ejecutar tras confirmación y mover el
   archivo a `db-scripts/ingreso_reclamo/aplicados/` con prefijo `AAAAMMDD-`. Si no, esperar que el
   desarrollador confirme haberlo aplicado él mismo antes de mover el archivo.
4. Editar `eventos/1002011566-FORM_SCRIPTS.js` (edición directa, evento ya existente) para el guard
   de `crearListadoTiposReclamos`.
5. `compilar_y_previsualizar` y verificar `form.html`/comportamiento en preview.
6. Rollback: el `ALTER PROCEDURE` se revierte con otro `ALTER PROCEDURE` que vuelva a la definición
   original (queda documentada en este mismo design.md, sección Decisions/Context); el cambio de JS
   se revierte editando el archivo de vuelta (evento existente, sin tool de estructura de por medio).
