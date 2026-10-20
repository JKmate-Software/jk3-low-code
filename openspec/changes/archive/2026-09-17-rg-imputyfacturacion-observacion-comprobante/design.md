## Context

Ver `proposal.md` - Why. Puntos de partida técnicos relevantes (formulario `imputyfacturacion`, codProceso `1111111704`, instancia `jk3-DESARROLLO`):

- El panel Observaciones (`CONTROL_FORM_1117412099`) hoy contiene dos sub-paneles col-md-6: Propuesta (`CONTROL_FORM_1117412101`, `btnAgregarMensajeProp`) y Cliente (`CONTROL_FORM_1117412100`, `btnAgregarMensajeCli`). Ambos setean el hidden `FUENTE_HIDDEN` ("PROPUESTA"/"CLIENTES") y abren `MODAL_MENSAJE`.
- `MODAL_MENSAJE` (1117412102) ya tiene el textarea `OBSERVACIONES` (1117412107), el hidden `FUENTE_HIDDEN` (1117412111) y `btnGuardarMensaje` (1117412110), que hoy siempre persiste contra `PROC_AGREGAR_MENSAJE_JK3_FUT` ramificando por `FUENTE_HIDDEN`.
- La facturación corre en `FORM_SCRIPTS.js`: `continuaGrabacionDespuesDeValidacionDescuentos()` abre `MODAL_MOV_FONDOS` (iframe `/abm/movimientosfondos`); al volver, `continuarMovimientoFondoGuardado(codMovimientoFondo)` llama a `CallWebService("setProcesarPagosYF", dts)`.
- `setProcesarPagosYF` ejecuta `PROC_PROCESAR_PAGOS_YF` (24 parámetros de entrada, ~19 tablas, sin parámetro de observaciones). Es el único webservice construido sobre ese SP.
- Cuando `setProcesarPagosYF` vuelve, el JS ya arma la clave del comprobante para un `UPDATE` existente (`PROC_UPD_DTS_CLIENTE_COMPRO`):
  ```
  COD_TALONARIO   = ds[0].NRO_COMPROBANTE_FAC == null ? ds[0].COD_TALONARIO_FACTURACION : COD_TALONARIO_FC
  NRO_COMPROBANTE = ds[0].NRO_COMPROBANTE_FAC ?? ds[0].NRO_COMPROBANTE_FACTURACION
  ```
- `COMPROBANTES.OBSERVACIONES` ya es `BLOB` (sin límite práctico de longitud).
- Existe `ACTUALIZAR_OBSERVACIONES`, pero no sirve: copia observaciones de un comprobante a `DET_COMPROBANTES` y no recibe texto por parámetro.

## Goals / Non-Goals

**Goals:**
- Reutilizar `MODAL_MENSAJE` para una tercera fuente ("COMPROBANTE") sin tocar el comportamiento de "CLIENTES"/"PROPUESTA".
- Persistir la observación en `COMPROBANTES.OBSERVACIONES` sin modificar `PROC_PROCESAR_PAGOS_YF` ni su webservice.

**Non-Goals:**
- No se rediseña el modal de mensajes ni se generaliza a más de 3 fuentes.
- No se agrega la observación a NC/ND generadas en la misma corrida (fuera de alcance de la tarea).
- No se persiste histórico de observaciones del comprobante (solo el último texto cargado, sobreescribe).

## Decisions

