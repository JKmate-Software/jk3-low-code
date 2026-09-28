## Context

Ver proposal.md (Why). Todo el cambio vive en dos eventos existentes del formulario `111161043-anulacion_pre_contratos`: `BTN_BUSCAR_CLICK` (control 11116963) y `FORM_ONLOAD`. El SP `PROC_PRE_CONTRATOS_A_ANULAR` ya resuelve "todos" con `NULL` y expande jefe → equipo por `COD_VENDEDOR_ING`, así que no hace falta tocar BD.

## Goals / Non-Goals

**Goals:**
- Que ninguna combinación de filtros produzca el error "input string".
- Reutilizar la jerarquía jefe → equipo que ya implementa el SP para el filtro Coordinador.

**Non-Goals:**
- Tocar datasets de combos, webservices o SPs (ver Fuera de alcance en proposal.md).
- Refactorizar `BTN_ANULAR_CONTRATO_CLICK` / `BTN_ANULAR_VALIDACION_CLICK` (llaman webservices en loop y usan `alert`, pero no forman parte de esta tarea).

## Decisions

1. **Coordinador y Vendedor comparten `COD_VENDEDOR_ING`.** Se envía el vendedor si hay uno; si no, el coordinador. Alternativa descartada: agregar un parámetro `COD_COORDINADOR` al SP, que es un cambio de firma de riesgo ALTO sobre un objeto existente y además innecesario, porque el SP ya expande el equipo de un jefe.
2. **Sin valor = parámetro omitido (`undefined`), no `null` ni `""`.** Así lo pide la convención de JK3 (`jk3-javascript-conventions`: "Nulos como `undefined`/campo omitido"). El SP lo recibe como `NULL` y lo interpreta como "todos". `COD_SUCURSAL` nunca viaja vacío porque es obligatorio.
3. **Validaciones con corte temprano.** Cada validación fallida hace `BSAlert(...)` + `return false` *antes* de `FuncionesGrillas.limpiarGrilla`, para que un error de filtros no borre la grilla que se estaba viendo.
4. **Fecha validada con `moment(fecha, "DD/MM/YYYY", true).isValid()`** (modo estricto), en vez de comparar el string formateado contra `""`.
5. **Default de fecha con `moment().subtract(1, 'month').endOf('month').format('DD/MM/YYYY')`**, que reemplaza el `format('30/MM/YYYY')` actual.
6. **Qué cuenta como "vacío" en un combo.** Un combo sin elección puede devolver `""` o `null` según el control. Se trata como vacío cualquier valor falsy o de solo espacios. Los códigos válidos son enteros positivos, así que un `0` no es un valor real.
7. **Columna de sucursal desde la salida existente del SP.** `NOMBRE_SUCURSAL` ya forma parte de los `RETURNS` de `PROC_PRE_CONTRATOS_A_ANULAR`, así que solo se agrega la columna de grilla, sin tocar la firma del SP. Va al final (posición 15, justo después de Comercializadora) para no reordenar las columnas existentes. Alternativa descartada: reusar la columna 14 cambiando su campo a `NOMBRE_SUCURSAL`, que haría perder la comercializadora.

## Risks / Trade-offs

- [El backend podría rechazar un parámetro declarado pero omitido] → Mitigación: probarlo en el testing (escenario "Ni vendedor ni coordinador"). Si falla, enviar `null` explícito solo en `COD_VENDEDOR_ING` y dejarlo registrado.
- [Elegir Vendedor y Coordinador a la vez: el Coordinador se ignora en silencio] → Es lo acordado (sin cascada). Se acepta y queda documentado en el spec.
- [La base de DESARROLLO puede no coincidir con la del cliente] → Verificar con datos del cliente antes de cerrar la tarea.
