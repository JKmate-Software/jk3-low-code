**Tarea JKmate:** #5978 -- Renombrar columna "Traslados" a "Destino Final" en grilla de salidasFuneraria

## Why

El dashboard TV del formulario `abm/salidasFuneraria` (`1125813951-salidasFuneraria`) muestra un
badge "Tipo" por cada salida, tomado literalmente de `TIPO_SALIDA` devuelto por
`PROC_GET_SALIDAS_FUN_DIA`. Ese SP hoy categoriza como `'Traslado'` a **todas** las salidas
retiradas desde sala (sin cremación/inhumación asociada). La tarea 5978 pide, en su redacción
literal, "renombrar una columna de la grilla" -- pero el formulario no tiene grilla tradicional
(es HTML/JS custom) ni existe tal columna para renombrar. Lo que el cliente necesita **por ahora**
es que esas salidas se muestren etiquetadas como "Destino Final" en vez de "Traslado" -- hoy solo
existen dos categorías de salida (retiro desde sala e instalación), y la que hoy se llama
"Traslado" pasa a llamarse "Destino Final". No se introduce todavía ninguna distinción real entre
un destino intermedio y un destino final propiamente dicho -- eso queda pospuesto para una
categorización futura, cuando exista más de un tipo de traslado a discriminar dentro de ese mismo
branch.

## What Changes

- Modificar `PROC_GET_SALIDAS_FUN_DIA` para que, en el branch de salidas retiradas desde sala, el
  valor literal de `TIPO_SALIDA` pase de `'Traslado'` a `'Destino Final'`, sin ninguna condición
  sobre el destino de la salida (todas las filas de ese branch quedan etiquetadas igual, como
  hasta ahora).
- Actualizar el `ORDER BY` del mismo SP para que el `CASE` de agrupamiento compare contra el nuevo
  literal `'Destino Final'` en vez de `'Traslado'`, preservando el mismo criterio de orden que ya
  tiene el listado hoy (ver capability modificada abajo).
- No se modifica `eventos/1125813951-FORM_SCRIPTS.js` ni ningún control del formulario: el badge ya
  muestra el texto de `TIPO_SALIDA` de forma dinámica, y su clase CSS por defecto (internamente
  llamada `sf-badge--traslado`, reusada para cualquier categoría no reconocida explícitamente)
  sigue aplicando sin cambios -- el nombre interno de la clase no necesita coincidir con el texto
  visible.
- No se modifica ningún control de grilla ni ninguna columna -- el formulario no usa un DataGrid
  para este listado.

## Capabilities

### New Capabilities
- `salidas_funeraria/categoria-salida-destino-final`: `PROC_GET_SALIDAS_FUN_DIA` debe devolver
  `'Destino Final'` (en vez de `'Traslado'`) para toda salida retirada desde sala, sin condición.

### Modified Capabilities
- `salidas_funeraria/listado-salidas-dia-agrupado-responsive`: el requirement "Orden agrupado por
  categoría de salida" sigue contemplando dos grupos, pero el que se llamaba `Traslado` pasa a
  llamarse `Destino Final`.

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1125813951-salidasFuneraria` (`abm/salidasFuneraria`).
  - Ningún control ni evento del formulario se modifica -- el badge y su texto ya son dinámicos,
    y no se agrega ninguna clase CSS nueva.
  - No se toca ningún control de grilla/columna -- no aplica ninguna tool
    `*_columna_grilla`.
- **Tools MCP para el cambio estructural**: ninguna -- este change no modifica ningún control,
  evento ni columna de grilla del formulario.
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` (modificación de
  un procedure existente, misma firma de entrada/salida, solo cambia el literal de texto del
  primer branch del `UNION ALL` y el `ORDER BY`). Sin cambios de esquema (no se crea/altera tabla,
  índice, trigger ni generador).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna -- `PROC_GET_SALIDAS_FUN_DIA`
  ya está declarado como webservice dependiente de este formulario.
- **Consumidores del SP modificado** (relevado con
  `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => 'PROC_GET_SALIDAS_FUN_DIA')`): un solo consumidor,
  `abm/salidasFuneraria` / evento `FORM_SCRIPTS` (el mismo formulario de este change). Riesgo
  **MEDIO** (cambia solo lógica interna, misma firma de parámetros y misma firma de columnas de
  resultado) -- no hay otros formularios/webservices/reportes que dependan de este procedure.
