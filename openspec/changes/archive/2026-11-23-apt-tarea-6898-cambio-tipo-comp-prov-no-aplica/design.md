# Design

## Context

Ver proposal.md (Why) para la causa raíz. Estado actual de `continuarModificar()` en `FORM_SCRIPTS`:

- `ValidarNroComp` se llama de forma síncrona (`asincrono` = `false`) solo si `ddlTipoComprobanteNuevo` tiene valor
  (la opción "...Seleccionar..." de `CargarDdl` vale `''`). El selector lista solo tipos del mismo `TIPO_COMPROBANTE`
  que el actual (`PROC_GET_TIPOS_COMP_X_TIPO`), incluido el propio tipo actual.
- `PROC_CTRL_NRO_COMPPROV` devuelve una fila con `RESULTADO` (1 válido, 0 rechazado) y `MENSAJE`. Fuera de Paraguay
  busca otro comprobante del mismo proveedor con el mismo `NRO_COMPROBANTE` y `COD_TIPO_COMPROBANTE`, **sin excluir el
  comprobante que se está modificando**.
- `PROC_UPDATE_COMP_PROVEEDORES` ya graba `COD_TIPO_COMPROBANTE` cuando recibe `CODTIPOCOMPNUEVO`.

## Goals / Non-Goals

**Goals:**
- Que el tipo elegido se grabe cuando la validación lo acepta, y que un rechazo cancele todo el guardado con aviso.

**Non-Goals:**
- Validar duplicado cuando solo cambia el número (hoy no se valida; comportamiento existente, fuera de la tarea).
- Regenerar el asiento contable ni recalcular DIOT por el cambio de tipo: el formulario ya permitía cambiar el tipo
  sin tocar el asiento; esto no cambia.
- Corregir por script el comprobante 13901 de tepic-prod.

## Decisions

- **Leer la respuesta como arreglo**: `resulVal.length > 0 && resulVal[0].RESULTADO == 1`. Es el contrato de
  `WebserviceJKMT.Ejecutar` (callback recibe filas). Sin cambios en el SP.
- **Cancelar el guardado ante rechazo**: una bandera (`validacionOk`) que el callback síncrono pone en `false`;
  después de la llamada, `if (!validacionOk) return;` antes de `PROC_GET_INTERNO_CBTE`/`actualizarfechacuota()`.
  Alternativa descartada: mantener el guardado parcial (actual), porque decía "Proceso realizado exitosamente"
  ocultando que el tipo no se aplicó, que es justo el síntoma de la tarea.
- **Mismo tipo = sin cambio**: si `ddlTipoComprobanteNuevo` == `codTipoComprobante`, no se valida ni se manda
  `CODTIPOCOMPNUEVO`. Alternativa descartada: agregar a `PROC_CTRL_NRO_COMPPROV` un parámetro para excluir el propio
  comprobante; toca un SP compartido (lo usa la carga de comprobantes) y es innecesario para este caso.
- **Errores visibles**: `callbackError` y respuesta vacía con `BSAlert` (convención `jk3-javascript-conventions`),
  reemplazando el `alert(error)` actual.
- **Tipo de nro. interno sin elección**: `tipoNroInternoOriginal` se usa solo si es 1 o 2; si no, 1.
  `PROC_UPDATE_COMP_PROVEEDORES` usa `TIPONROINTERNO` solo para elegir la columna de `NROINTERNO`, que el formulario no
  envía: mandar 1 no cambia datos (es lo que hacía antes de la tarea 6854). Alternativa descartada: aceptar 3 en
  `PROC_GET_INTERNO_CBTE` (SP compartido, fuera de alcance).
- El cambio se hace editando el `.js` existente con el código completo y releyéndolo en frío contra el original.

## Risks / Trade-offs

- [Usuarios acostumbrados a que Modificar guarde aunque el tipo falle] → ahora el rechazo bloquea todo; el
  `BSAlert` dice el motivo para que corrijan el tipo o lo dejen en "...Seleccionar...".
- [Cambiar el tipo de un comprobante contabilizado no actualiza el asiento] → comportamiento previo, documentado
  como non-goal; si el cliente lo necesita, va en otra tarea.
- [El JS de prod difiere del de DESARROLLO] → verificado: la versión vigente en tepic-prod (2026-11-21) tiene el mismo
  callback defectuoso; el pase lleva `FORM_SCRIPTS` completo.
