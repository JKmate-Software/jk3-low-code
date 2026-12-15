## Why

Al dar de alta un asiento en `abm/ingreso_asientos`, el campo `Código` sugiere `13` en lugar del próximo correlativo del ejercicio (`519243`): el procedure `PROC_GET_ASIENTO_PROX_CODIGO` consulta `MAX(CODIGO)` sobre la tabla `ASIENTOS_MODELOS` en vez de `ASIENTOS`.

La constraint `UK_ASIENTOS (CODIGO, COD_DATO_EJERCICIO, COD_EMPRESA)` no frena el error — `CODIGO = 13` solo existe en el ejercicio 2, así que la clave `(13, 30, 5)` está libre y el `INSERT` entra limpio: queda un asiento con código 13 dentro del Ejercicio 2026, sin ningún mensaje al usuario. Es una corrupción silenciosa de la numeración contable, que en Honduras es correlativa a partir del asiento de apertura del ejercicio.

## What Changes

- `PROC_GET_ASIENTO_PROX_CODIGO` pasa a calcular `MAX(CODIGO) + 1` sobre `ASIENTOS`, filtrando por ejercicio y empresa. **BREAKING**: incorpora los parámetros de entrada `P_COD_DATO_EJERCICIO` y `P_COD_EMPRESA`, que antes no tenía. Los campos de salida (`ULTIMO`, `PROXIMO`) se mantienen.
- El webservice `getProximoCodigoAsiento` (`COD_METODO_WEBSERVICE` 1008452) recibe esos dos parámetros y los propaga al procedure. **BREAKING** por el mismo motivo.
- `generarProxCodigo()` en `FORM_SCRIPTS` pasa a enviar ejercicio y empresa, y el código se recalcula ante cada cambio de esos combos — vía dos eventos `CHANGE` nuevos sobre los controles `ejercicio` (100202290) y `empresa` (100202289), hoy inexistentes.
- El encabezado se reordena a: `Ejercicio` → `Empresa` → `Código | Fecha` → `Concepto` → `Nro registro`. Es lo que habilita el cálculo: hoy `generarProxCodigo()` corre en `FORM_ONLOADRECORD` justo después de que `FORM_SCRIPTS` limpie ambos combos, así que no hay contexto que pasarle al procedure.
- Se eliminan dos controles del encabezado: el htmlbox `ejercicio_activo` (100202293) y el div espaciador `CONTROL_FORM_10084166` (10084166).
- El control `asiento` (100202288) pasa a titularse `Nro registro`, queda vacío y no editable durante el alta. Deja de llenarse con `getMaxCodAsiento` (`COD_METODO_WEBSERVICE` 10020474), que devolvía `MAX(COD_ASIENTO)` — el máximo actual, no el que le va a tocar al registro. `COD_ASIENTO` lo asigna el trigger `CRE_ASIENTOS` mediante `GEN_ID(GEN_ASIENTOS, 1)` al insertar.

Fuera de alcance, decidido explícitamente: la condición de carrera de `MAX + 1` ante altas simultáneas (la `UK_ASIENTOS` ya la atrapa con error, no corrompe datos); migrar el cálculo a un generador o reserva atómica; el combo `Ejercicio`, que hoy lista los ejercicios no cerrados de todas las empresas sin filtrar por la elegida (`PROC_GET_EJERCICIOS_NO_CERRADOS`); y revisar o corregir asientos ya existentes.

## Capabilities

### New Capabilities

- `ingreso_asientos/numeracion-asiento-por-ejercicio`: cómo se sugiere el código de un asiento nuevo — correlativo a partir del asiento de apertura, acotado al par ejercicio/empresa elegido, y recalculado cuando ese par cambia.
- `ingreso_asientos/encabezado-carga-asiento`: qué datos pide el encabezado del asiento, en qué orden, y cuáles son de solo lectura porque los asigna la base.

### Modified Capabilities

Ninguna. `ingreso_asientos/rendimiento-alta-fila-grilla-detalle` es la única capability ya especificada del formulario y no cambia: este change no toca el comportamiento de `GRILLA_DET_ASIENTOS`.

## Impact

**Código / formulario afectado**

- `JK3-ADA/Forms/1002011628-ingreso_asientos/` (proceso `abm/ingreso_asientos`, tabla `ASIENTOS`).
- `eventos/1002011628-FORM_SCRIPTS.js` — `generarProxCodigo()`.
- `eventos/1002011628-FORM_ONLOADRECORD.js` — deja de invocar `getMaxCodAsiento` en alta.
- Dos eventos `CHANGE` nuevos, sobre los controles `ejercicio` (100202290) y `empresa` (100202289).
- Controles del encabezado tocados: `fecha` (100202286), `concepto` (100202287), `asiento` (100202288), `empresa` (100202289), `ejercicio` (100202290), `ejercicio_activo` (100202293, se elimina), `codigo_asiento` (100202370), `CONTROL_FORM_10084166` (10084166, se elimina). Contenedor padre: `CONTROL_FORM_100202291`.

**Tools MCP para el cambio estructural**

- `mover_control` para el reorden (setear `ORDEN` por otra vía se ignora en silencio).
- `modificar_control` para el título y el responsive (el `titulo` se ignora si se manda suelto, va junto al resto de las propiedades).
- `eliminar_control` para `ejercicio_activo` y `CONTROL_FORM_10084166`.
- `crear_evento_control` para los dos eventos `CHANGE`.
- `agregar_parametro_webservice` y `modificar_webservice` sobre `getProximoCodigoAsiento`.
- `compilar_y_previsualizar` al cerrar la tanda, antes de verificar `form.json`/`form.html`.

**Cambios de BD**

Sin cambios de esquema. Un solo `ALTER PROCEDURE` sobre `PROC_GET_ASIENTO_PROX_CODIGO`, que va a `db-scripts/ingreso_asientos/pendientes/` y requiere respaldo previo del cuerpo actual en `db-scripts/ingreso_asientos/rollback/`.

**Consumidores medidos con `JKMT_DONDE_SE_USA`**

- `PROC_GET_ASIENTO_PROX_CODIGO` → `abm/ingreso_asientos` (`FORM_SCRIPTS`). **Riesgo ALTO**: se le agregan parámetros de entrada. Es el único consumidor, y está dentro de este mismo change.
- `getProximoCodigoAsiento` → `abm/ingreso_asientos` (`FORM_SCRIPTS`). **Riesgo ALTO**: se le agregan parámetros de entrada. Único consumidor, también dentro de este change.
- `getMaxCodAsiento` no se modifica; solo se deja de invocar durante el alta, así que sus otros usos —  si los hubiera — no se ven afectados.

**Dependencias nuevas a declarar en `dependencias.json`**

Ninguna nueva: no se incorpora ningún webservice, browser ni reporte que el formulario no use ya. Por separado, `dependencias/dependencias.json` está hoy vacío pese a que el formulario consume al menos `getProximoCodigoAsiento`, `getMaxCodAsiento`, `getCuentasXCodigo`, `getEjercicioXCodigo`, `PROC_VALIDAR_FECHA_ASIENTO`, `PROC_GET_PROVEEDORES_X_COD`, `PROC_GET_EMPLEADO_X_CODIGO` y `PROC_GET_CLIENTES_X_CODIGO` — regularizarlo excede este change y solo se hace a pedido explícito.
