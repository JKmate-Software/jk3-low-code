# Design

## Context

Ver proposal.md (Why). Lo que ya existe, del change archivado `2026-11-19-apt-tarea-6854-dividir-renglon-comp-prov` (ver su design.md):

- Staging `SEMI_DET_DIV_RENGLONES_PROV`: un lote por `(COD_COMPROBANTE_PROVEEDOR, ORDEN)`, con clave única `(..., COD_ARTICULO)`.
- `PRV_VAL_RENG_ORIG_DIV_PROV`: comprobante anulado o sin proveedor, renglón inexistente, FKs, `COD_CIRCUITO`, stock y descuento/recargo.
- `PRV_CALC_DIV_RENGLON_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)`: llama a la validación anterior y verifica que haya al menos 2 destinos, que la suma coincida, la misma cuenta si hay asiento y que haya alícuota. Calcula con `JKMT_TOTAL_IMP_ART_PROV_INV` a la `FECHA` del comprobante. Devuelve una fila por destino con `IMPORTE = NETO + NO_GRAVADO + EXENTO` (precio con `CANTIDAD` 1).
- `PROC_INS_SEMI_DIV_RENG_PROV`: valida el renglón original y vacía el lote. Lo usa `abrirDivisionRenglon()`.
- `PROC_INS_DIV_RENGLON_PROV`: inserta con `CANTIDAD` 1 y `ORDEN` = MAX + i, borra el original y vacía el staging, todo dentro de un `WHEN ANY`.
- JS: `abrirDivisionRenglon`, `calcularDivision` y `confirmarDivision` en `FORM_SCRIPTS.js`. `confirmarDivision` valida el período con `getPeriodosCerrados`.

## Goals / Non-Goals

**Goals:**
- Una sola fórmula de cálculo para la división y el cambio de artículo.
- Que la división no cambie de comportamiento.

**Non-Goals:**
- Mensajes de bloqueo específicos para el cambio. Los de `PRV_VAL_RENG_ORIG_DIV_PROV` dicen "no puede dividirse" y se aceptan tal cual (ver Risks).
- Corregir el `WHEN ANY` de `PROC_INS_DIV_RENGLON_PROV` (desvío de la convención heredado de la 6854).

## Decisions

### 1. `P_MIN_DESTINOS SMALLINT DEFAULT 2` al final de `PRV_CALC_DIV_RENGLON_PROV`
Solo cambia la validación de cantidad de destinos: `IF (V_CANT < COALESCE(P_MIN_DESTINOS, 2))`. El mensaje queda igual para 2 y, para 1, pasa a ser "Debe elegir el artículo nuevo.". Como el parámetro va al final y tiene `DEFAULT`, `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV` no se tocan.
Alternativas descartadas:
- Copiar el cálculo en un SP del cambio: serían dos fórmulas para mantener.
- Extraer un privado por destino: hay que refactorizar un SP recién archivado sin ninguna ganancia para este caso.

### 2. `PRV_CALC_CAMBIO_ART_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)`: privado del cambio
Devuelve una fila con las columnas de `PRV_CALC_DIV_RENGLON_PROV` más `CANTIDAD`, o una sola fila con `MENSAJE_ERROR`. Es el único lugar del cálculo propio del cambio, y lo usan los dos públicos:
1. Valida que el lote tenga exactamente 1 destino y que sea distinto del `COD_ARTICULO` original. El staging lo garantiza por construcción (Decisión 3), pero se revalida porque `UPD` confía solo en lo que hay en la tabla.
2. Llama a `PRV_CALC_DIV_RENGLON_PROV(..., 1)`. Si devuelve `MENSAJE_ERROR`, lo propaga.
3. Lee la `CANTIDAD` del original. Si es nula o ≤ 0, devuelve un error.
4. `IMPORTE = ROUND((NETO + NO_GRAVADO + EXENTO) / CANTIDAD, 3)`. No se bloquea cuando no divide exacto: `TOTAL` es `COMPUTED BY (NETO + NO_GRAVADO + EXENTO + IVA + IMPUESTO + PERCEPCION_IVA + PERCEPCION_IMPUESTO - DESCUENTO + RECARGO)` y no usa `IMPORTE`, así que el redondeo no altera el total (decisión del desarrollador).

Igual que en la 6854, señaliza el error con `MENSAJE_ERROR` y no con `EX_*`: Firebird 3 no deja leer el texto de una excepción atrapada. Queda documentado en el encabezado.

### 3. `PROC_SET_CAMBIO_ART_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN, P_COD_ARTICULO)`: elige el artículo y previsualiza
Es un público con `RESULTADO`/`MENSAJE_ERROR` y las columnas del cálculo:
- Valida los parámetros y que el artículo exista (`RESULTADO` 0 si no).
- Vacía el lote del renglón e inserta un destino con `P_COD_ARTICULO` y `TOTAL` = `TOTAL` del original. Elegir otro artículo reemplaza al anterior, así que el lote nunca tiene más de un destino.
- Devuelve las filas de `PRV_CALC_CAMBIO_ART_PROV`.

