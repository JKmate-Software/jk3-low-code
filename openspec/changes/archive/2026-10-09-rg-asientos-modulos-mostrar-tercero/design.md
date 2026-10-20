## Context

`abm/asientos_modulos` (1111111530) es un ABM sobre `ASIENTOS_MODULOS` (PK `COD_ASIENTO`). El origen del
asiento ya está en el registro: `COD_COMPROBANTE_PROVEEDOR` (compras) o `COD_TALONARIO` + `NRO_COMPROBANTE`
(ventas); en DESARROLLO no hay asientos con ambos. `FORM_ONLOADRECORD` ya recibe `row` (con claves en el
casing propio del ABM, p. ej. `row.nrO_COMPROBANTE`) y `FORM_ONLOAD` copia `ABMForm.clave` a `#codAsiento`.
La resolución del tercero ya existe dentro de `PROC_GET_ASIENTOS_MODULOS` (reporte), que no se reutiliza
(ver proposal.md).

## Goals / Non-Goals

**Goals:**
- Una sola llamada liviana por registro cargado.
- Cero impacto en el guardado y en los demás SPs/webservices del formulario.

**Non-Goals:**
- Mostrar el tercero en la grilla de detalle o en el reporte `reporteAsientoModulos`.
- Precompiladores/variantes por cliente: el título "CUIT/NIT" es fijo para todas las instalaciones.

## Decisions

1. **SP nuevo `PROC_GET_TERCERO_X_ASIENTO_MOD`** (30 caracteres, dentro del límite de 31) en vez de
   ampliar `PROC_GET_TERCER_X_ASIMOD` o reusar `PROC_GET_ASIENTOS_MODULOS`: no toca consumidores
   existentes (contabilidad, reporte). Parámetro `P_COD_ASIENTO_MODULO` (prefijo `P_` por convención) y
   contrato `RESULTADO`/`MENSAJE_ERROR` porque lo invoca directo un webservice. Siempre `SUSPEND` de una
   fila. Prioridad proveedor > cliente, igual a la del SP del reporte. `SELECT FIRST 1` en el join a
   `COMPROBANTES` por si talonario+número no fuera único. Script:
   `db-scripts/asientos_modulos/pendientes/PROC_GET_TERCERO_X_ASIENTO_MOD.sql`.
2. **Webservice** con el nombre exacto del SP (convención JK3), creado con
   `crear_webservice_desde_procedure` (crea y linkea en una llamada). Antes de escribir el JS, confirmar
   con `consultar_parametros_webservice` el nombre registrado del parámetro (puede no coincidir con la firma).
3. **Controles** `TEXT` nuevos dentro de `CONTROL_FORM_10084194`, sin `CAMPO`, deshabilitados:
   `terceroAsiento` (`RESPONSIVE` `col-md-6`) y `documentoTercero` (`col-md-4`), ubicados después de
   `comprobanteProveedor` según el mockup de la tarea. Sin `CAMPO` el ABM no los incluye en
   insert/update.
4. **JS**: función `mostrarTerceroAsiento(codAsiento)` en `FORM_SCRIPTS` (las funciones van solo en
   `SCRIPT`); `FORM_ONLOADRECORD` la llama con el código del registro, o la llama sin código para
   ocultar. El código se toma de `row` (clave de `COD_ASIENTO` en el casing del ABM, a confirmar en la
   implementación con `console.log(row)`, con `ABMForm.clave` como respaldo). La función primero limpia
   valores y oculta los contenedores de ambos controles (evita arrastrar datos del registro anterior),
   luego invoca `WebserviceJKMT.Ejecutar`, valida que la respuesta no esté vacía antes de `res[0]`, y
   solo si `RESULTADO = 1` y `TERCERO` tiene valor setea valores y textos de label según `TIPO_TERCERO`
   y muestra. Ante error del webservice queda oculto (es un dato informativo; no se interrumpe al
   usuario con `BSAlert`). DOM solo con jQuery; los selectores exactos del contenedor y del label se
   toman de `form.html` tras compilar. `FORM_ONLOAD` también llama `mostrarTerceroAsiento(ABMForm.clave)`
   (agregado en la prueba manual: abriendo por URL los controles no aparecían solo desde
   `FORM_ONLOADRECORD`); como ambos eventos piden lo mismo, el resultado no depende de su orden. Los
   controles se deshabilitan por JS porque el esquema de propiedades no tiene una de "deshabilitado".

## Risks / Trade-offs

- [Llamada extra por registro cargado] → SP de una fila por PK, costo despreciable.
- [Respuesta asincrónica de un registro anterior pisando al actual al navegar rápido] → la función
  descarta la respuesta si el código ya no coincide con el registro cargado.
- [Casing de las claves de `row` incierto] → verificación en implementación; respaldo `ABMForm.clave`.

## Migration Plan

Aplicar el script (con confirmación, vía `jkmate-apply`), crear el webservice, controles y JS, compilar.
Rollback: eliminar los dos controles, revertir los `.js` y desvincular el webservice; el SP puede quedar
(no lo usa nadie más).
