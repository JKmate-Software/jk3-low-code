## Context

Motivación: ver `proposal.md`.

Flujo actual:

```
BTNRECALCULARVALORESAFILIADOS_CLICK
  #cantRegistros = 0, #totalRegistros = 0
  PROC_GET_CANT_REG_EVAL_TEMP_VAR(SESION) → CANTIDAD, PASO (fijo 500 en el SP)
     #totalRegistros = CANTIDAD ; pasoCalculoPrecio = PASO
     recalcularValores()
        PROC_ACT_PRECIOS_TEMP_VAR_MASIV(DESDE, HASTA, FILTRO) → RESULTADO
           > 0 : #cantRegistros = Number($("#pasoCalculoPrecio").text()) + pasoCalculoPrecio   ← bug
                 recalcularValores()
           = 0 : PROC_ACT_PORC_IMP_TEMP → BSAlert + $("#btnTraerDatos").click()
```

`#pasoCalculoPrecio` no existe en `form.html` y ningún evento lo crea, así que la lectura siempre da 0.

## Goals / Non-Goals

**Goals:**
- Que el contador avance y quede acotado a `#totalRegistros`, cambiando solo JS de `recalcularValores()`.
- Que el cierre del recálculo muestre `#spinner` mientras corre `PROC_ACT_PORC_IMP_TEMP`, y que "traer datos"
  se ejecute una sola vez y solo con confirmación del usuario.

**Non-Goals:**
- Tocar los SPs, incluido el `PASO` fijo de `PROC_GET_CANT_REG_EVAL_TEMP_VAR` y el `RESULTADO` de
  `PROC_ACT_PRECIOS_TEMP_VAR_MASIV`.
- Reemplazar los `alert(error)` existentes por `BSAlert`, o agregar guardas de `resultados.length` en
  llamadas que no se tocan. Es deuda conocida, fuera de este fix.

## Decisions

### D1. Acumular `PASO` acotado al total, no sumar `RESULTADO`
En la exploración se pensó sumar `resultados[0].RESULTADO`. Pero en el SP, `RESULTADO = ROW_COUNT` se
asigna *después* del `FOR SELECT FIRST 500 ... DO BEGIN ... UPDATE ... END`. En Firebird, `ROW_COUNT` refleja
la última sentencia DML, o sea el último `UPDATE` de una fila del loop (típicamente 1), no la cantidad de
filas de la tanda. Sumarlo haría avanzar el contador de a 1. Como la semántica exacta varía según la
versión de Firebird, no se toma como cantidad confiable.

Se usa: `nuevo = Math.min(Number($("#cantRegistros").text()) + pasoCalculoPrecio, Number($("#totalRegistros").text()))`.

- Alternativa descartada: cambiar el SP para que devuelva la cantidad real de la tanda. Sería más exacto,
  pero modifica un objeto de BD compartido y exige un script en `db-scripts/`, un análisis de impacto y la
  confirmación del desarrollador. Es desproporcionado para un indicador visual.
- Alternativa descartada: una variable JS global acumuladora en vez de leer el DOM. Es equivalente, pero leer
  `#cantRegistros` mantiene una sola fuente de verdad, que el click ya reinicia en 0.

### D2. Forzar el total al terminar
Cuando `RESULTADO` = 0, se hace `#cantRegistros = #totalRegistros`. Hace falta porque `CANTIDAD` cuenta todos
los registros de la sesión (incluidos los de `PRECIO_FIJO = 1`, que el SP evalúa aparte sin pasar por las
tandas). Así el contador puede no llegar al total solo con tandas, y al cerrar el proceso tiene que mostrar 100%.

### D3. Convenciones
`let` para variables locales y DOM solo con jQuery. No se borra código: la línea vieja queda comentada con
fecha y desarrollador, según `jk3-javascript-conventions`.

### D4. Abrir "traer datos" desde el callback de cierre de BSAlert
Causa, leída de la plataforma en runtime: `BSAlert(mensaje, tipo, onaccept)` y `BSConfirm(mensaje, onconfirm, oncancel)`
guardan su callback en la **misma variable global `callbackConfirm`**. Ambas lo invocan en `hidden.bs.modal`,
y lo resuelven recién al cerrarse el modal, no al abrirse:

```
BSAlert("Calculos realizados con exito.")   → callbackConfirm = noop
$("#btnTraerDatos").click() → BSConfirm(…)  → callbackConfirm = traerDatos        (pisa al del alert)
cierre del alert → callbackConfirm()        → traerDatos sin confirmar → estado "Traendo datos..."
"Si" en el confirm → callbackConfirm()      → estado ≠ "Preparado..." → BSAlert("No puede traer datos…")
```

Se usa `BSAlert("Calculos realizados con exito.", "info", function () { $("#btnTraerDatos").click(); })`. El
`BSConfirm` se crea dentro del callback del alert, que ya se está ejecutando, así que no se pisa nada.

- Alternativa descartada: `setTimeout` antes del click. Depende de la velocidad del usuario para cerrar el
  aviso y no elimina la carrera.
- Alternativa descartada: guardar el estado en `BTNTRAERDATOS_CLICK.js` para ignorar la segunda ejecución.
  Tapa el síntoma pero sigue ejecutando "traer datos" sin confirmación.
- No se toca `BSAlert`/`BSConfirm`: son de la plataforma, están fuera del formulario y los usan todos los
  formularios.

### D5. Spinner en el cierre del recálculo
`#spinner` es la capa de pantalla completa del formulario (ya la usan `seleccionarItems()` y `BTNANALISIS_CLICK`).
Se muestra justo antes de `PROC_ACT_PORC_IMP_TEMP` y se oculta como primera instrucción de los dos callbacks.
En el de éxito, eso ocurre antes del `BSAlert`, para que la capa (`z-index: 100000`) no quede sobre el aviso.
El `#textLoading` del contador sigue como está: se oculta en el éxito y no se toca en el error. Cambiarlo no
es parte de este pedido.

## Risks / Trade-offs

- [El contador es una aproximación por tandas, no la cantidad exacta procesada] → Es aceptable para un
  indicador de progreso. D2 garantiza que termine en el total.
- [Un error en una tanda corta el bucle con el contador a mitad] → Comportamiento actual sin cambios: el
  callback de error ya avisa. No se enmascara.