Escribe el staging y además devuelve el cálculo para que el JS haga una sola llamada por elección. Se descartó reusar `PROC_SET_SEMI_DIV_RENG_PROV`: su `UPDATE OR INSERT` por artículo acumula destinos al cambiar de artículo, y además faltaría una segunda llamada para calcular.

### 4. `PROC_UPD_CAMBIO_ART_RENG_PROV(P_COD_COMPROBANTE_PROVEEDOR, P_ORDEN)`: graba
- Valida los parámetros y luego `PRV_CALC_CAMBIO_ART_PROV`. Con error, devuelve `RESULTADO` 0 y su `MENSAJE_ERROR` sin tocar nada.
- Inserta el renglón nuevo con `ORDEN = MAX(ORDEN) + 1`. Copia del original las mismas columnas que la división (Decisión 6 de la 6854) más `CANTIDAD`, `CANTIDAD_REALIZADO` y `CANTIDAD_RECHAZADO`, así que `CANTIDAD_PENDIENTE` (`COMPUTED BY`) queda igual. `DETALLE` = `ARTICULOS.DESCRIPCION`. Los montos e `IMPORTE` salen del cálculo.
- Borra el renglón original. Igual que en la división, inserta antes de borrar porque el cálculo necesita el original.
- **Sin `WHEN ANY`** (convención firebird): si algo falla, Firebird deshace la invocación y la excepción llega al backend y al usuario.
- **No vacía el staging** (convención del patrón SEMI: `UPD` no borra). El lote queda con una fila, que se vacía en la próxima apertura (`PROC_INS_SEMI_DIV_RENG_PROV`). Como el `ORDEN` original ya no existe, esa fila no se puede volver a aplicar: `PRV_VAL_RENG_ORIG_DIV_PROV` rechaza un renglón inexistente.

### 5. UI
- `BTNCAMBIARARTICULO` (BUTTON), junto a `BTNDIVIDIRRENGLON`, en el mismo contenedor.
- `MODAL_CAMBIAR_ARTICULO` con:
  - `lblCambioArticuloOrig`, `lblCambioDetalleOrig`, `lblCambioCantidadOrig` y `lblCambioTotalOrig` (solo lectura, mismo tipo que los `lblDiv*`);
  - `selCambioArticulo` (SELECT AJAX, mismo origen de datos que `selDivArticulo`);
  - `GRILLA_CAMBIO_ARTICULO`, de solo lectura, con las columnas de la previsualización y clases `jk_Numero` en los montos;
  - `BTNCONFIRMARCAMBIOART`.
- Funciones en `FORM_SCRIPTS.js`:
  - `abrirCambioArticulo()`: la misma selección y validación que `abrirDivisionRenglon`, y `PROC_INS_SEMI_DIV_RENG_PROV`;
  - `calcularCambioArticulo()`: en el evento de selección de `selCambioArticulo`, llama a `PROC_SET_CAMBIO_ART_RENG_PROV` y llena la grilla. Antes de llamar, si el artículo es igual al original, avisa y limpia;
  - `confirmarCambioArticulo()`: `getPeriodosCerrados`, igual que `confirmarDivision`, y `PROC_UPD_CAMBIO_ART_RENG_PROV`. Con éxito, cierra el modal y recarga `GRIDARTICULOS` con `cargarGrillaArticulos`.
- Se reusan `mostrarErrorDivision` y el mismo período. Todo error (`callbackError`, `RESULTADO` ≠ 1) se muestra con `BSAlert`.

## Risks / Trade-offs

- [Firebird podría rechazar el `CREATE OR ALTER` de `PRV_CALC_DIV_RENGLON_PROV` con dependientes] → Agregar un parámetro de entrada con `DEFAULT` al final no invalida a los llamadores. Si el motor lo rechaza, se para y se consulta con el desarrollador (alternativa: el privado nuevo `PRV_CALC_DIV_RENGLON_PROV_N` y el actual delegando en él). El rollback queda en `rollback/`.
- [Los mensajes de bloqueo dicen "dividirse"] → Se acepta en esta tarea. Ajustar los textos de `PRV_VAL_RENG_ORIG_DIV_PROV` a "modificarse" se puede hacer después sin cambiar specs.
- [El cambio de alícuota mueve IVA entre neto e IVA] → Es el objetivo. El total no varía y el asiento queda válido gracias a la regla de misma cuenta. El libro de IVA no se regenera (fuera de alcance, igual que en la 6854).
- [Con cantidad > 1, `IMPORTE * CANTIDAD` puede diferir de la base en milésimos] → Solo se ve en el precio unitario; el `TOTAL` y la cabecera no cambian. Se acepta.

## Migration Plan

Scripts en `pendientes/`, en orden: 01 modificar el privado (con rollback previo), 02 crear el privado del cambio, 03 y 04 crear los públicos. Rollback: aplicar `rollback/...-rollback.sql` del 01 y `DROP` de los nuevos (antes, borrar sus webservices).
