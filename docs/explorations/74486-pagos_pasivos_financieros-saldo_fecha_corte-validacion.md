# Validación de ticket #74486 — Fondos / Pagos Pasivos Financieros: el saldo no respeta el filtro de fecha

**Veredicto:** Confirmar necesidad

## Pedido literal

> El formulario deja filtrar por fecha, pero el saldo que muestra es el de hoy y no el de la fecha de
> corte que se filtró. Hay que calcular el saldo a la fecha del filtro.

Adjunto (`PagosPasivosFinancieros.docx`, 01/09/2026, usuario CRINCON / CTESORERIA, Plenitud):

> Se hace filtro con fecha de corte del 30/06/2026, sin embargo el dato arrojado corresponde a los
> saldos al corte del 01/09/2026.

Capturas del adjunto:

1. El formulario filtrado del 01/01/2026 al 30/06/2026 muestra el pagaré Banco Caja Social
   E-1023-00001613 (17/02/2026) con un monto de 150.000.000.
2. Un Excel con los movimientos contables de la cuenta 21051001 PAGARES de ese tercero: un haber
   de 300.000.000 (17/02) y seis pagos de 25.000.000 (17/03, 17/04, 15/05, 16/06, 16/07 y 13/08).

Sin historial del ticket: el MCP de tickets no está conectado.

## Descomposición

| Elemento | Contenido |
|---|---|
| **Pedido literal** | "Calcular el saldo a la fecha del filtro" en el formulario Pagos Pasivos Financieros. |
| **Solución implícita** | Sí. Interpretan "Fecha hasta" como fecha de corte y piden que el monto de la grilla sea el saldo a esa fecha. |
| **Objetivo / necesidad** | **No explícito.** Lo más probable: conocer o conciliar el saldo de los pasivos financieros a un cierre (30/06, cierre semestral), contra el mayor contable que adjuntan. No surge que quieran *pagar* contra un saldo histórico. |
| **Contexto y motivo** | Usuario de Tesorería. Compara con el mayor contable de la cuenta de pagarés. Fecha del caso: cierre del 30/06. |
| **Reglas o restricciones citadas** | Ninguna explícita. Hay un supuesto implícito: que "Fecha desde/hasta" es un corte de saldo. |
| **Apertura** | No la dejan. Lo plantean como un error ("no hace el efecto que debería"). |

## Señales de alerta

- **Pide un dato sin decir para qué**: el "saldo a la fecha de corte" es información de consulta o
  conciliación, y el formulario es operativo (seleccionar pasivos, "Importe a pagar", tipo de
  comprobante, talonario, cuenta haber, botón "Pagar").
- **Contradice otro proceso del sistema**: para pagar, el monto que corresponde es el pendiente **hoy**.
  Si la grilla mostrara el saldo al 30/06 (200.000.000), el usuario podría pagar 50.000.000 que ya
  se pagaron en julio y agosto.
- **Cambia el comportamiento para todos**: el pedido modifica lo que ven todos los usuarios de
  Tesorería que usan el formulario para pagar, no solo a quien concilia.
- **Toca datos con impacto contable y de pagos**.
- **Puede no ser un error**: los filtros parecen ser de *fecha del pasivo* (rango de alta), no de
  corte de saldo. El pagaré del 17/02 aparece porque su fecha cae entre 01/01 y 30/06. Funciona como
  filtro, pero la etiqueta invita a la confusión.

## Verificación en el sistema

Constatado en `workspace/PagosPasivosFinancieros.html` (sin VFS ni base):

- **Carga de datos**: "Carga de datos" llama a `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` con `FECHA_DESDE`,
  `FECHA_HASTA`, `NRO_DOCUMENTO_IN` y `COD_CUENTA_IN`. Genera un `FILTRO` (tabla semi) que después lee
  `PROC_GET_SEMI_PAGOS_PASI_JK3`.
- **Grilla `GRILLA_MONTOS`**: columnas Importe a pagar (editable), Monto (`MONTO_PASIVO`), Fecha,
  Cuenta fondo, Tercero, Nro. documento, Comprobante, Leyenda, Concepto y Empresa.
- **Pago**: "Pagar" llama a `PROC_UPD_SEMI_PAGOS_PASI_JK3` con el `FILTRO` y los datos del
  comprobante.
