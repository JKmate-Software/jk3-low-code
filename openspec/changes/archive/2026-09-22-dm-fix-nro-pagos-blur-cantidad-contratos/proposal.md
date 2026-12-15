## Why

En el formulario `ingreso_contratos` (100841368), al editar manualmente "Nro. de pagos" con una
forma de pago paramétrica (`CANT_CUOTAS_POR_PARAMETRO = 1`, ej. "CUENTA CORRIENTE"), el evento
`NRO_DE_PAGOS_BLUR` debería recotizar y actualizar precio, cuota, saldo a financiar y fecha de
primer pago — pero no lo hace. La causa: ese evento llama a `PROC_CALC_FINANCIAMIENTO_IV` sin
enviar el parámetro `CANTIDAD_CONTRATOS`, a diferencia de sus eventos hermanos
(`FORMA_DE_PAGO_ONSELECTITEM`, `ENGANCHE_PESOS_BLUR`) que sí lo envían. El SP usa ese parámetro en
una multiplicación (`NETO = (:PRECIO_LISTA + :PRECIO_PAQUETE) * :CANTIDAD_CONTRATOS`), así que al
llegar `NULL` toda la cadena de cálculo (`NETO`, `SALDO_FINANCIAR`, `PRECIO_TOTAL_FINANCIADO`, y
probablemente `IMPORTE_CUOTA`/`FECHA_PRIMER_CUOTA`) se vuelve `NULL` — sin que el SP reporte error
(`RESULTADO` queda en 1), por lo que el usuario no ve ningún alert, solo campos que no se
actualizan o quedan en blanco.

## What Changes

- Agregar `CANTIDAD_CONTRATOS: $("#CANTIDAD_CONTRATOS").val()` al objeto de parámetros que
  `NRO_DE_PAGOS_BLUR` envía a `PROC_CALC_FINANCIAMIENTO_IV`, en sus dos ramas (cantidad de cuotas
  válida e inválida), igual que ya hacen `FORMA_DE_PAGO_ONSELECTITEM` y `ENGANCHE_PESOS_BLUR`.
- No se modifica ningún SP, webservice, browser ni estructura de base — es un fix de código de
  evento ya existente.
- En el callback de éxito de ambas llamadas a `PROC_CALC_FINANCIAMIENTO_IV` dentro de
  `NRO_DE_PAGOS_BLUR`, si `resultados[0].MENSAJE_ERROR` no es null ni vacío, mostrarlo con
  `BSAlert(resultados[0].MENSAJE_ERROR)` — hoy el evento ignora ese campo por completo. El resto
  del callback sigue aplicando los valores devueltos por el SP tal cual (sin cortar antes), a
  pedido explícito del desarrollador.

## Capabilities

### New Capabilities
- `ingreso_contratos/recalculo-financiamiento-cuotas`: recotización de financiamiento (precio,
  cuota, saldo a financiar, moneda, fecha de primer pago) al editar manualmente la cantidad de
  cuotas en una forma de pago paramétrica.

### Modified Capabilities
(ninguna — no hay spec previa archivada para este formulario)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/100841368-ingreso_contratos/eventos/100841368-1007066-NRO_DE_PAGOS_BLUR.js`
  (control `NRO_DE_PAGOS`, evento `BLUR` del formulario `ingreso_contratos`, `COD_PROCESO_SISTEMA_CONTROL = 1007066`).
- **Tools MCP para el cambio estructural**: ninguna — es edición directa del `.js` de un evento ya
  existente (o, si falla por el guardado atómico, reintentar la misma edición vía
  `crear_evento_control` con `nombreEvento: "BLUR"` sobre el control 1007066, que actualiza el
  código in-place sin duplicarlo).
- **Cambios de BD**: sin cambios de esquema. No se modifica `PROC_CALC_FINANCIAMIENTO_IV`; solo se
  corrige qué parámetro le manda el cliente.
- **Dependencias nuevas**: ninguna — `PROC_CALC_FINANCIAMIENTO_IV` ya está declarado en
  `dependencias/dependencias.json` de este formulario.
