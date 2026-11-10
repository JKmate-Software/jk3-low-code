**Tarea JKmate:** #6682 -- Corregir traslado del nro de comprobante a la grilla en recepcion_mercaderia

# Proposal

## Why

En `recepcion_mercaderia` (1002011643), el número de comprobante se carga en la cabecera (`NRO_COMP`)
con el formato que fija `FORM_ONLOAD` según el precompilador. Por ejemplo, 1-4-8 en la rama por
defecto, que es la que usa Plenitud. Al trasladarlo a la columna `RECEPCION` de la grilla
`ORDENES_COMPRAS`, `actualizarnrocompgrilla()` rellena siempre con ceros a 3-3-8, así que la grilla
queda con otro formato: la letra `A` pasa a `00A`, por ejemplo.

## What Changes

- `actualizarnrocompgrilla()` (`FORM_SCRIPTS.js`) deja de rellenar con largos fijos. Cada parte
  (letra, punto de venta, número) se rellena con ceros hasta el `maxlength` del input
  correspondiente de la cabecera: `NRO_COMPROBANTE_EMPRESA_NRO_COMP`,
  `NRO_COMPROBANTE_PUNTO_NRO_COMP` y `NRO_COMPROBANTE_VALOR_NRO_COMP`.
- Dos precompiladores conservan su relleno actual como excepción explícita:
  - `PRJ_FUTURO` sigue en 3-3-7.
  - `PRJ_SANTA_ROSA` sigue en 3-3-8. `FORM_ONLOAD` no le ajusta el `maxlength` a `NRO_COMP`, que
    queda en el 4-4-8 de `form.html`. Rellenar según ese `maxlength` rompería el 3-3-9 que arma la
    grabación en `actualizarOrdenCompra`.
- No cambian `actualizarInputsVisibles()`, los disparadores (botón `CONTROL_FORM_11208971`,
  `page.dt`, `length.dt`) ni la grabación.

**Fuera de alcance**

- El `change` de `NRO_COMPROBANTE_VALOR_NRO_COMP` en la cabecera rellena a 7 dígitos fuera de
  PROMED, ARGENTINA y COLOMBIA, aunque el `maxlength` por defecto es 8. Por eso la cabecera puede
  mostrar 7 dígitos y la grilla 8.
- Al grabar, `actualizarOrdenCompra()` lee el número con un ID fijo
  (`$("#CONTROL_GRID_100202446_6")`) en lugar del control de cada fila. Además usa `porFila(i)` con
  el índice de la selección y descarta el resultado (`FORM_SCRIPTS.js:508-512`). Las 12 filas
  comparten ese ID, así que lee la primera.
  - Verificado en DESARROLLO (2026-11-10, ver task 2.1): sí tiene efecto. Si el operador
    selecciona filas después de trasladar, la grilla se redibuja, los inputs visibles del número
    quedan vacíos (el hidden conserva el valor) y se graba `--` como `NRO_REMITO_PROVEEDOR`.
    Seleccionar primero y trasladar después graba bien. Queda para otra tarea.
- `BTNGENERARORDENCOMPRA_CLICK`: un error de `generarRecepcionMercaderia` llega por el callback de
  error (`alert`) y deja `resultado` vacío, así que el formulario lo trata como éxito y limpia la
  grilla sin generar nada.
- `actualizarOrdenCompra()` envía `NRO_FILA_GRILLA: sel[i] + 1` concatenado como texto (`"01"`,
  `"11"`, …) porque `sel[i]` es string.

## Capabilities

### New Capabilities
- `recepcion_mercaderia/numero-comprobante-recepcion`: cómo se traslada el número de comprobante de
  la cabecera a la columna `RECEPCION` de la grilla `ORDENES_COMPRAS` y con qué formato.

### Modified Capabilities

(ninguna)

## Impact

- **Código / formulario:** `JK3-ADA/Forms/1002011643-recepcion_mercaderia/eventos/1002011643-FORM_SCRIPTS.js`.
  Se modifica la función `actualizarnrocompgrilla()` de un evento ya existente, editando el `.js`.
- **Tools MCP:** ninguna de estructura. Solo `compilar_y_previsualizar` después de editar.
- **BD:** sin cambios de esquema, SP ni webservices.
- **Dependencias:** ninguna nueva en `dependencias.json`.
- **Precompiladores:**
  - La rama por defecto (Plenitud y otros) pasa de 3-3-8 a 1-4-8, que es el formato de la cabecera.
  - Paraguay sigue en 3-3-7.
  - Santa Rosa (3-3-8) y FUTURO (3-3-7) no cambian.
