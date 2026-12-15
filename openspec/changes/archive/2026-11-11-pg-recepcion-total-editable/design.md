# Design

## Context

Ver proposal.md (Why). Estado actual de la grilla `ORDENES_COMPRAS` de `recepcion_mercaderia`:

- `SUBTOTAL` ("Total", `CONTROL_GRID_100202446_21`, `jk_Numero`): `EDITABLE` 0, sin eventos. Al cargar
  vale `PRECIO_COMPRA_FINAL * CANTIDAD_A_APROBAR` (`FORM_SCRIPTS.js:297`).
- "Precio Compra" (`_10`, blur): recalcula desde el neto unitario con `getTotalImporteXNeto`.
- "Cant. recibida" (`_14`, blur): escala `SUBTOTAL` por `cantidad nueva / CANTIDAD_ANTERIOR`, recalcula
  NETO/IVA con `getTotalImporteXArticulo` y llama a `calcularTotales()`.
- Al grabar, `FORM_SCRIPTS.js:498` envía `PRECIO_COMPRA_FINAL` de la fila y
  `PROC_GEN_RECEPCION_MERCADERIA` arma la línea con `PRECIO_COMPRA_FINAL × CANTIDAD_A_APROBAR`.
  NETO/IVA de la grilla no se graban: el procedure los recalcula.

Referencia: `generar_orden_compra`, `CONTROL_GRID_100202412_7_BLUR` (Total editable).

## Goals / Non-Goals

**Goals:**
- Mismo cálculo que `generar_orden_compra` al editar el total, con manejo explícito de errores.

**Non-Goals:**
- Refactorizar los eventos existentes de "Precio Compra" y "Cant. recibida".

## Decisions

- **`PRECIO_COMPRA_FINAL = total / cantidad` es el dato que importa.** Es lo único de la fila que
  llega a la grabación; NETO/IVA/`PRECIO_COMPRA` se actualizan para que la grilla sea coherente.
  Igual que en `generar_orden_compra`.
- **Lógica en una función de `FORM_SCRIPTS` (`recalcularLineaDesdeTotal(row)`), el evento solo la
  llama** (convención `jk3-javascript-conventions`: eventos sin lógica extensa inline). Alternativa
  descartada: todo en el evento, como el blur de cantidad; deja lógica de negocio dispersa.
- **Fila por `event.data.row`**, como el blur de "Precio Compra", y no por la selección como en
  `generar_orden_compra`: ese evento recorre `sel` pero usa `filaData[sel]` (un array como índice) y
  solo funciona con una fila seleccionada. Editar una fila no seleccionada es válido; el total de
  cabecera solo suma las seleccionadas.
- **Validar antes de llamar al webservice** (total > 0, cantidad > 0) y, si algo falla, volver a
  asignar `FuncionesGrillas.data("ORDENES_COMPRAS").filas` sin cambios: la grilla se redibuja con el
  valor anterior, que sigue en los datos porque la celda editada todavía no se volcó. En
  `generar_orden_compra`, la rama sin datos usa `precio_unitario` sin definir; acá se avisa con
  `BSAlert` y no se toca la fila.
- **Leer el total con `.val()` del control, sin `formatearNumero`** (EVT-01: la clase `jk_Numero`
  devuelve el número sin formato). Fecha `YYYY-MM-DD`, como el blur de cantidad.
- **Webservice existente** `JKMT_TOTAL_IMPORTE_ART_PROV` vía `getTotalImporteXArticulo`: su
  `callbackError` ya avisa con `BSAlert`; la función nueva trata la respuesta vacía como error.
- **`CANTIDAD_ANTERIOR` no se toca**: ya es igual a la cantidad vigente, y el blur de cantidad la usa
  para escalar el total editado.

- **Validación de depósito y centro de costo (sumada 2026-11-11), solo `PRJ_FUTURO`**: bloque
  nuevo en `validarAntesGuardar`, antes del loop existente, que recorre solo las filas
  seleccionadas (`FuncionesGrillas.seleccionado`) y lee `VALUE` de `COD_DEPOSITO_INGRESO` y
  `COD_CENTRO_COSTO_DET` (lo mismo que envía `actualizarOrdenCompra`). El loop existente no se
  toca: sigue validando el depósito para los demás clientes como hoy.
- **Errores de grabación**: los `callbackError` de `actualizarOrdenCompra` y
  `generarRecepcionMercaderia` hoy hacen `alert(error)` y dejan `resultado` vacío, por lo que el
  botón informa éxito. Pasan a cargar el error en `resultado` (sin `alert`), y
  `BTNGENERARORDENCOMPRA_CLICK` agrega ese detalle a su `BSAlert` de error, que hoy no lo muestra.

## Risks / Trade-offs

- [`actualizarOrdenCompra` graba fila por fila antes de generar la recepción: si la generación
  falla, esas filas ya quedaron actualizadas] → comportamiento previo, fuera de alcance; la
  validación de depósito/centro de costo evita el caso reportado antes de grabar nada.

- [Redondeo: `PRECIO_COMPRA_FINAL` es `NUMERIC(18,3)`; 100.000 / 3 × 3 = 99.999,999] → diferencia
  menor a 1 guaraní, absorbida por el ajuste de IVA de `PROC_GEN_RECEPCION_MERCADERIA`.
- [El total editado no se compara con el de la OC: el operador puede cargar cualquier importe] →
  mismo criterio que "Precio Compra", que ya permite cambiar el importe; es el objetivo del pedido.
- [`FORM_SCRIPTS.js` es grande y el VFS no respeta append] → agregar la función con Edit y releer en
  frío que el resto del archivo quedó intacto (líneas y funciones existentes).

## Migration Plan

Pase a futuro-prod por el circuito habitual de versiones del formulario (columna, evento nuevo y
`FORM_SCRIPTS`). Sin cambios de BD. Rollback: volver `EDITABLE` a 0 en la columna; el evento queda
inerte.
