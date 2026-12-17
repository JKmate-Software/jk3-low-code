# Design

## Context

Ver el motivo en proposal.md. Lo que condiciona la solución:

- El saldo disponible está solo en `SALDOS_A_FAVOR_PROV.SALDO`. La tabla no tiene triggers de actualización.
- `PERIODOS_CERRADOS` cierra fondos y compras de 2025. El documento es del 19/09/2025, así que ni él ni su asiento se deben tocar.
- plenitud-prod admite escritura directa hasta el 31/12/2026, con ok del desarrollador en cada ejecución.

## Goals / Non-Goals

**Goals:**

- Que el documento siga en el sistema sin saldo disponible.

**Non-Goals:**

- Ajustar la cuenta corriente o la contabilidad del proveedor.

## Decisions

### D1. Poner `SALDO` en 0 y conservar `MONTO`

`MONTO` guarda el valor original y `SALDO` lo que falta usar. Alternativas descartadas:

- Borrar la fila: se pierde el rastro de que hubo un saldo.
- Registrar una devolución de saldo a favor: genera un movimiento de fondos y un asiento por dinero que no se devolvió.
- Revertir el documento: el cliente pidió que continúe.

### D2. Un `UPDATE` con el valor anterior en la condición

Si el saldo se usó antes de aplicar, no actualiza nada. El valor anterior está en el script de rollback.

## Risks / Trade-offs

- **[El cliente espera que también baje en la cuenta corriente]** -> Se confirma con él antes de aplicar (tarea 1.1). Si lo necesita,
  la contadora define el ajuste y se revisa el alcance.
- **[Un control de consistencia compara el saldo con lo imputado]** -> Puede informar este documento, porque queda en 0 sin
  imputaciones. Es lo esperado.

## Migration Plan

1. Correr los controles (01) y guardar el resultado.
2. Con el ok del desarrollador, aplicar 02 y repetir 01.
3. Para revertir: 03.
