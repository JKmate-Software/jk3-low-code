## 1. Fix del evento NRO_DE_PAGOS_BLUR

- [x] 1.1 Editar `JK3-ADA/Forms/100841368-ingreso_contratos/eventos/100841368-1007066-NRO_DE_PAGOS_BLUR.js`
  agregando `CANTIDAD_CONTRATOS: $("#CANTIDAD_CONTRATOS").val()` al objeto de parámetros de ambas
  llamadas a `WebserviceJKMT.Ejecutar("PROC_CALC_FINANCIAMIENTO_IV", ...)` (rama de cantidad de
  cuotas válida y rama de valor inválido). Si el guardado atómico del editor falla (`ENOENT`),
  reintentar la misma edición con la tool MCP `crear_evento_control(formId: 100841368, controlId:
  1007066, nombreEvento: "BLUR", codigoJavaScript: <cuerpo completo actualizado>)`, que actualiza el
  código in-place sin duplicar el evento.
- [x] 1.2 Confirmar que el resto del cuerpo del evento (validación de `FORMA_DE_PAGO`, regex de
  cantidad válida, resto de parámetros y actualización de controles en el callback) queda igual —
  este fix es exclusivamente agregar el parámetro faltante, no reescribe lógica existente.
- [x] 1.3 En el callback de éxito de ambas llamadas a `PROC_CALC_FINANCIAMIENTO_IV` dentro de
  `eventos/100841368-1007066-NRO_DE_PAGOS_BLUR.js`, agregar la verificación de
  `resultados[0].MENSAJE_ERROR`: si no es null ni vacío, mostrarlo con
  `BSAlert(resultados[0].MENSAJE_ERROR)`. El resto del callback sigue aplicando los valores
  devueltos por el SP tal cual (no cortar antes) — confirmado con el desarrollador.

## 2. Compilación y verificación

- [x] 2.1 Llamar a `compilar_y_previsualizar(100841368)` y esperar `exitoso: true` antes de dar el
  cambio por aplicado.
- [x] 2.2 Con una lectura fresca de `eventos/100841368-1007066-NRO_DE_PAGOS_BLUR.js` (o
  `form.json`/`form.html` si hiciera falta), confirmar que ambas llamadas a
  `PROC_CALC_FINANCIAMIENTO_IV` incluyen `CANTIDAD_CONTRATOS` con el valor de
  `$("#CANTIDAD_CONTRATOS").val()`.
- [x] 2.3 Tras aplicar 1.3, recompilar (`compilar_y_previsualizar(100841368)`, esperar
  `exitoso: true`) y confirmar en frío que ambos callbacks del `.js`/`form.html` compilado incluyen
  la verificación de `MENSAJE_ERROR` + `BSAlert()`.

## 3. Testing con Claude in Chrome

- [x] 3.1 Contra la instancia local, reproducir el caso puntual reportado: en `ingreso_contratos`,
  elegir `CUENTA CORRIENTE` como forma de pago, editar manualmente `NRO_DE_PAGOS` y confirmar que
  `VALOR_DE_CUOTA`/`SALDO_A_FINANCIAR`/`PRECIO_TOTAL_FINANCIADO` se actualizan al perder el foco, y
  que un valor de cuotas fuera de rango dispara el `BSAlert` con el `MENSAJE_ERROR` del SP.
