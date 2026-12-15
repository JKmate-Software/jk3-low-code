## Context

En la grilla `GRILLAPAGOSMASIVOSPROVEEDORES` las fechas se ven como texto `DD/MM/YYYY`, porque así se formatean al cargar
la grilla. `actualizarImporteAPagar` (DESARROLLO, `FORM_SCRIPTS` ID 173382) las convierte con `new Date(...)`, que
interpreta ese texto como `MM/DD/YYYY`:

| `FECHA_VENCIMIENTO` | `new Date(...)` | Efecto |
|---|---|---|
| 05/11/2026 | 11 de mayo de 2026 (día y mes invertidos) | compara mal, pero algunas veces "acierta" |
| 25/11/2026 | Invalid Date (`NaN`) | `NaN !== NaN` da verdadero, así que la última cuota "no es la última" y sale el mensaje de pago parcial; `cuotasSaltadas` nunca detecta nada; `sort` queda indefinido |

`SeleccionarGridSemiPago` ya resuelve el formato con `parseFechaSegura`, pero la declara **anidada**: no se puede usar
desde `actualizarImporteAPagar`.

Producción de Plenitud (`FORM_SCRIPTS` ID 43766, 2026-06-06) tiene además el importe guardado como texto:

- `fila.IMPORTE_A_PAGAR = formatearNumeroinicio(...)`;
- `actualizarTotalAcumulado` aplica `.replace(/\./g,'').replace(/,/g,'.')`;
- `GuardarGrillaPagosMasivos` usa `parseFloat(formatearNumero(importeAPagar))`.

DESARROLLO ya trabaja con números: `parseFloat(importePagar) || 0` y asignaciones `fila.IMPORTE_A_PAGAR = fila.SALDO`
(con la versión con formato comentada). El evento BLUR de la columna (ID 34401) solo llama
`actualizarImporteAPagar(i)` y no cambia.

**Evidencia del ticket (adjunto, 08/09/2025):** el cliente vio "Solo se permite el pago parcial en el último
comprobante." con comprobantes de **una sola cuota** y vencimientos 15/05 y 15/06/2025. La versión de prod de ese momento
(`FORM_SCRIPTS` 41815, 2025-08-01) no tenía el corte para comprobantes de una sola cuota: la fila era su propio "último
comprobante". Con día ≤ 12, `new Date` daba la misma fecha mal parseada y se igualaba consigo misma; con día > 12 daba
`NaN !== NaN` y salía el mensaje. De ahí el "a veces sí, a veces no".

La versión actual de prod (43766, 2026-06-06) ya tiene el corte `comprobantesMismoCodigo.length === 1`, que oculta el caso
de una sola cuota. Queda el defecto en comprobantes de varias cuotas. En prod son raros: hubo 3 desde 2024 y hoy no hay
ninguno pendiente, ni en prod ni en `plenitud-test`.

## Goals / Non-Goals

**Goals:**
- Una sola función de parseo de fechas `DD/MM/YYYY` para todo `FORM_SCRIPTS`.
- Que el importe a pagar sea numérico en toda la cadena: edición → total → guardado.
- Saber exactamente qué otras diferencias entre DESARROLLO y producción viajan al desplegar.

**Non-Goals:**
- Cambiar las reglas de negocio (orden de cuotas, parcial en la última, tope en el saldo) o sus mensajes.
- Cambiar cómo se muestran las fechas o el importe en la grilla.
- Tocar `PROC_VALIDAR_PAGOS_MASIV_JK3`, su variante `_ST` o cualquier SP.
- Concepto y adjuntos por lote (change B).

## Decisions

**1. Subir `parseFechaSegura` al nivel superior de `FORM_SCRIPTS` y usarla en `actualizarImporteAPagar`.**
- Se reemplazan los seis `new Date(...FECHA_VENCIMIENTO)` de la función: `fechaVencimientoActual`, el de
  `cuotasSaltadas`, los dos del `sort`, `fechaActual` y `fechaUltimo`.
- Se quita la declaración anidada de `SeleccionarGridSemiPago`, que pasa a usar la global. Su comportamiento no cambia.
- Alternativas descartadas:
  - Copiar la función dentro de `actualizarImporteAPagar`: duplica lógica que ya se desfasó una vez.
  - Comparar los textos `DD/MM/YYYY`: no sirve para `<` ni para ordenar.
- Convención: las funciones van declaradas en `SCRIPT`; los eventos solo las llaman.

