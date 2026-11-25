# Design

## Context

Para la motivación, ver proposal.md. El filtro de contado está al final del bucle de
`PROC_CONSULTA_ISR_TEPIC`, justo antes del `SUSPEND`. Hoy funciona así:

- cuenta las cuotas activas (`CANT_CUOTAS`) solo si `FECHA < 01/01/2026`;
- deja pasar cualquier contrato con `FECHA >= 01/01/2026`.

Las ventas de 2026 se cargan en JakeMate con la condición de venta 68 "CONTADO CTTO" o 77 "Contado"
(`CANT_PERIODOS_EN_MESES` = 0). Su crédito no tiene cuotas mayores a 0, o tiene una sola.

La versión vigente es el cambio o (tarea 6937). Su cuerpo mide 27.222 caracteres, igual que
`aplicados/20261125-apt-tarea-6937-isr-otorgamiento-al-corte.sql`.

## Goals / Non-Goals

**Goals:**
- Aplicar la regla b a todas las fechas de venta, sin cambiar el criterio.

**Non-Goals:**
- Cambiar importes, columnas o la firma del SP.
- Revisar otras diferencias de enero de 2026. Siguen en la tarea 6951 como análisis.

## Decisions

- **Quitar la condición de fecha en lugar de agregar una regla nueva para 2026.** Hay una sola
  definición de contado, `PLAZO` 0 y 3 cuotas o menos, y vale para cualquier fecha. Se descartó
  usar solo `PLAZO` 0. El comentario original lo explica: la condición de venta 1 migrada también
  da 0 en créditos de 52 cuotas o más. Mantener el tope de cuotas protege igual a las ventas de
  2026.
- **No usar la lista de `COD_CONDICION_VENTA` (68, 77).** El plazo 0 de la condición de venta ya
  identifica el contado. Si aparece una condición de contado nueva, queda cubierta sin tocar el SP.
- **Conteo de cuotas para todas las filas.** Agrega una consulta indexada (`FK_CUOTAS2`) por
  contrato de 2026, alrededor de 250 filas por mes. El costo es despreciable.

## Risks / Trade-offs

- [Una venta de 2026 con plazo 0 y 2 o 3 cuotas reales, de contado en partes, queda fuera] → Es el
  mismo criterio que se acordó para las migradas. Hoy no hay ninguna: el máximo en 2026 es 1 cuota.
- [El panel 913 deja de mostrar contratos que mostraba] → Es el efecto buscado.

## Migration Plan

1. Rollback del SP vigente a `rollback/`.
2. Aplicar el script en tepic-prod, con el ok del desarrollador.
3. El desarrollador corre el SP para enero de 2026 y para 2025 y compara los resultados.

Para volver atrás, se aplica el rollback.
