# Tasks

Todo se hace en plenitud-prod (`firebird-clientes`, `base: "plenitud-prod"`), por la excepción vigente hasta el 31/12/2026.
Scripts en `db-scripts/PLENITUD_FACTURA_FE190_T74068/otras-bases/`. El que escribe se muestra completo y requiere el ok del
desarrollador.

## 1. Preparación

- [x] 1.1 Confirmar con el desarrollador que la contadora de Plenitud está avisada del cambio de base gravada en el Libro IVA
  Compras de abril de 2026. Verificación: confirmación explícita.
- [x] 1.2 Correr `plenitud-prod-01-controles.sql` y guardar el resultado en el scratchpad. Es el estado previo. Verificación: C1 a C3
  dan los valores "Antes" del script, y C5, 0 filas.

## 2. Corrección

- [x] 2.1 Con el ok del desarrollador, aplicar `plenitud-prod-02-corregir-factura.sql`. Rollback:
  `plenitud-prod-03-rollback-factura.sql`. Verificación: devuelve `TOTAL_FACTURA` 7387121 y `PENDIENTE_CUOTA` 6713782.

## 3. Verificación

- [x] 3.1 Repetir el script 01. Verificación: C1 a C3 dan los valores "Después", `TOTAL` es igual a `MONTO_CREDITO` y C4 no cambió.
- [x] 3.2 Verificación manual: Plenitud carga el pago por 6.713.782 y el desarrollador confirma que en Imputación de comprobantes de
  compras no queda nada sin imputar. Verificación: C3 muestra la cuota en 0 y C5 da 0 filas. (Testing automatizado con Playwright no
  aplica: no se toca ningún formulario.)

## Workflow follow-up

- Abrir una tarea por la causa del neto mal grabado y la factura 0-0000-AA117539.
