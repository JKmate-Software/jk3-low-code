## Purpose

Define el comportamiento esperado del cambio de plan masivo sobre los beneficiarios seleccionados de
una solicitud en `actualizacionImporteSolicitudesPlanes`, para que el nuevo plan quede aplicado a
todos los beneficiarios seleccionados y no solo al último procesado.

## ADDED Requirements

### Requirement: Cambio de plan masivo aplica a todos los beneficiarios seleccionados
Al ejecutar `PROC_ACT_PLAN_MASIVO_SS` con una `SESION` que tiene más de un beneficiario con
`SELECCION = 1` en `TEMP_VARIABLES_SERV_SOC`, el `COD_PLAN_NUEVO` (y el `COD_EXPRESION` asociado al
plan nuevo) SHALL quedar aplicado en la tabla `_TEMP` correspondiente
(`CONFIG_CUO_PER_SERV_ADIC_TEMP` / `CONFIG_CLIENTE_SERV_ADIC_TEMP` / `CONFIG_CUOTA_PER_CLI_TEMP`,
según corresponda) para **cada uno** de los beneficiarios seleccionados, sin importar el orden en
que el procedure los procese ni cuántos beneficiarios distintos compartan el mismo
`COD_CONFIGURACION`.

#### Scenario: Selección de múltiples beneficiarios de la misma solicitud
- **WHEN** el usuario selecciona 3 beneficiarios de la misma solicitud (mismo `COD_CONFIGURACION`)
  en `GRILLA_DATOS_PLANES`, elige un plan nuevo en `selCambiarPlan` y ejecuta `btnCambiarPlan`
  (evento `CONTROL_FORM_111747170_CLICK`, que llama a `PROC_ACT_PLAN_MASIVO_SS`)
- **THEN** los 3 beneficiarios quedan con `COD_PLAN_NUEVO` (y `COD_EXPRESION`) seteado al plan
  elegido en su fila `_TEMP` correspondiente — ninguno conserva el plan anterior

#### Scenario: Beneficiarios de distintas solicitudes en la misma corrida
- **WHEN** la selección incluye beneficiarios de más de un `COD_CONFIGURACION` distinto
- **THEN** el procedure SHALL aplicar el `COD_PLAN_NUEVO` a los beneficiarios seleccionados de cada
  `COD_CONFIGURACION` sin que el procesamiento de una solicitud sobrescriba el resultado ya aplicado
  a beneficiarios de otra solicitud

### Requirement: El recálculo de cuota refleja el plan nuevo para todos los beneficiarios afectados
Después de un cambio de plan masivo exitoso, al ejecutar el recálculo de valores
(`PROC_ACT_PRECIOS_TEMP_VAR_MASIV`, disparado por `btnRecalcularValoresAfiliados`) el importe nuevo
calculado SHALL basarse en el `COD_EXPRESION` del plan nuevo para **todos** los beneficiarios
seleccionados en el cambio de plan, no solo para el último procesado por
`PROC_ACT_PLAN_MASIVO_SS`.

#### Scenario: Recalcular valores luego de un cambio de plan masivo
- **WHEN** se ejecuta "Recalcular valores" después de un cambio de plan masivo sobre varios
  beneficiarios de la misma solicitud
- **THEN** el `IMPORTE_NUEVO` de cada uno de esos beneficiarios se calcula usando la expresión del
  plan nuevo elegido, no la del plan anterior
