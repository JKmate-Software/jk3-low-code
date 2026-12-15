## Context

Ver proposal.md (Why). El patrón ya está aplicado para el cierre de gestión
(`dm-sac-notif-email-cierre-gestion`, archivado el 2026-10-30): SP de dataset expuesto como
webservice, script de plantilla idempotente por `EVENTO` y SP de encolado con contrato
`RESULTADO`/`MENSAJE_ERROR` que el JS llama después de `GuardarTicketSac`.

El combo de estado del SAC (`ddlEstadoIni` / `ddlEstadoAct`) graba un **resultado**
(`RESULTADOS_RECLAMOS`). El flag `INICIADO` está en el estado al que pertenece ese resultado:

```
DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO
   └─▶ RESULTADOS_RECLAMOS (CERRADO)  ──COD_ESTADO_RECLAMO──▶  ESTADOS_RECLAMOS (INICIADO)
```

En DESARROLLO hay tres estados (ACTIVO con `INICIADO = 1`, FINALIZADO, EN TRAMITE) y los 30
resultados apuntan a ACTIVO. Un resultado puede tener `CERRADO = 1` y estar en un estado iniciado
(ej. "PRUEBA").

## Goals / Non-Goals

**Goals:**
- Que la regla "notificar si el estado es iniciado y no cierra" viva en la base, no en el JS.
- Que el email de inicio y el de cierre nunca salgan por el mismo mensaje.
- Que un error de notificación nunca afecte la grabación.

**Non-Goals:**
- Generalizar `PROC_PROGRAMAR_NOTIF_CIERRE_REC` para varios eventos.
- Notificar desde el modal Finalizar trámite.

## Decisions

- **SP de encolado nuevo en vez de generalizar el de cierre.** Alternativa descartada: agregar un
  parámetro de evento a `PROC_PROGRAMAR_NOTIF_CIERRE_REC`. Cambia la firma de un SP que ya llaman dos
  eventos y obliga a medir su impacto, a cambio de ahorrar unas 60 líneas.
- **Exclusión de `CERRADO = 1` en el SP de inicio.** Si el resultado cierra, gana el email de cierre.
  El SP de cierre no se toca. Alternativa descartada: no llamarlo desde Actualizar, que deja sin
  notificar las actualizaciones a estados iniciados.
- **Dataset propio por mensaje: `PROC_GET_DATOS_NOTIF_INICIO_REC`.** El texto (el de
  `ALTARECLAMOAUTG`) usa `[TIPO_SOLICITUD]`. Combina el patrón de `PROC_GET_DATOS_NOTIF_CIERRE_REC`
  (entrada `P_COD_MENSAJE_CLIENTE`, fecha del mensaje) con el cálculo de `PROC_GET_DATOS_NOTIF_RECLAMO`
  (`TIPO_SOLICITUD` = padre - categoría, con `IIF`). En el SAC, `GuardarTicketSac` graba la
  subcategoría si la hay y si no la categoría, así que la categoría del mensaje y su padre dan
  `Categoría - Subcategoría` o solo `Categoría`. Alternativas descartadas:
  - `PROC_GET_DATOS_NOTIF_CIERRE_REC`: no trae `TIPO_SOLICITUD`.
  - `PROC_GET_DATOS_NOTIF_RECLAMO`: va por `P_COD_RECLAMO` (no permite la clave por mensaje) y toma
    la categoría y la fecha del primer mensaje del reclamo.
- **Texto copiado, no referenciado.** Asunto y cuerpo son una copia literal de `ALTARECLAMOAUTG` en el
  script de `INICIOGESTIONSAC`. Así cada plantilla se edita por separado y el script no depende de que
  `ALTARECLAMOAUTG` exista en la base. El asunto lleva "N°" (no ASCII): el `SELECT` de verificación
  del script muestra el `ASUNTO` para detectar un charset incorrecto.
- **Clave del evento: `COD_MENSAJE_CLIENTE`, una notificación por mensaje.** Mismo criterio que el de
  cierre. El anti-duplicado busca en `PARAMS_EVENTOS_NOTIF` filtrando por el
  `COD_PLANTILLA_NOTIFICACION` de `INICIOGESTIONSAC`, así no choca con un evento de cierre del mismo
  mensaje.
- **Lectura del estado con `LEFT JOIN`.** Mensaje sin resultado o resultado sin estado → `INICIADO`
  nulo → no encola, con motivo.
- **Llamada en el JS:** dentro del callback OK de `GuardarTicketSac`, justo después de
  `var RESULTADO2 = resultados[0].COD_MENSAJE_CLIENTE;`, con
  `WebserviceJKMT.Ejecutar('PROC_PROGRAMAR_NOTIF_INICIO_REC', { P_COD_MENSAJE_CLIENTE: RESULTADO2 }, ...)`
  y callbacks que solo hacen `console.log`. En `CONTROL_FORM_10008120_CLICK` va a continuación de la
  llamada existente a `PROC_PROGRAMAR_NOTIF_CIERRE_REC`; las dos se llaman siempre y cada SP decide.
- **Resto de los campos de la plantilla** copiados de `CIERREGESTIONSAC` (tipo `EMAIL`,
  `CAMPO_DESTINATARIO = 'EMAIL'`, intervalos y `CANT_INTERVALO = 5`).
- **Nombres de 31 caracteres** (límite de Firebird 3), contados: `PROC_GET_DATOS_NOTIF_INICIO_REC` y
  `PROC_PROGRAMAR_NOTIF_INICIO_REC`.

## Risks / Trade-offs

- [En la base del cliente todos los resultados están en un estado iniciado] → Se notifica cada
  mensaje que no cierre, incluidas actualizaciones intermedias. Es lo pedido; queda como paso de
  despliegue revisar el reparto de resultados por estado.
- [Ningún estado tiene `INICIADO = 1`] → No se notifica nunca. Mismo paso de despliegue.
- [Una actualización a un resultado de estado iniciado sobre una gestión ya avisada] → Sale otro
  email "Recibimos tu solicitud" (uno por mensaje). La configuración del cliente tiene un único
  estado iniciado y volver a elegirlo es un error de usuario; no se previene. Si deja de serlo, se
  cambia la clave a `COD_RECLAMO`.
- [El webservice generado no respeta el nombre del parámetro] → Verificar con
  `consultar_parametros_webservice` que es `P_COD_MENSAJE_CLIENTE` antes de escribir el JS.
- [Rollback] → Sacar las dos llamadas del JS. El SP y la plantilla tienen su inverso en el
  encabezado de cada script. No se toca nada existente.
