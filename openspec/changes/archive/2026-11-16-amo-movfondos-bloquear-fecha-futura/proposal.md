**Tarea JKmate:** #6780 -- Movimientos de Fondos y V2: bloquear grabación con fecha posterior a hoy
**Ticket JKmate:** #75136 -- Ajuste en la digitación de egresos

## Why

Plenitud grabó en Movimientos de Fondos un egreso el 21/10/2026 con fecha de 2032. Cuando el talonario
permite editar la fecha (`TALONARIOS.EDITAR_FECHA`), la única validación de `FECHA` antes de grabar es que
no esté vacía, y ni la base ni los triggers de `MOVIMIENTOS_FONDOS` controlan nada más. Soporte confirmó con
el cliente que ningún movimiento de fondos puede tener fecha futura.

## What Changes

- `abm/movimientosfondos` y `abm/movimientosfondosV2`: en la validación previa a grabar
  (`DatosValidosParaGrabar()` del evento `FORM_SCRIPTS`), si `FECHA` es posterior a la fecha actual
  (comparación por día) se muestra `BSAlert("La fecha del movimiento no puede ser posterior a la fecha
  actual.")` y no se graba.
- Es un bloqueo, sin opción de confirmar. Aplica a todos los tipos de comprobante de Fondos (egresos,
  ingresos, transferencias, etc.).
- Las fechas de hoy o anteriores se graban igual que hoy. La `FECHA` vacía sigue con el mensaje actual.
- El modal de Movimiento de Fondos que se abre desde `abm/pagoaproveedores` usa `abm/movimientosfondos` y
  queda cubierto sin cambios propios.

## Capabilities

### New Capabilities
- `movimientos_fondos/fecha-movimiento-no-futura`: los formularios de carga de movimientos de fondos no
  permiten grabar un movimiento con fecha posterior a la fecha actual.

### Modified Capabilities
<!-- Ninguna: movimientos_fondos/busqueda-cuenta-fondos y movimientos_fondos/recibo-fiscal-honduras no cambian. -->

## Impact

**Código / formularios afectados**
- `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js` (`DatosValidosParaGrabar`).
- `JK3-ADA/Forms/1126613965-movimientosfondosV2/eventos/1126613965-FORM_SCRIPTS.js` (`DatosValidosParaGrabar`).
- Indirecto, sin cambios propios: `abm/pagoaproveedores` (abre `abm/movimientosfondos` como modal).
- Fuera de alcance: `abm/ModificarMovimientoFondo` (1111210266), la corrección de los movimientos ya grabados
  con fecha futura y la configuración `TALONARIOS.EDITAR_FECHA`.
- Coordinación: el change activo `ap-movfondos-concepto-sin-default-y-fecha-carga` modifica el mismo
  `1002011621-FORM_SCRIPTS.js` (solo le queda la task 4.1, de Playwright). La edición parte de la versión
  vigente en la BD, que ya incluye sus cambios.

**Tools MCP para el cambio estructural**
- Ninguna tool de estructura: solo se edita el código de un evento existente (`FORM_SCRIPTS`), con Edit
  sobre el `.js` montado.
- `compilar_y_previsualizar` de cada formulario.

**Cambios de BD**
- Sin cambios de esquema ni de SPs. No hay scripts en `db-scripts/`.

**Consumidores de objetos modificados (`JKMT_DONDE_SE_USA`)**
- No aplica: el change no modifica ningún SP, webservice, browser ni reporte.

**Dependencias a declarar en `dependencias.json`**
- Ninguna.
