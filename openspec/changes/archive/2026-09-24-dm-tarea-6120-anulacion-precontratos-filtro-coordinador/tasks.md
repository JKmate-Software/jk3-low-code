## 1. Eventos del formulario `111161043-anulacion_pre_contratos`

- [x] 1.1 Editar el evento existente `eventos/111161043-FORM_ONLOAD.js` (edición directa del `.js`, ver memoria sobre escribir vía `cp` desde el scratchpad) para que `FECHA` quede en el último día del mes anterior (`moment().subtract(1,'month').endOf('month')`). Verificar releyendo el archivo que el cambio persistió.
- [x] 1.2 Editar el evento existente `eventos/111161043-11116963-BTN_BUSCAR_CLICK.js`: validar `FECHA` con `moment(..., "DD/MM/YYYY", true).isValid()` y `SUCURSAL` no vacía; cada validación fallida hace `BSAlert` + `return false` antes de `limpiarGrilla`. Verificar releyendo el archivo.
- [x] 1.3 En el mismo `BTN_BUSCAR_CLICK`, leer `#COORDINADORES` y armar `COD_VENDEDOR_ING` como VENDEDOR, si no COORDINADORES, y si no omitido (`undefined`). No enviar nunca `""` en `COD_SUCURSAL`/`COD_VENDEDOR_ING`. Quitar los `console.log` de debug. Verificar releyendo el archivo.
- [x] 1.4 Llamar `compilar_y_previsualizar` para el formulario 111161043, esperar `exitoso: true` y releer en fresco `form.html`/`form.json` buscando `BTN_BUSCAR` para confirmar que el formulario compila sin errores.

## 2. Grilla `GRILLA_CONTRATOS`

- [x] 2.1 `modificar_columna_grilla` sobre `CONTROL_GRID_11116964_14` (campo `COMERCIALIZADORA`): `TITULO` = "Comercializadora".
- [x] 2.2 `agregar_columna_grilla` en `GRILLA_CONTRATOS` (control 11116964): `CAMPO` = `NOMBRE_SUCURSAL`, `TITULO` = "Sucursal", `POSICION`/`ORDEN` 15, no editable, resto de propiedades igual a la columna 14.
- [x] 2.3 `compilar_y_previsualizar` (formulario 111161043), esperar `exitoso: true` y releer en frío `form.json`/`form.html` buscando `CONTROL_GRID_11116964_14` y la columna nueva: títulos, `data-CAMPO` y orden esperados.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear `playwright/specs/anulacion_pre_contratos.spec.js` con estos casos: fecha por defecto = último día del mes anterior; buscar sin sucursal muestra aviso y no llama al webservice; solo coordinador → grilla cargada sin error "input string"; ni vendedor ni coordinador → grilla cargada; vendedor elegido → filtra por vendedor. Verificar que el spec corre en verde contra la instancia DESARROLLO.

- [x] 3.2 Agregar a `playwright/specs/anulacion_pre_contratos.spec.js` un test que verifique en `#GRILLA_CONTRATOS thead th` que `COMERCIALIZADORA` se titula "Comercializadora" y la sigue `NOMBRE_SUCURSAL` titulada "Sucursal", y que con Sucursal ASUNCION la columna Sucursal muestre "ASUNCION". Verificar que el spec completo corre en verde.

## 4. Verificación manual

- [x] 4.1 Con datos del cliente RAMON OVIEDO, elegir un coordinador con equipo y confirmar que la grilla trae los precontratos del coordinador y de los vendedores de su equipo. Requiere confirmación del desarrollador (captura o descripción explícita de lo visto). — Confirmado por el desarrollador el 2026-09-24: "quedó perfecto".
