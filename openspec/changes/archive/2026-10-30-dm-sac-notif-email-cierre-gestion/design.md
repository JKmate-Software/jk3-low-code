## Context

Ver proposal.md (Why). El patrón ya está aplicado en DESARROLLO por el change
`dm-plantilla-email-alta-reclamo-autogestion` (plantilla `ALTARECLAMOAUTG`): un SP de dataset
expuesto como webservice, un script de plantilla idempotente por `EVENTO` y un SP de encolado con
contrato `RESULTADO`/`MENSAJE_ERROR` que el formulario llama después de grabar. Este change replica
ese patrón para el cierre de gestión del SAC.

`GuardarTicketSac` (`PROC_INSERT_MENSAJE_RECLAMO`) devuelve `COD_RECLAMO_RES` y
`COD_MENSAJE_CLIENTE`. Cada actualización es un mensaje nuevo, con su estado en
`DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO`.

## Goals / Non-Goals

**Goals:**
- Que la regla "notificar solo si el estado cierra" viva en la base, no en el JS.
- Que un error de notificación nunca afecte la grabación de la gestión.

**Non-Goals:**
- Reutilizar o modificar `PROC_PROGRAMAR_NOTIF_RECLAMO` / `PROC_GET_DATOS_NOTIF_RECLAMO`.
- Usar `CAT_MENSAJE.ENVIA_MAIL_ACTUALIZA_SAC`.

## Decisions

- **Clave del evento: `COD_MENSAJE_CLIENTE`, no `COD_RECLAMO`.** Una gestión se actualiza muchas
  veces y podría cerrarse, reabrirse y volver a cerrarse. La respuesta del email es la de esa
  actualización puntual, y deduplicar por mensaje evita doble encolado si se reintenta la misma
  llamada. Alternativa descartada: reutilizar `PROC_PROGRAMAR_NOTIF_RECLAMO`, que tiene el `EVENTO`
  fijo y bloquea si el reclamo ya tiene una notificación.
- **El JS llama siempre al SP de encolado y el SP decide.** La validación de `CERRADO = 1` se hace
  en el SP, contra el estado efectivamente grabado. Alternativa descartada: filtrar en el JS con el
  valor de `ddlEstadoAct`, porque obliga a traer el flag al formulario y duplica la regla.
- **`RESPUESTA` sale del dataset ya escapada como HTML.** El cuerpo de la plantilla es HTML y las
  observaciones son texto libre. Se escapan `&`, `<` y `>`, y después los saltos de línea se
  convierten en `<br>`. Va como `VARCHAR(8000)`, igual que el resto de los campos del dataset, porque
  no está confirmado que el servicio de notificaciones reemplace marcadores con un `BLOB`.
  Observaciones de más de 8000 caracteres se truncan.
- **Asunto `Respuesta a tu PQRS-F`.** El pedido no definió un asunto. Este es un supuesto que se
  corrige reejecutando el script de plantilla.
- **Cuerpo sin saludo ni pie.** Va el texto pedido, literal, con la respuesta entre los dos
  párrafos. A diferencia de `ALTARECLAMOAUTG`, no lleva "Hola [CLIENTE]" ni "mensaje automático".
- **Nombres de SP de 31 caracteres** (límite de Firebird 3), contados:
  `PROC_GET_DATOS_NOTIF_CIERRE_REC` y `PROC_PROGRAMAR_NOTIF_CIERRE_REC`. El prefijo `PROGRAMAR` sigue
  al antecedente `PROC_PROGRAMAR_NOTIF_RECLAMO`.
- **Llamada en el JS:** dentro del callback OK de `GuardarTicketSac`, después de leer
  `RESULTADO2 = resultados[0].COD_MENSAJE_CLIENTE` y antes del `BSAlert`. Usa
  `WebserviceJKMT.Ejecutar('PROC_PROGRAMAR_NOTIF_CIERRE_REC', { P_COD_MENSAJE_CLIENTE: RESULTADO2 }, ...)`
  con callbacks que solo registran en consola. No se agregan `alert` nuevos.

## Risks / Trade-offs

- [Ningún estado tiene `CERRADO = 1` en la base del cliente] → No se notifica nunca. Queda como paso
  de despliegue en proposal.md: marcar los estados que cierran.
- [El nombre del parámetro del webservice generado no coincide con el del SP] → Después de
  `crear_webservice_desde_procedure`, verificar con `consultar_parametros_webservice` que se llama
  `P_COD_MENSAJE_CLIENTE` antes de escribir el JS.
- [`CAMPO_DESTINATARIO = 'EMAIL'` con varios mails o un mail inválido en `CLIENTES.EMAIL`] → El
  comportamiento es el mismo que ya tiene `ALTARECLAMOAUTG`. No se valida el formato.
- [Rollback] → Sacar la llamada del JS. Los objetos nuevos tienen el `DROP`/`DELETE` inverso en el
  encabezado de cada script. No se toca nada existente.
