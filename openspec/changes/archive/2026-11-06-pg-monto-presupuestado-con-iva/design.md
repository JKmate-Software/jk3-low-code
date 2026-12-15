# Design

## Context

`PROC_GEN_DET_COM_PROV_PRESUP` arma la tabla de staging `SEMI_DET_COMP_PROV_PER_PAGO` con una fila por línea de OC abierta. Hoy calcula `SALDO_MONTO = saldo_cant * D.IMPORTE`. En `DET_COMPROBANTES_PROVEEDORES`, `IMPORTE` es el precio unitario neto y `TOTAL` el total de la línea con IVA (verificado en DESARROLLO: `TOTAL / (CANTIDAD * IMPORTE)` = 1,1 en las OC gravadas al 10%). Todo lo demás (asignación masiva, modal) lee ese `SALDO_MONTO`, así que el problema tiene un solo origen.

`monto_saldo` y `modalperioMonto` tienen la clase `jk_Moneda`: `.val()` devuelve el número sin formato pero como string, de ahí la comparación de texto en `guardarPeriodo()`.

## Goals / Non-Goals

**Goals:**
- Un solo punto de cambio en BD (`PROC_GEN_DET_COM_PROV_PRESUP`), sin tocar `PROC_ASIG_PER_PAGO_SEMI_PRESU` ni `PROC_INS_DET_COMP_PRESU`.
- Comparación numérica en `guardarPeriodo()`.

**Non-Goals:**
- Recalcular los registros ya cargados en `DET_COMP_PROV_PERIODOS_PAGOS`.
- Agregar el contrato `RESULTADO`/`MENSAJE_ERROR` a `PROC_GEN_DET_COM_PROV_PRESUP` (cambiaría la firma).
- Revisar el resto de las validaciones del modal (`monto_saldo == monto_acumulado`, evento `MODALPERIOMONTO_BLUR`).

## Decisions

- **Prorratear `TOTAL` en vez de multiplicar `IMPORTE` por una tasa de IVA.** `SALDO_MONTO = ROUND(saldo_cant * D.TOTAL / CAST(D.CANTIDAD AS DOUBLE PRECISION), 2)`. `TOTAL` ya es lo que se va a pagar (incluye IVA, exenciones y cualquier descuento de la línea) y, con la cantidad completa pendiente, devuelve exactamente `TOTAL` (1.200.000 y no 1.199.999,99). Alternativa descartada: `IMPORTE * (1 + tasa)`, que obliga a buscar la tasa por artículo y arrastra el redondeo de `IMPORTE` (909.090,91 * 1,1 = 999.999,999).
- **`NULLIF(..., 0)` sobre `CANTIDAD` como guarda.** El filtro de saldo de cantidad > 0 ya excluye `CANTIDAD` 0 salvo datos anómalos (asociaciones negativas). Con la guarda, esa fila queda con `SALDO_MONTO` NULL y `PROC_ASIG_PER_PAGO_SEMI_PRESU` la saltea (`NULL > 0` es falso), en vez de que la división por cero aborte todo el listado.
- **Multiplicar antes de dividir, en `DOUBLE PRECISION`, y redondear a 2 decimales.** `TOTAL` es NUMERIC(18,2) y `CANTIDAD` NUMERIC(18,3): `TOTAL / CANTIDAD` en aritmética exacta se trunca a 5 decimales (OC O-0001-00003799: 321 unidades, `TOTAL` 6.609.686 -> 6.609.685,99731; detectado al aplicar la primera versión, task 1.2). En `DOUBLE PRECISION` sin redondeo quedaba ruido de 1e-10 en 30 de 451 líneas. `ROUND(..., 2)` (la escala de `TOTAL`) da exactamente `TOTAL` en las 449 líneas sin entregas de DESARROLLO. Alternativa descartada: todo en NUMERIC (escala 8 en el cociente, overflow de int64 con totales de línea desde ~92.000 millones). `SALDO_MONTO` sigue siendo `DOUBLE PRECISION`.
- **`Number($(...).val())` en `guardarPeriodo()`.** Es conversión de tipo del valor sin formato que devuelve `jk_Moneda`, no parseo de un texto formateado (EVT-01 de `preferencias-formularios.md` no aplica). Se descarta `parseFloat`, que el mismo EVT-01 marca para revisar sobre controles `jk_Moneda`.

- **Monto sugerido en `cargarGridModalPeriodo()`.** Es el único lugar que ya conoce el acumulado y se ejecuta al abrir el modal, al guardar y al eliminar. En `EDITAR_COMP_CLICK` se cargan `monto_saldo`, `COD_COMPROBANTE_PROVEEDOR` y `ORDEN` antes de llamar a `cargarGridModalPeriodo()`, para que el cálculo no dependa de que el webservice responda después de esas asignaciones. En `guardarPeriodo()` se comenta el `$("#modalperioMonto").val(0)` posterior al guardado, que pisaría la sugerencia. Se redondea con `toFixed(2)` (excepción de EVT-01) y se asigna como número (`Number(...)`), para que `jk_Moneda` no muestre ",00" en montos enteros. Agregado durante la implementación a pedido del desarrollador (2026-11-06): el campo conservaba el valor de la línea anterior.

## Risks / Trade-offs

- [Los períodos presupuestados antes del cambio quedan con el monto neto, y el nuevo saldo con IVA deja una diferencia "pendiente" de presupuestar] -> Fuera de alcance acordado; "Asignar períodos" presupuestaría solo la diferencia (`SALDO_MONTO - MONTO_PRESUPUESTADO`) en el período elegido. Se avisa al cliente para que lo corrija desde el modal.
- [Una línea con `TOTAL` NULL quedaría con `SALDO_MONTO` NULL] -> Igual que hoy con `IMPORTE` NULL; se verifica con la consulta de la task 1.4.

## Migration Plan

Aplicar `pendientes/PROC_GEN_DET_COM_PROV_PRESUP.sql` en DESARROLLO (flujo de `jkmate-apply`). Rollback: `rollback/PROC_GEN_DET_COM_PROV_PRESUP-rollback.sql` restaura el cuerpo actual.
