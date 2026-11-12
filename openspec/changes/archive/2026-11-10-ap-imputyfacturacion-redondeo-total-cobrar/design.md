# Design

## Context

`SumaTatal()` en `1111111704-FORM_SCRIPTS.js` acumula con `+=` sobre `parseFloat(fila.CANCELA)` (y
`PUNITORIO`, `CALC_GASTOS`, `DESCUENTO`). Los valores por fila ya vienen con los decimales de la moneda (SP
`PROC_CONSULTA_DEUDA_AGRUP_SEMI` redondeado y ediciones de `jk_Numero`), pero la suma binaria arrastra
residuos (`452.2099999999999`). `jk_Moneda` trunca al pintar y `movimientosfondos` redondea, por eso difieren.

`apiJKMT.js` ya expone el global `D_CANT_DECIMALES`, cargado por `inicializarFormatoMoneda()` desde
`PROC_GET_FORMATO__MONEDA` (2 por defecto). El formulario ya lo usa (saldo a favor en `FORM_SCRIPTS.js`,
`GRDDEVENGAMIENTO_ONPINTARCELDA`).

## Goals / Non-Goals

**Goals:**
- Total de la selección redondeado a `D_CANT_DECIMALES` en pantalla, en `IMPUTYFACT.TOTAL` y en
  `movFondo.SALDO_HABER`.

**Non-Goals:**
- Cambiar `jk_Moneda` (trunca en vez de redondear) ni `movimientosfondos`: es código de plataforma / otro
  formulario; con el total ya redondeado ambos muestran lo mismo.
- Cambiar los cálculos por fila (`CANCELA` de cada cuota, `ValidarImportes()`).

## Decisions

1. **Helper local `redondearMoneda(valor)`** en `FORM_SCRIPTS.js`:
   `Number(Math.round(Number(valor + "e" + D_CANT_DECIMALES)) + "e-" + D_CANT_DECIMALES)`. Evita el sesgo de
   `toFixed` con binarios (`(1.005).toFixed(2)` da `1.00`) y devuelve número, no texto (los controles
   `jk_Moneda` esperan número). Descartado: `Math.round(v * 100) / 100` (fija 2 decimales y tiene el mismo
   sesgo binario).
2. **Redondear también `movFondo.SALDO_HABER`** en `continuaGrabacionDespuesDeValidacionDescuentos()`, donde se
   le resta `TotalDescuento`, para que la resta no vuelva a introducir residuos.
3. **Redondear al final de la suma**, no cada término: los términos ya están redondeados; basta con limpiar el
   resultado.

## Risks / Trade-offs

- Si `PROC_GET_FORMATO__MONEDA` falla, `D_CANT_DECIMALES` queda en 2: mismo comportamiento que el resto de la
  plataforma.
