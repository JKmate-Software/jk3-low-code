**Tarea JKmate:** #6181 -- Pagos pasivos financieros: exigir y prohibir tercero y centro de costo en cuentas del debe y del haber

## Why

En `pagos_pasivos_financieros` la configuración contable de la cuenta (centro de costo y tercero) se respeta a medias: en el DEBE solo se **prohíbe** cargar lo que la cuenta no admite, pero no se **exige** lo que la cuenta pide; y en el HABER directamente no se puede cargar ni tercero ni centro de costo, por lo que el renglón haber se graba siempre sin esos datos aunque la cuenta los requiera. El resultado son movimientos de fondos con imputaciones incompletas respecto de lo que configuró el operador.

## What Changes

- Reglas únicas de validación, iguales para DEBE y HABER, validadas en el SP (en este orden de evaluación):
  1. Cuenta con `CUENTAS.ASIGNA_CENTRO_COSTO = 1` sin centro de costo → error "La cuenta requiere centro de costo".
  2. Cuenta con `ASIGNA_CENTRO_COSTO = 0` con centro de costo → error (ya existe en el debe).
  3. Más de un tercero cargado → error "Solo puede asignar un tercero".
  4. Tercero de un tipo no habilitado en la cuenta → error (ya existe en el debe).
  5. Cuenta con algún `CUENTAS_FONDOS.ASIGNA_CUENTA_CLIENTE/PROVEEDOR/EMPLEADO = 1` sin tercero → error "La cuenta requiere tercero".
- DEBE (`btnAgregar` → `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE`): se agregan las reglas 1, 3 y 5 (las 2 y 4 ya existen), sin cambio de firma.
- HABER (`BTN_PAGAR` → `PROC_UPD_SEMI_PAGOS_PASI_JK3`): **cinco parámetros de entrada nuevos** (`COD_SUCURSAL_HABER`, `COD_CENTRO_COSTO_HABER`, `COD_CLIENTE_HABER`, `COD_PROVEEDOR_HABER`, `COD_EMPLEADO_HABER`), reglas 1 a 5 aplicadas contra `COD_CUENTA_HABER` antes de generar el movimiento, tercero grabado en el renglón HABER de `DET_MOVIMIENTOS_FONDOS` e `IMPUTACIONES_DET_FONDOS` del renglón haber cuando hay centro de costo.
- Bloque de pago (`CONTROL_FORM_111749714`): controles nuevos de sucursal, centro de costo y tercero (cliente/proveedor/empleado) del haber, con mostrar/ocultar de terceros según la cuenta y filtro de centro de costo por sucursal, igual que en el panel del debe.
- La sucursal sirve solo para filtrar el centro de costo; no es obligatoria ni se valida.
- **Cambio de comportamiento visible**: se respeta lo configurado aunque la cuenta sea de fondos (`ES_FONDOS = 1`). En DESARROLLO 842 de 883 cuentas tienen `ASIGNA_CENTRO_COSTO = 1`, incluidas cajas y bancos, así que muchos pagos pasan a exigir centro de costo en el haber.

## Capabilities

### New Capabilities
- `pagos_pasivos_financieros/validacion-tercero-centro-costo`: exigencia y prohibición de tercero y centro de costo según la configuración de la cuenta, en las cuentas del debe y en la cuenta del haber del pago de pasivos financieros, y la grabación de esos datos en el renglón haber del movimiento.

### Modified Capabilities
(ninguna — no hay spec previa de `pagos_pasivos_financieros` en `openspec/specs/`)

## Impact

**Formulario afectado**
- `JK3-ADA/Forms/111741393-pagos_pasivos_financieros/` (proceso `111741393`, `abm/pagos_pasivos_financieros`).
- Eventos existentes a modificar: `BTN_PAGAR_CLICK`, `SELTIPOCOMPROBANTE_ONSELECTITEM`, `FORM_SCRIPTS` (funciones auxiliares nuevas).
- Eventos nuevos: `selCuenta` ONSELECTITEM, sucursal del haber ONSELECTITEM, CLICKBUSCAR/CLICKLIMPIAR de los tres terceros del haber.

**Tools MCP para el cambio estructural**
- `crear_control` (en `CONTROL_FORM_111749714`): select de sucursal, select de centro de costo, búsquedas de cliente/proveedor/empleado y sus tres campos ocultos del haber.
- `crear_evento_control` para los eventos nuevos; edición directa del `.js` para los eventos existentes.
- `agregar_parametro_webservice` sobre `PROC_UPD_SEMI_PAGOS_PASI_JK3` (5 parámetros).
- `compilar_y_previsualizar` al cierre de cada tanda.

**Cambios de BD** (sin cambios de esquema: no hay tablas, columnas ni índices nuevos)
- `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE`: solo lógica interna, misma firma.
- `PROC_UPD_SEMI_PAGOS_PASI_JK3`: agrega 5 parámetros de entrada + lógica interna.
- Scripts en `db-scripts/pagos_pasivos_financieros/pendientes/`, ejecutados solo con confirmación explícita del desarrollador.

**Consumidores de los objetos modificados** (`JKMT_DONDE_SE_USA`, por procedimiento y por webservice)
- `abm/pagos_pasivos_financieros` · `BTN_PAGAR` / `BTN_PAGAR_CLICK` (riesgo **ALTO**): llama al webservice `PROC_UPD_SEMI_PAGOS_PASI_JK3`, cuyo SP agrega 5 parámetros de entrada. Es el único consumidor y se actualiza dentro de este mismo change (webservice + evento); el SP y el webservice deben publicarse juntos.
- `abm/pagos_pasivos_financieros` · `btnAgregar` / `BTNAGREGAR_CLICK` (riesgo **MEDIO**): llama al webservice `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE`, que cambia solo lógica interna (nuevas validaciones que pueden rechazar cargas que hoy se aceptan).
- No aparecen consumidores en otros formularios, browsers ni reportes.

**Dependencias nuevas en `dependencias.json`**
- Ninguna. Se reutilizan los browsers ya linkeados `GET_CLIE_X_NOM_O_DOC`, `browproveedor` y `browempleados` y el webservice ya linkeado `PROC_GET_CTA_FONDOS_XUSUCTA_JK3`.