**2. Normalizar a `YYYY-MM-DD` con un `Date` en hora local.**
- `new Date('2026-11-25')` interpreta UTC y en Argentina da el 24 a las 21:00. Para comparar fechas entre sí da igual,
  porque todas se corren lo mismo, pero conviene construir la fecha con
  `new Date(anio, mes - 1, dia)`.
- La firma no cambia: texto con `/` se parsea como `DD/MM/YYYY`; cualquier otro valor va a `new Date(valor)`, para el
  caso de que llegue un ISO del webservice.

**3. Importe: tomar el manejo numérico de DESARROLLO tal cual.** El código de DESARROLLO es el punto de partida. El
change solo agrega la corrección de fechas. No se reescriben `actualizarTotalAcumulado` ni `GuardarGrillaPagosMasivos`
salvo que la comparación (task 1) muestre que todavía convierten texto en DESARROLLO.

**4. Despliegue por diferencia conocida, no a ciegas.**
- Antes de editar, se comparan los `FORM_SCRIPTS` de DESARROLLO y de `plenitud-prod`, y se deja el resultado en
  `docs/explorations/70190-diff-form-scripts-pago-masivo.md`, función por función.
- Si aparece una diferencia ajena a este change que no deba llegar a Plenitud, se para y se consulta al desarrollador.
  No se resuelve dentro del change.
- **Decisión del desarrollador (2026-12-10), tomada después de ver la comparación:** se despliega el **formulario
  completo** de DESARROLLO (opción B), no un parche sobre la versión de producción.
  - Viajan también los controles y eventos nuevos, entre ellos el click de "Asignar período" que pasa
    `$("#periodopago").val()` a `asignarPeriodosPagos(codPeriodoPago)`.
  - Antes de producción, el desarrollador valida en `plenitud-test` lo acumulado.
  - Se descartó el parche mínimo sobre la versión de prod: el desarrollador prefiere alinear Plenitud con DESARROLLO y
    validarlo completo en testing.

## Risks / Trade-offs

- [Riesgo] Hay más diferencias entre DESARROLLO y producción que las del importe (6 meses de cambios, 37.515 contra
  32.888 caracteres) → Mitigación: comparación hecha (`docs/explorations/70190-diff-form-scripts-pago-masivo.md`) y
  checklist de validación en `plenitud-test` (task 6.1) antes de producción.
- [Riesgo] `CONTROL_GRID_100011965_9_ONOBTENERVALOR` es `return (valor);` en DESARROLLO y
  `return formatearNumero(valor);` en prod. Si la celda `jk_Moneda` entrega el texto con separadores ("1.250,50"),
  `parseFloat` lo lee como 1,25 y reaparece el síntoma del ticket → Mitigación: escenario de carga tipeada en la
  task 4.1. Si falla, se para y se acuerda el ajuste de ese evento (scope nuevo).
- [Riesgo] Al corregir fechas, `cuotasSaltadas` empieza a detectar casos que hoy nunca detectaba (con fecha inválida
  daba siempre falso). Un usuario podría ver "Debe pagar los comprobantes en orden..." donde antes no lo veía →
  Mitigación: es la regla vigente y ya se aplica al tildar la fila (`SeleccionarGridSemiPago`). Al editar solo puede
  aparecer si la fila quedó seleccionada salteando una cuota. Se verifica con el escenario de la spec.
- [Riesgo] Escribir el evento existente y perder código → Mitigación: escribir el `FORM_SCRIPTS` completo y releerlo en
  frío contra el original (regla del VFS). La compilación sale OK aunque falte código.
- [Trade-off] El change de cuenta debe (`dm-cuenta-debe-proveedor-pago-masivo`) va por separado. Si se despliegan en
  momentos distintos no hay dependencia, porque uno es JS y el otro SP.

## Migration Plan

1. Implementar en DESARROLLO con el formulario tomado. Compilar y verificar.
2. Probar en `plenitud-test` (y `plenitud-test-viejo` si es donde despliega el desarrollador) con cuotas con día > 12 y
   ≤ 12.
3. Desplegar el formulario completo en producción de Plenitud con el circuito habitual del desarrollador, después de
   validar en `plenitud-test` el checklist de la task 6.1.
4. Rollback: volver a las versiones anteriores de los eventos y controles de prod (FORM_SCRIPTS 43766, ONLOAD 43765,
   columna 9 12690–12694, grilla 128266–128268, todos del 2026-06-06). No hay cambios de base que revertir.
