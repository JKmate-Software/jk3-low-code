**Tarea JKmate:** #6070 -- Verificar parpadeo en rojo de servicios próximos a hora de salida en salidasFuneraria

## Why

El formulario `salidasFuneraria` (`1125813951-salidasFuneraria`) nunca titila en rojo las filas de
tipo `Cierre` próximas a partir, aunque el mecanismo JS/CSS que implementa ese resaltado
(`sfActualizarResaltados` en `eventos/1125813951-FORM_SCRIPTS.js`, animación `sfParpadeoProxima` en
el HTMLBOX de `form.json`) está bien implementado y coincide exactamente con el spec vigente. Se
verificó contra el webservice real (no un mock) que `PROC_GET_SALIDAS_FUN_DIA` devuelve
`TIPO_SALIDA` con padding de espacios fijo (`"Cierre          "`, 16 caracteres) por cómo Firebird
tipa el `UNION ALL` entre los literales `'Cierre'` y `'Sin coordinación'` (este último, de 16
caracteres, fuerza un `CHAR(16)` fijo para toda la columna). La comparación estricta del front-end
(`tipoSalida !== "Cierre"`) nunca matchea contra ese valor con padding, así que la clase que dispara
el parpadeo no se aplica jamás -- para ninguna fila, nunca. El badge visual de la fila sigue
mostrando "Cierre" sin diferencia aparente porque HTML colapsa los espacios en el texto renderizado,
por lo que el bug pasó desapercibido hasta que la tarea #6070 lo puso en duda explícitamente.

## What Changes

- Corregir `PROC_GET_SALIDAS_FUN_DIA` para que castee explícitamente ambos literales de
  `TIPO_SALIDA` (`'Cierre'` y `'Sin coordinación'`) a `VARCHAR(20)` en las dos ramas del `UNION ALL`,
  evitando que Firebird infiera un `CHAR` fijo por el largo del literal más largo.
- No se toca la lógica JS del front-end (`eventos/1125813951-FORM_SCRIPTS.js`) ni el CSS del
  parpadeo (`form.json`, HTMLBOX `#salidasFunTV`) -- ya están correctos y coinciden con el spec
  vigente; el bug es exclusivamente de tipado en el SP.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `salidas_funeraria/categoria-salida-destino-final`: agrega el requisito de que `TIPO_SALIDA` no
  debe llevar espacios de relleno (padding) -- el valor debe llegar al cliente exactamente como
  `'Cierre'` o `'Sin coordinación'`, sin caracteres extra, para que las comparaciones estrictas de
  string en el front-end (`=== 'Cierre'`) funcionen.

## Impact

- **Código/formulario afectado**: ninguno en `JK3-ADA/Forms/1125813951-salidasFuneraria/` -- el fix
  es exclusivamente sobre la stored procedure `PROC_GET_SALIDAS_FUN_DIA`.
- **Tools MCP**: ninguna (no hay cambio estructural de controles/eventos del formulario).
- **Cambios de BD**: sí -- `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA`, cambio de tipado
  (cast explícito de dos literales), sin cambiar parámetros de entrada ni agregar/quitar columnas de
  salida. Script en `db-scripts/salidas_funeraria/pendientes/`, pendiente de confirmación del
  desarrollador antes de aplicarse.
- **Dependencias nuevas**: ninguna.
- **Consumidores de `PROC_GET_SALIDAS_FUN_DIA`** (`JKMT_DONDE_SE_USA`, búsqueda de texto sobre el
  código guardado -- evidencia fuerte, no verdad absoluta):
  - `abm/salidasFuneraria` (`FORM_SCRIPTS`, este mismo change lo corrige) -- **riesgo BAJO**: es el
    único consumidor real del SP. El cambio "quita" el padding de espacios de `TIPO_SALIDA`
    (cambio de dominio de un campo de salida existente, categoría normalmente ALTO), pero acá el
    riesgo es BAJO porque el único código que lee ese campo hoy está roto precisamente por ese
    padding -- el fix hace que el valor coincida con lo que el propio JS ya espera
    (`tipoSalida !== "Cierre"`), no introduce una discrepancia nueva.
  - `abm/salidasFunerariaInstalacion` (`FORM_SCRIPTS`): **falso positivo** -- `JKMT_DONDE_SE_USA`
    matchea por `CONTAINING`, y ese formulario usa `PROC_GET_SALIDAS_FUN_DIA_INST` (un SP distinto,
    no tocado por este change), cuyo nombre simplemente contiene como substring
    `PROC_GET_SALIDAS_FUN_DIA`. No es un consumidor real, no aplica riesgo.
