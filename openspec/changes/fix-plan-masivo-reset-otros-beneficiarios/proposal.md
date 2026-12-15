## Why

Al aplicar un cambio de plan masivo sobre varios beneficiarios seleccionados de una solicitud en el
formulario `actualizacionImporteSolicitudesPlanes`, solo el último beneficiario procesado por el
stored procedure `PROC_ACT_PLAN_MASIVO_SS` queda con el plan nuevo aplicado — el resto vuelve a
quedar con el plan anterior y, en consecuencia, su cuota tampoco se recalcula con el plan
correspondiente. El proceso debe aplicar el cambio de plan (y habilitar el recálculo de cuota
correcto) a todos los beneficiarios seleccionados, no solo a uno.

## What Changes

- Corregir `PROC_ACT_PLAN_MASIVO_SS`: sacar la llamada a `EXECUTE PROCEDURE
  PROC_COPIAR_CUOTAPER_A_TEMPO(:COD_CONFIGURACION)` de adentro del loop `FOR` que itera un
  beneficiario seleccionado por vuelta, y ejecutarla una única vez por cada `COD_CONFIGURACION`
  distinto involucrado en la selección, antes de aplicar los `UPDATE` de plan por beneficiario.
- No se modifica la firma del procedure (mismos parámetros de entrada/salida) ni el JS de eventos del
  formulario — el bug es exclusivamente de lógica SQL interna.

## Capabilities

### New Capabilities

- `actualizacionImporteSolicitudesPlanes/cambio-plan-masivo-beneficiarios`: comportamiento esperado
  del cambio de plan masivo — debe aplicarse a todos los beneficiarios seleccionados de la solicitud,
  no solo al último procesado.

### Modified Capabilities

(ninguna — es la primera spec de este formulario en el repo)

## Impact

- **Código/formulario afectado**: `PROC_ACT_PLAN_MASIVO_SS` (stored procedure Firebird), usado
  exclusivamente por el botón `btnCambiarPlan` (evento `CONTROL_FORM_111747170_CLICK`) del formulario
  `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes/`. Verificado con
  `JKMT_DONDE_SE_USA('PROC_ACT_PLAN_MASIVO_SS', NULL, NULL, NULL)`: un solo consumidor, este mismo
  control — sin otros formularios/webservices/browsers/reportes que lo llamen. Riesgo: **MEDIO**
  (cambia solo lógica interna, misma firma de parámetros y resultado).
- **Tools MCP**: ninguna — no se modifican controles ni eventos del formulario, solo el cuerpo del SP.
- **Cambios de BD**: sí — `CREATE OR ALTER PROCEDURE PROC_ACT_PLAN_MASIVO_SS` con el loop corregido.
  El script se escribe en
  `db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/` a la espera de confirmación
  explícita del desarrollador antes de aplicarse.
- **Dependencias nuevas**: ninguna — no se linkea ningún webservice/browser/reporte nuevo al
  formulario.