- **Reutilizar `MODAL_MENSAJE` + `FUENTE_HIDDEN = "COMPROBANTE"`** en vez de un modal nuevo: evita duplicar el control `OBSERVACIONES`/textarea y el layout del modal. Alternativa descartada: modal propio — más controles nuevos sin necesidad, ya que `MODAL_MENSAJE` es genérico por diseño (el patrón `FUENTE_HIDDEN` ya soporta ramificar por origen).
- **Persistencia intermedia en un `HIDDEN` (`OBSERVACION_COMPROBANTE`)**, no en `GRILLA_MENSAJES`/`GRILLA_PROPUESTA`: la observación del comprobante no es un mensaje histórico de cliente/propuesta, es un dato transitorio hasta que se facture. Mismo patrón que ya usa `FUENTE_HIDDEN`, y sobrevive el ida y vuelta por el iframe `MODAL_MOV_FONDOS` (la página padre no se recarga).
- **Grabar después de que `setProcesarPagosYF` confirma éxito**, en `continuarMovimientoFondoGuardado()`, junto al bloque que ya llama a `PROC_UPD_DTS_CLIENTE_COMPRO` (misma clave `COD_TALONARIO`/`NRO_COMPROBANTE` ya calculada ahí) — evita recalcular la clave del comprobante y mantiene el `UPDATE` de observaciones fuera de la transacción de `PROC_PROCESAR_PAGOS_YF`, que no se toca.
- **SP nuevo `PROC_UPD_OBSERVACIONES_COMPROB`** (30 caracteres, dentro del límite de 31 de Firebird 3) en vez de extender `PROC_UPD_DTS_CLIENTE_COMPRO`: por convención (`firebird-conventions`) cada SP resuelve una sola responsabilidad; agregar un parámetro de observaciones a un SP ya usado en otro flujo (actualización de datos de cliente en el comprobante) mezclaría responsabilidades no relacionadas.
  - Prefijo: la convención documenta `PROC_GET_/PROC_LIST_/PROC_INS_/PROC_DEL_/PROC_VAL_` pero no un prefijo explícito para "actualizar" — se asume `PROC_UPD_` por analogía directa (operación es un `UPDATE`), ya que la lista de prefijos de la convención no es exhaustiva sobre este caso y no hay contraindicación. Si el desarrollador prefiere otro prefijo, es un ajuste de nombre sin impacto en specs/tasks.
  - Parámetros de entrada: `COD_TALONARIO INTEGER`, `NRO_COMPROBANTE INTEGER`, `OBSERVACIONES BLOB SUB_TYPE 1` (tipo "texto largo" de la convención, coincide con el tipo real de `COMPROBANTES.OBSERVACIONES`).
  - Es invocado directamente por el webservice nuevo (sin SP intermedio) → lleva el contrato estándar `RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)`.
  - Clasificación: público (`PROC_*`), sin split público/privado — el `UPDATE` es de una sola tabla sin lógica de negocio adicional que amerite separar un `PRV_*`.
- **Nombre del webservice nuevo = nombre exacto del SP** (`jk3-javascript-conventions`: un webservice se nombra igual al procedure que expone, sin prefijo): `PROC_UPD_OBSERVACIONES_COMPROB`, creado con `crear_webservice_desde_procedure(nombreProcedure: "PROC_UPD_OBSERVACIONES_COMPROB")` — idempotente y linkea al formulario en la misma llamada.
- **Invocación desde `continuarMovimientoFondoGuardado()` vía `WebserviceJKMT.Ejecutar`** (no `CallWebService`, que en este JS es un alias local sin callbacks explícitos de otro formulario y no está confirmado como forma estándar): con `callbackError` que solo informa el error al operador (`BSAlert`) sin abortar ni deshacer nada — la facturación ya se confirmó antes de esta llamada. Antes de invocar, validar que `OBSERVACION_COMPROBANTE` tenga contenido no vacío (si está vacío, no se invoca el webservice).
- **Fallo del `UPDATE` no revierte la facturación**: la factura ya fue emitida por `PROC_PROCESAR_PAGOS_YF` en una transacción ya confirmada; revertir solo la observación es la opción consistente con "no re-abrir" esa transacción. Alternativa descartada: reintentar automáticamente — fuera de alcance, el criterio de aceptación solo pide informar el error.

## Risks / Trade-offs

- [Condición de carrera entre el `UPDATE` de observaciones y otro proceso que lea `COMPROBANTES` justo después de facturar] → Bajo: es un `UPDATE` de una sola columna después de que el `INSERT` de `COMPROBANTES` ya confirmó; ventana mínima, mismo riesgo que ya asume `PROC_UPD_DTS_CLIENTE_COMPRO`.
- [El operador cierra el formulario o navega away entre facturar y que el `UPDATE` de observaciones responda] → Bajo: el `UPDATE` se dispara inmediato en el callback de éxito, antes de cualquier otra interacción del operador; si falla, el peor caso es una factura sin observación grabada (aceptado por el criterio de aceptación).
- [Nombre de prefijo `PROC_UPD_` no está en la lista documentada de `firebird-conventions`] → Aceptado como asunción registrada arriba; no bloquea la implementación, es ajustable sin tocar specs.
