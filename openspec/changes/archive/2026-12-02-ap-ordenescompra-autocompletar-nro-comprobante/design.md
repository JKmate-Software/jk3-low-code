# Design

## Context

Hoy hay tres mecanismos independientes en
`JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js`:

- `PRJ_PLENITUD` (líneas ~124-142): tres `.blur` que hacen `slice(-1/-4/-8)`. Trunca valores más largos
  y completa letras con `0` adelante antes del `slice`.
- `completarCerosHonduras` (~145-158): `.blur` 3-3-8 que evalúa `esComprobanteProveedorHonduras()` dentro
  del manejador, porque `param_modalidad` se lee del querystring después de registrar los handlers.
- `PRJ_PARAGUAY` (~3893-3909): `.blur` del número que completa a 7 y llama a `validarCompParaguay()`.

`PRJ_SANTA_ROSA` solo completa 3-3-9 al grabar en `FACTURACIONPROVEEDORES` (~1315-1338), y
`FORM_ONLOAD.js` (~178-183) sube `maxlength` a 3/3/9 en Santa Rosa FC y NC. En `form.html`, el
`maxlength` por defecto de las cajas es 4/4/8. `TALONARIO_ONSELECTITEM` carga letra, punto (4) y número
(8) desde el talonario propio; eso no cambia.

## Goals / Non-Goals

**Goals:**
- Un único punto que decide los largos (rama + modalidad) y un único registro de blur por caja.
- Que el operador pueda tipear el largo completo de cada rama (`maxlength` suficiente).

**Non-Goals:**
- Cambiar validaciones (`armarNroComprobanteHonduras`, el bloque de Santa Rosa al grabar, el largo
  13-15 del resto), el número que se graba o los webservices.
- Cambiar lo que carga `TALONARIO_ONSELECTITEM`.

## Decisions

1. **Una función de largos y un registro de blur** en el bloque de funciones de `FORM_SCRIPTS.js`:
   - `obtenerLargosNroComprobante()` devuelve `{ empresa, punto, valor }` según `param_modalidad` y
     precompilador, con la tabla y el orden de prioridad de la spec (Honduras → Santa Rosa → Plenitud →
     Paraguay → Ecuador → resto; `ORDENCOMPRA`/`NOTAPEDIDO` siempre 1-4-8).
   - `completarCerosNroComprobante(idCaja, campoLargo)` registra un `.blur` que lee los largos **dentro
     del manejador** (mismo motivo que Honduras: `param_modalidad` todavía no está al registrar), y
     completa solo si `/^\d+$/` y `largo <= destino`.
   - Reemplaza los blur de Plenitud y `completarCerosHonduras` (el código viejo se comenta con fecha,
     según la convención de no borrar código). `esComprobanteProveedorHonduras` y
     `armarNroComprobanteHonduras` siguen igual.
   - Alternativa descartada: agregar un bloque `if` por rama como los existentes: repite la lógica y
     deja ramas sin cubrir.
2. **Paraguay**: el blur del número deja de completar a 7 (lo hace la función común) pero sigue
   llamando a `validarCompParaguay()`. El handler común se registra antes que el de Paraguay, así la
   validación ve el valor ya completado (jQuery ejecuta los handlers en orden de registro).
3. **`maxlength`**: en `FORM_ONLOAD.js`, después de `inicializarFormulario()`, si el largo destino de una
   caja supera el `maxlength` actual se sube a ese largo (caso Ecuador y Santa Rosa ND: número 9). No se
   baja ningún `maxlength`, para no cortar letras ni formatos que hoy funcionan. El bloque existente de
   Santa Rosa queda como está.
4. **Santa Rosa al grabar**: se mantiene el padding del bloque de `FACTURACIONPROVEEDORES`; con el blur
   ya queda completado y ese código no cambia nada, pero sigue cubriendo valores cargados sin pasar por
   el blur (ej. carga masiva).

## Risks / Trade-offs

- [Plenitud deja de truncar la letra] → un valor de 2 caracteres en la letra antes se cortaba a 1; ahora
  queda y lo rechaza la validación al grabar. Aceptado en la propuesta.
- [Valores cargados por código (`setNroComprobante`, talonario, carga masiva) no disparan blur] → no se
  completan; ya vienen en el formato del talonario o del archivo. Sin cambio respecto de hoy.
- [Orden de handlers en Paraguay] → si el blur de Paraguay se registra antes que el común, valida el valor
  sin completar. Mitigación: el registro común se hace en el bloque de inicialización, antes del bloque
  `PRJ_PARAGUAY` (~3893); verificarlo en la prueba de Paraguay.
- [Rama sin base de prueba] → Ecuador, Santa Rosa y Paraguay se prueban forzando el precompilador en la
  consola (o con la base del cliente si está disponible), ya que DESARROLLO tiene un solo juego de
  precompiladores.
