# rango-cuotas-emision Specification

## Purpose

Define cómo el usuario de Emisión de Chequeras (`abm/EmisionChequera`) elige qué cuotas entran en la emisión (rango de vencimientos, exclusión de morosos y fecha de los comprobantes) y qué le muestra la pantalla para que entienda con qué valores se emite.

## Requirements

### Requirement: Solo controles que llegan a la emisión
El formulario SHALL mostrar únicamente controles cuyo valor llega a `PROC_GENCUPONES_EMITIRFECHA`; los demás quedan con `ACTIVO = 0`. La solapa `TabRangosFechas` está siempre visible.

#### Scenario: Pantalla al abrir
- **WHEN** el usuario abre `abm/EmisionChequera`
- **THEN** no se renderizan `checkCantidadMeses`, `txtCantMesesEmitir`, `ucFechaHasta`, `ChkGeneraCheques` ni la solapa `TabChequeras` con sus campos (`txtCantMesesAEmitir`, `txtCantMesesAdeudadosAtrasados`, `txtCantMesesAdeudadosParaAtrasEmitir`, `ucFechaSinCuotasImpagasDesde`, `ucFechaCantMesesAdeudadosAtrasados`, `ucFechaCantMesesAdeudadosParaAtrasEmitir`, `ucFechaCantMesesAEmitir`), y se ve `TabRangosFechas` con sus campos

#### Scenario: Emisión sin cambios de parámetros
- **WHEN** el usuario emite con los valores por defecto
- **THEN** `PROC_GENCUPONES_EMITIRFECHA` recibe `FECHA_GENERACION` = hoy, `FECHA_DESDE` = hoy, `FECHA_HASTA` = hoy + 1 mes y `DESDE_FECHA_IMPAGA` = 18/04/2000, igual que antes del cambio

### Requirement: Rango de vencimientos con cantidades y fecha
"Meses de deuda atrasada a incluir" SHALL calcular "Cuotas con vencimiento desde" como hoy menos esos meses, y "Meses a emitir hacia adelante" SHALL calcular "Cuotas con vencimiento hasta" como hoy más esos meses. Cada cantidad recalcula solo su propia fecha. Las fechas son editables y se envían como se ven (`FECHA_DESDE` y `FECHA_HASTA`).

#### Scenario: Incluir deuda atrasada
- **WHEN** hoy es 15/12/2026 y el usuario pone 3 en "Meses de deuda atrasada a incluir"
- **THEN** "Cuotas con vencimiento desde" muestra 15/09/2026 y "Cuotas con vencimiento hasta" no cambia

#### Scenario: Fecha escrita a mano
- **WHEN** el usuario escribe 31/12/2026 en "Cuotas con vencimiento hasta" y después cambia "Meses de deuda atrasada a incluir"
- **THEN** "Cuotas con vencimiento hasta" sigue en 31/12/2026 y se envía como `FECHA_HASTA`

#### Scenario: Cliente que debe tres meses
- **WHEN** el usuario carga el cliente en `TXTCLIENTE`, "Cuotas con vencimiento desde" 01/10/2026 y "Cuotas con vencimiento hasta" 31/12/2026, y emite
- **THEN** el cupón del cliente lleva sus cuotas impagas y sin emitir que vencen entre esas fechas, y no se generan cuotas con vencimiento posterior al 31/12/2026

### Requirement: Etiquetas que describen la emisión
Cada control que llega a la emisión SHALL tener una etiqueta que diga qué hace en ella, y cada cantidad SHALL verse en la misma columna que la fecha que calcula.

#### Scenario: Etiquetas en pantalla
- **WHEN** el usuario abre `abm/EmisionChequera`
- **THEN** ve `ucFechaGeneracion` "Fecha de los comprobantes", `txtCantMesesAdeudadosParaAtrasEmitirRangoFecha` "Meses de deuda atrasada a incluir", `ucFechaCantMesesAdeudadosParaAtrasEmitirRangoFecha` "Cuotas con vencimiento desde", `txtCantMesesEmitrRangoFecha` "Meses a emitir hacia adelante", `ucFechaCantMesesEmitrRangoFecha` "Cuotas con vencimiento hasta" y `ucFechaSinCuotasImpagasDesdeRangoFecha` "Excluir clientes con impagas vencidas hasta"

#### Scenario: Ninguna fecha sin nombre
- **WHEN** el usuario abre la solapa `TabRangosFechas`
- **THEN** no hay ningún campo con la etiqueta "Fecha" sola, y debajo de cada cantidad está la fecha que calcula

### Requirement: Aviso de qué hace la emisión
`TabRangosFechas` SHALL mostrar un aviso (HTMLBOX `CONTROL_FORM_111121331`) que diga que entran las cuotas impagas y sin emitir con vencimiento entre "desde" y "hasta", que la emisión también genera cuotas hasta la fecha "hasta", y que sin cliente cargado aplica a todos los clientes de los filtros.

#### Scenario: Aviso visible
- **WHEN** el usuario abre la solapa `TabRangosFechas`
- **THEN** ve el aviso con esas tres aclaraciones

### Requirement: Fecha de los comprobantes independiente del período
`ucFechaGeneracion` SHALL arrancar en la fecha de hoy y no cambiar al elegir un período en `ddlcodPerEmision`.

#### Scenario: Elegir período
- **WHEN** el usuario elige un período en `ddlcodPerEmision`
- **THEN** "Fecha de los comprobantes" conserva su valor y no aparece ningún error en la consola
