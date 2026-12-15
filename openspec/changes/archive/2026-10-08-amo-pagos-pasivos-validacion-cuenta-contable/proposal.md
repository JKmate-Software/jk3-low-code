**Tarea JKmate:** #6256 -- Pagos pasivos financieros: mostrar/ocultar terceros y centro de costo con PROC_GET_CUENTA_FONDO_X_CODIGO, exigir cuenta contable y revalidar el debe al pagar
**Ticket JKmate:** #74833

## Why

Es un ajuste sobre la tarea #6181 (change archivado `2026-09-28-amo-pagos-pasivos-tercero-centro-costo`). En `pagos_pasivos_financieros`, el debe y el haber deciden qué terceros mostrar consultando `PROC_GET_CTA_FONDOS_XUSUCTA_JK3`. Ese SP no devuelve filas si la cuenta es de fondos y el usuario no tiene caja abierta, o si la cuenta no tiene cuenta contable. En esos casos el JS no hace nada y los terceros quedan visibles u ocultos según la cuenta anterior, lo que da un comportamiento errático.

Además:
- Una cuenta sin cuenta contable se puede usar sin que se aplique ninguna regla de centro de costo.
- `PROC_UPD_SEMI_PAGOS_PASI_JK3` no revalida los renglones del debe al pagar. Un renglón cargado antes del cambio, o cuya cuenta cambió de configuración entre Agregar y Pagar, se graba sin tercero o sin centro de costo. Como la imputación usa `INNER JOIN CENTROS_COSTOS`, en ese caso se omite sin aviso.

## What Changes

- **Debe y haber consultan `PROC_GET_CUENTA_FONDO_X_CODIGO`** en lugar de `PROC_GET_CTA_FONDOS_XUSUCTA_JK3`. Ese SP no depende de caja ni de usuario. Con su resultado:
  - cada tercero (cliente / proveedor / empleado) se muestra solo si su `ASIGNA_CUENTA_*` es 1 (un nulo cuenta como 0);
  - sucursal y centro de costo se muestran solo si `ASIGNA_CENTRO_COSTO` es 1; si no, se ocultan y se limpian. Esto es nuevo para los dos paneles.
- **Cuenta sin cuenta contable** (el SP no devuelve filas): se muestra un `BSAlert` con "La cuenta no tiene cuenta contable asociada" y se limpia la cuenta elegida (`selCuentasFondos` en el debe, `selCuenta` en el haber).
- **Regla 0 en los SPs**, evaluada antes de las reglas 1–5 en `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` y en `PROC_UPD_SEMI_PAGOS_PASI_JK3`: una cuenta sin cuenta contable devuelve `RESULTADO = 0` y "La cuenta no tiene cuenta contable asociada". Desaparece la excepción de la decisión D2 anterior, que no aplicaba las reglas 1 y 2 cuando no había cuenta contable.
- **`PROC_UPD_SEMI_PAGOS_PASI_JK3` revalida al pagar todas las cuentas del movimiento**: la cuenta del haber y cada renglón de `SEMI_PAGOS_CUENTAS_PASIVOS_DEBE` del `FILTRO`. Aplica las reglas 0 a 5 y, en el debe, informa en el mensaje qué cuenta falló. Todo esto ocurre antes de `GEN_ID(GEN_MOVIMIENTOS_FONDOS)`, así que un rechazo no consume numeración ni graba nada.
- Ninguno de los dos SPs cambia de firma ni de `RETURNS`.
- **Cambio de comportamiento visible:** un pago que hoy pasa con un renglón del debe inconsistente (cargado antes de #6181 o con la configuración de la cuenta modificada después) pasa a ser rechazado.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `pagos_pasivos_financieros/validacion-tercero-centro-costo`: cambia de la siguiente forma.
  - Se agrega la regla 0 (cuenta contable obligatoria) y se elimina la excepción para cuentas sin cuenta contable.
  - Al pagar se revalidan también los renglones del debe.
  - La UI del debe y del haber muestra u oculta terceros y centro de costo según `PROC_GET_CUENTA_FONDO_X_CODIGO`, sin depender de la caja, y rechaza en la UI una cuenta sin cuenta contable.

## Impact

**Formulario afectado**
- `JK3-ADA/Forms/111741393-pagos_pasivos_financieros/` (proceso `111741393`, `abm/pagos_pasivos_financieros`).
- Eventos existentes que se editan:
  - `SELCUENTASFONDOS_ONSELECTITEM`: su lógica pasa a una función de `FORM_SCRIPTS`.
  - `FORM_SCRIPTS`: se reemplaza `mostrarTercerosHaber()` y se agrega la función del debe.
  - `selCuenta_ONSELECTITEM`: se ajusta la llamada si cambia la firma de la función.
- No hay controles nuevos.

**Tools MCP para el cambio estructural**
- `linkear_webservice_formulario`: linkea `PROC_GET_CUENTA_FONDO_X_CODIGO` (`COD_METODO_WEBSERVICE` 111121275) al formulario.
- Los eventos existentes se editan directamente en su `.js`.
- `compilar_y_previsualizar` al cierre.

**Cambios de BD** (sin cambios de esquema; los scripts van en `db-scripts/pagos_pasivos_financieros/pendientes/`)
- `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE`: se agrega la regla 0. Misma firma.
- `PROC_UPD_SEMI_PAGOS_PASI_JK3`: se agregan la regla 0 en el haber y la revalidación de los renglones del debe (`FOR SELECT`). Misma firma.

**Consumidores de los SPs modificados** (relevados con `JKMT_DONDE_SE_USA`; los dos SPs solo cambian lógica interna, sin tocar la firma):

| SP | Consumidor | Riesgo | Detalle |
|---|---|---|---|
| `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` | `abm/pagos_pasivos_financieros` (webservice `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE`, evento `BTNAGREGAR_CLICK`, control `btnAgregar`) | MEDIO | Pasa a rechazar cuentas sin cuenta contable. |
| `PROC_UPD_SEMI_PAGOS_PASI_JK3` | `abm/pagos_pasivos_financieros` (webservice `PROC_UPD_SEMI_PAGOS_PASI_JK3`, evento `BTN_PAGAR_CLICK`, control `BTN_PAGAR`) | MEDIO | Pasa a rechazar pagos con renglones del debe inconsistentes o con una cuenta del haber sin cuenta contable. |

Para `PROC_UPD_SEMI_PAGOS_PASI_JK3` la búsqueda devolvió dos filas del mismo evento: la versión anterior y la actual del SSQL, con 9 y 14 parámetros. No hay otros formularios, browsers ni reportes que los usen.

**Dependencias nuevas a declarar en `dependencias.json`**
- `PROC_GET_CUENTA_FONDO_X_CODIGO`, mediante `linkear_webservice_formulario`.
- `PROC_GET_CTA_FONDOS_XUSUCTA_JK3` queda linkeado aunque este formulario deja de usarlo.