- **Exportar**: exporta tal cual las filas de la grilla. No es un reporte de saldos.
- **Cálculo con el Excel del cliente**: saldo al 30/06 = 300.000.000 − 4 × 25.000.000 =
  **200.000.000**. Saldo al 01/09 = 300.000.000 − 6 × 25.000.000 = **150.000.000**, que es lo que
  muestra el formulario. Coincide con su reclamo.

**Sin verificar** (base no disponible):

- Qué fecha filtran `FECHA_DESDE`/`FECHA_HASTA` dentro de `PROC_LLENAR_SEMI_PAGOS_PAS_JK3`, y cómo
  calcula `MONTO_PASIVO`.
- Si ya existe un reporte o consulta de saldos de pasivos (o un mayor por cuenta y tercero) con fecha
  de corte. El Excel que adjuntan parece salir de una consulta contable existente.

## Alternativas

| # | Alternativa | Qué resuelve | Riesgo / a quién afecta |
|---|---|---|---|
| A | **Lo pedido tal cual**: que el monto de la grilla sea el saldo a "Fecha hasta" | Ven el saldo al corte en esta pantalla | **Alto.** El pago usaría un saldo histórico y habilitaría pagos de más o duplicados. Afecta a todos los usuarios que pagan. Además habría que redefinir qué significa "Fecha desde". |
| B | **Sin desarrollo**: obtener el saldo al corte del mayor o la consulta contable que ya usan (el Excel adjunto) y aclarar que en este formulario las fechas filtran la fecha del pasivo | Conciliación al cierre, sin tocar nada | Bajo. Depende de que esa consulta exista y les alcance. No resuelve la confusión de la etiqueta. |
| C | **Orientada a la necesidad (recomendada)**: una consulta o reporte "Saldos de pasivos financieros a fecha de corte" (por cuenta y tercero, con exportación), separada del formulario de pago | Saldo al cierre para conciliar y reportar | Bajo. No cambia el circuito de pago. |
| D | **Intermedia**: en este formulario, renombrar los filtros ("Fecha del pasivo desde/hasta") y sumar una columna informativa "Saldo al <fecha>" que se vea y se exporte, sin que se use para pagar | Ver los dos saldos en la misma pantalla | Medio. La grilla operativa queda más cargada y es fácil confundir las dos columnas al pagar. |

## Mensaje al cliente

> Hola Carolina, Diego:
>
> Revisamos el caso del pagaré de Banco Caja Social (E-1023-00001613). Con el detalle que nos
> mandaron, el saldo al 30/06/2026 era de $200.000.000 y el actual es de $150.000.000, que es el que
> muestra el formulario.
>
> Les cuento cómo funciona hoy la pantalla: Pagos Pasivos Financieros está pensada para **registrar
> pagos**, así que siempre muestra el saldo pendiente actual. Así se evita pagar montos que ya se
> cancelaron. Los campos "Fecha desde/hasta" filtran **qué pasivos** se listan según su fecha, no la
> fecha a la que se calcula el saldo.
>
> Entendemos que lo que necesitan es **conocer el saldo de los pasivos financieros a una fecha de
> cierre** (en este caso el 30/06) para conciliarlo con contabilidad. Si es así, les proponemos una
> consulta de "saldos de pasivos a fecha de corte", con exportación a Excel, sin cambiar la pantalla
> de pagos. Para confirmarlo:
>
> 1. ¿El saldo a una fecha de corte lo necesitan para consultar o conciliar, o también para registrar
>    pagos con esa fecha?
> 2. ¿Les sirve una consulta aparte, o prefieren verlo en la misma pantalla de pagos como un dato
>    informativo, sin que cambie el importe a pagar?
> 3. ¿Necesitan el saldo por cada pasivo, el total por cuenta y tercero, o ambos?
> 4. Si un pasivo se dio de alta después de la fecha de corte, ¿debe aparecer en la consulta (con
>    saldo cero) o no?
>
> Quedamos atentos.

## Pendiente

- **Cliente (Carolina Rincón / Diego Quintana)**: responder las 4 preguntas del mensaje.
- **Desarrollador**:
  - Con la base disponible, confirmar en `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` qué fecha filtra y cómo
    calcula `MONTO_PASIVO`.
  - Buscar si ya existe un reporte o consulta de saldos de pasivos o un mayor con corte (alternativa B).
  - Si existe, el ticket podría cerrarse con una explicación y, opcionalmente, el renombre de los
    filtros.
