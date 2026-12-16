# Design

## Context

Motivación: ver `proposal.md`. Estado actual del formulario `abm/EmisionChequera` (1111210210):

- `getrowNoGenera()` arma los parámetros de `PROC_GENCUPONES_EMITIRFECHA` solo con `ucFechaGeneracion` (`FECHA_GENERACION`), `ucFechaCantMesesAdeudadosParaAtrasEmitirRangoFecha` (`FECHA_DESDE`), `ucFechaCantMesesEmitrRangoFecha` (`FECHA_HASTA`) y `ucFechaSinCuotasImpagasDesdeRangoFecha` (`DESDE_FECHA_IMPAGA`), más los filtros de grillas, el cliente, el talonario y el lote de vencimientos. Al lado de cada parámetro quedó comentado el control de la solapa Chequeras que se usaba antes.
- `generarCupones()` pregunta `$("#checkCantidadMeses").prop("Checked")` (mayúscula: siempre `undefined`) y esa rama está toda comentada.
- `verTabChequeras()` alterna `TAB_TabChequeras` / `TAB_TabRangosFechas` según `ChkGeneraCheques`. `calcularFechas()` recalcula las siete fechas de las dos solapas y "Hasta Fecha" desde `moment()`, y la llaman los eventos change de las cinco cantidades.
- `Periodo_Change()` (evento `onSelectItem` de `ddlcodPerEmision`) escribe en `#txtfechageneracion`, que no existe.
- Semántica en la BD (rama `PRJ_ZUNDA`, `A_EMITIR_COMPROBANTES_FECH_GRUP` → `EMITIR_COMP_FECHAS_CONF_FDD_FHH`): genera cuotas hasta `FECHA_HASTA` (`GEN_CUOTAS_EMITIR_COMP_FECHAS`) y arma un cupón por configuración con las cuotas impagas, sin anular y sin emitir con `FECHA_VENCIMIENTO BETWEEN FECHA_DESDE AND FECHA_HASTA`. Excluye la configuración si tiene una cuota impaga con `FECHA_VENCIMIENTO <= DESDE_FECHA_IMPAGA`.

Layout de `TabRangosFechas` (todo `col-md-4`): fila 1 con las dos cantidades (ORDEN 1 y 2) y el HTMLBOX `CONTROL_FORM_111121331` (ORDEN 3, `col-md-3`); fila 2 con la fecha "desde" (ORDEN 4), la fecha "hasta" (ORDEN 5) y "Sin cuotas impagas desde" (ORDEN 6). Cada cantidad ya está arriba de su fecha.

## Goals / Non-Goals

**Goals:**
- Que la pantalla muestre solo lo que llega a la emisión, con etiquetas que digan qué hace cada campo.
- Que una fecha escrita a mano no se pise al tocar la otra cantidad.
- Mismos parámetros y mismos valores por defecto hacia `PROC_GENCUPONES_EMITIRFECHA`.

**Non-Goals:**
- Cambiar SPs o la lógica de emisión. El modo "N meses desde el mes adeudado más viejo" del sistema anterior (rama comentada de `checkCantidadMeses`) no se implementa.
- Tocar la solapa Vencimientos, los filtros (Estados de Deuda, Categorías, zonas/cobradores) ni el talonario.
- Desactivar el webservice `PROC_GET_PERIODO_EMISION_X_COD` o deslinkearlo.

## Decisions

**D1. Desactivar en vez de eliminar.** Decisión del desarrollador: `modificar_control` con `ACTIVO = 0` sobre `checkCantidadMeses` (111121299), `txtCantMesesEmitir` (111121300), `ucFechaHasta` (111121301), `ChkGeneraCheques` (111121302) y `TabChequeras` (111121304) con sus campos 111121305-111121311. Se pueden volver a activar sin rearmarlos. Alternativa descartada: `eliminar_control`, que no tiene vuelta atrás. Se desactivan también los hijos de la solapa para que ningún control quede activo bajo un padre inactivo. Los eventos de esos controles quedan en la base (no hay tool para borrar eventos) y no se disparan porque no se renderizan.

**D2. Cantidades con su fecha, cada una independiente.** Decisión del desarrollador: se mantienen las cantidades. `calcularFechas()` se reemplaza por `calcularFechaDesde()` y `calcularFechaHasta()`. El evento change de `txtCantMesesAdeudadosParaAtrasEmitirRangoFecha` (111121325) llama solo a la primera y el de `txtCantMesesEmitrRangoFecha` (111121327) solo a la segunda. `cargarTextBoxsCantidades()` setea los defaults (0 y 1) y llama a las dos. Las fechas se siguen calculando desde hoy (`moment()`), como ahora. Así, escribir 31/12 en "hasta" y después cambiar "meses de deuda atrasada" no pisa el 31/12. Alternativa descartada: volver solo-lectura las fechas. Quita la carga directa de un rango exacto, que es lo que resolvió el caso de OLARIAGA.

**D3. Etiquetas por `TITULO`.** Con `modificar_control` se cambia solo el `TITULO`: 111121291 "Fecha de los comprobantes", 111121325 "Meses de deuda atrasada a incluir", 111121329 "Cuotas con vencimiento desde", 111121327 "Meses a emitir hacia adelante", 111121328 "Cuotas con vencimiento hasta", 111121330 "Excluir clientes con impagas vencidas hasta". No cambia el `ID` de ningún control: el JS los busca por `ID`, así que cambiar `ORDEN` o `RESPONSIVE` no lo afecta.

**D3b. Cada cantidad con su fecha al lado.** Al sacar el HTMLBOX de la fila 1 se pierde el espacio que bajaba las fechas a la fila 2 y "desde" queda al lado de "Meses a emitir". Se reordena `TabRangosFechas`, todo `col-md-6`: ORDEN 1 `txtCantMesesAdeudadosParaAtrasEmitirRangoFecha` y ORDEN 2 `ucFechaCantMesesAdeudadosParaAtrasEmitirRangoFecha`; ORDEN 3 `txtCantMesesEmitrRangoFecha` y ORDEN 4 `ucFechaCantMesesEmitrRangoFecha`; ORDEN 5 `ucFechaSinCuotasImpagasDesdeRangoFecha`. Decidido con el desarrollador durante la implementación (2026-12-15), opción preferida frente a volver a la grilla anterior con un espacio vacío.

**D4. Aviso en el HTMLBOX existente.** Se reusa `CONTROL_FORM_111121331`, que ya está en la solapa: se pasa a `ORDEN 6` (tras D3b) y `RESPONSIVE col-md-12` para que quede abajo, a todo el ancho. El texto se escribe en `CargarDatosSistemaActual()` con `$("#CONTROL_FORM_111121331").html(...)`. Texto:
"Entran las cuotas impagas y sin emitir que vencen entre «Cuotas con vencimiento desde» y «hasta». La emisión también genera las cuotas que falten hasta la fecha «hasta». Si no cargás un cliente, se aplica a todos los clientes de los filtros. Las fechas se pueden escribir a mano: se emite con las que se ven." (Memoria del proyecto: `PARRAFO` no muestra texto, por eso HTMLBOX.) Alternativa descartada: crear un control nuevo, cuando ya hay uno sin uso en el lugar.

**D5. Código muerto comentado, no borrado.** Convención JK3: no se borra código, se comenta con fecha y change. Se comentan `Periodo_Change()`, `verTabChequeras()` y sus llamadas, la rama `checkCantidadMeses` de `generarCupones()` (queda solo el cuerpo del `else`), la parte de `calcularFechas()` de la solapa Chequeras y "Hasta Fecha", y las líneas de `cargarTextBoxsCantidades()` que setean controles desactivados. El evento `onSelectItem` de `ddlcodPerEmision` queda con la llamada comentada.

## Risks / Trade-offs

- [Un cliente tenía "Generar Cheques" tildado por costumbre y cargaba la solapa Chequeras] → No cambia lo que se emitía: ya se usaban los valores de Rangos de Fechas. La documentación y la capacitación lo aclaran.
- [La fecha escrita a mano no coincide con la cantidad que se ve al lado] → El aviso dice que se emite con la fecha que se ve. Es el precio de mantener las cantidades (D2).
- [Un JS dependiente de un control desactivado tira error al cargar] → Los `$("#...")` de jQuery sobre un control inexistente no fallan. Igual se verifica que la consola quede limpia al abrir y al emitir (tasks).
- [El MCP de HelpDesk (`documentacion-jakemate-mcp`) estaba con error 502 en esta sesión] → La documentación es la última task y no bloquea el resto. Si sigue caído, se deja el texto en `docs/` para importarlo después.

## Migration Plan

Solo formulario: se envía con el VCS de JK3 (`jkmate-form-checkout`) y llega a los clientes con la actualización del formulario. Para volver atrás: reactivar los controles (`ACTIVO = 1`), restaurar los `TITULO` anteriores y descomentar el JS (el original queda comentado en el mismo archivo).
