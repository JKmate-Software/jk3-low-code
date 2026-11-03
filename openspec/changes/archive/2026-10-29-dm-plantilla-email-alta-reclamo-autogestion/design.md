## Context

El servicio de notificaciones trabaja sobre `PLANTILLAS_NOTIFICACIONES`: por cada `EVENTO` activo
ejecuta `PROC_GET_EVENTO_NOTIF_PEND(EVENTO)`, que arma
`SELECT FIRST <CANT_INTERVALO> ...` sobre `EVENTOS_NOTIFICACIONES` pendientes y devuelve el `SSQL` del
webservice de la plantilla (`COD_METODO_WEBSERVICE`). El servicio ejecuta ese `SSQL` con los valores
de `PARAMS_EVENTOS_NOTIF`, toma el destinatario de la columna `CAMPO_DESTINATARIO` y reemplaza los
marcadores `[COLUMNA]` de `ASUNTO`/`PLANTILLA`. Los valores los lee `PROC_GET_PARAMS_NOTIF_PEND`,
que cruza `PARAMS_EVENTOS_NOTIF` con `PARAMS_PLANTILLAS_NOTIF` por (plantilla, `ORDEN`).

Los SPs que hoy encolan (`PROC_PROGRAMAR_CONFIRMACION`, `PROC_INS_EVENTO_NOTIF_COD_VAL`, etc.)
insertan el evento con `GEN_ID(GEN_EVENTOS_NOTIFICACIONES, 1)` y el código de plantilla fijo.

En `abm/ingreso_reclamo`, el alta de solicitud con texto libre y adjunto es el botón
`CONTROL_FORM_100201508` (`CONTROL_FORM_100201508_CLICK`): llama a `PROC_INSERT_RECLAMO_ARCHIVO`, que
inserta el mensaje con `PROC_INSERT_MENSAJE_RECLAMO` (devuelve `COD_RECLAMO_RES`, hoy descartado) y
el adjunto con `PROC_IN_ARCHIVO_AD_SAC`. En el OK muestra el `BSAlert` de éxito y llama a
`REINICIAR_CLICK`, que reinicia el asistente sin recargar la página. `RESULTADO` de
`PROC_INSERT_RECLAMO_ARCHIVO` es el que devuelve `PROC_IN_ARCHIVO_AD_SAC` (pisa el del mensaje).
`guardarFormulario()` (asistente con ítems de formulario) da de alta por otra ruta
(`guardarResultadoReclamo`) que no notifica.

El alta desde autogestión deja: `RECLAMOS` → `DET_RECLAMOS_CLIENTES` (una fila por mensaje, el
primero es el de alta) → `MENSAJES_CLIENTES` (`COD_CLIENTE`, `COD_CATEGORIA_MENSAJE`) →
`CAT_MENSAJE` (con `COD_CAT_MENSAJE_PADRE`).

Motivación y alcance: ver proposal.md. Requisitos: ver
`specs/ingreso_reclamo/notificacion-email-alta-solicitud/spec.md`.

## Goals / Non-Goals

**Goals:**
- Que la plantilla se pueda dar de alta en cualquier base de cliente con un único script, sin
  depender de los códigos de DESARROLLO.
- Que cada alta de solicitud desde autogestión encole su notificación sin afectar el alta.

**Non-Goals:**
- Decidir qué categorías notifican.
- Validar en el backend la identidad del cliente que llama (se resuelve estructuralmente aparte).

## Decisions

1. **SP de lectura sin contrato `RESULTADO`/`MENSAJE_ERROR`.** Sus columnas se mapean 1:1 a
   marcadores, igual que `PROC_GET_CONTRATO_VENTASS` en las plantillas existentes. Un reclamo
   inexistente devuelve dataset vacío. Lo decidió el desarrollador. Naming `PROC_GET_` y parámetro
   `P_` según `firebird-conventions` (`PROC_GET_DATOS_NOTIF_RECLAMO` = 28 caracteres, menos de 31).
2. **Primer mensaje del reclamo (`SELECT FIRST 1 ... ORDER BY FECHA_ORDEN`).** Un reclamo puede tener
   decenas de mensajes de seguimiento (hasta 139 en DESARROLLO). El join directo duplicaría filas, y
   la categoría relevante es la que eligió el cliente al dar el alta.
   Alternativa descartada: `MIN(COD_MENSAJE_CLIENTE)`, porque supone generadores monótonos.
3. **Padre directo, no raíz.** "Categoría principal" es la hoja y "padre" su padre inmediato
   (definido por el desarrollador). Con un solo `LEFT JOIN` no hace falta recorrer el árbol.
4. **`TIPO_SOLICITUD` calculado en el SP.** El padre puede ser NULL (en DESARROLLO solo 1 de 52
   categorías tiene padre). Armar el texto en el SP evita marcadores vacíos y lógica condicional en
   la plantilla.
5. **Fecha con `LPAD`/`EXTRACT` en vez de `FORMATO_FECHA_PUNTO`.** Da `dd/mm/aaaa`, lo que pidió el
   desarrollador, y no depende de un SP auxiliar que podría faltar o variar entre bases.
6. **`EXECUTE BLOCK` con `UPDATE OR INSERT ... MATCHING` en vez de `PROC_CREAR_PLANTILLA_NOTIF`.** Ese
   SP hardcodea el webservice `11174859`, genera un `EVENTO` aleatorio y un parámetro fijo. El bloque
   resuelve los códigos por nombre/evento, lo que lo hace portable e idempotente. En la
   re-ejecución actualiza el contenido para que el mismo script sirva para corregir el texto.
7. **Webservice faltante → `EXIT` silencioso más `SELECT` de verificación.** No existe una
   excepción genérica reutilizable garantizada en todas las bases, y crear una sería DDL extra por
   base. El `SELECT` final hace visible el caso.
8. **Valores de envío** iguales a las plantillas email que funcionan (`CANT_INTERVALO = 5`, 10/600
   `seg`). `COPIA` y `COD_CORREO` quedan en NULL; cada base puede ajustarlos después.
   `ES_CARTA_RECLAMO = 0`, `EDITABLE = 0`.
9. **Plantilla por `EVENTO` en el SP de encolado**, no por código fijo como los `PROC_PROGRAMAR_*`
   existentes: el código de la plantilla cambia por base (en DESARROLLO es 24).
10. **`P_COD_CLIENTE` desde el JS.** El SP verifica que el cliente del primer mensaje del reclamo sea
    `P_COD_CLIENTE`. Como llega de `_usuario.COD_CLIENTE` no es una protección fuerte, pero evita
    disparar mails probando números de reclamo. Lo decidió el desarrollador: la validación de
    identidad en el backend se está resolviendo estructuralmente aparte.
11. **Duplicados por `PARAMS_EVENTOS_NOTIF`**: se busca un evento de la plantilla con
    `NOMBRE = 'P_COD_RECLAMO'` y `VALOR_ENTERO = P_COD_RECLAMO`. Pone un tope de un mail por reclamo
    aunque el webservice se llame varias veces.
12. **Validaciones con `RESULTADO = 0`, sin excepción ni `WHEN ANY`.** Todos los motivos para no
    encolar son esperables (cliente sin email, plantilla desactivada en una base) y no deben cortar
    el flujo de quien llama.
13. **Llamada asincrónica y silenciosa en el JS**, dentro del OK de `PROC_INSERT_RECLAMO_ARCHIVO` en
    `CONTROL_FORM_100201508_CLICK` y antes del `BSAlert` de éxito, solo si `COD_RECLAMO` vino
    cargado (no se usa `RESULTADO`: ver contexto). El error, el `RESULTADO = 0` o la falta de
    `COD_RECLAMO` solo van a `console.warn`. El mail es accesorio; el alta no puede fallar ni mostrar
    errores por él. Al principio se ubicó en `guardarFormulario()`; el desarrollador corrigió que el
    alta a notificar es la de este botón, y `guardarFormulario()` vuelve al original.
14. **`COD_RECLAMO` como salida nueva de `PROC_INSERT_RECLAMO_ARCHIVO`.** `COD_RECLAMO_RES` ya lo
    calcula `PROC_INSERT_MENSAJE_RECLAMO`; exponerlo es un cambio aditivo (riesgo BAJO, único
    consumidor este formulario). Alternativas descartadas: buscar el reclamo después por cliente y
    fecha (frágil ante altas simultáneas) y encolar dentro del SP (acopla el alta a las
    notificaciones y saca el disparo del formulario). Lo decidió el desarrollador.

## Risks / Trade-offs

- [Generador atrasado respecto de la tabla] → En DESARROLLO `GEN_PLANTILLAS_NOTIFICACIONES` = 22
  con plantillas 30/31 cargadas a mano. Un `UPDATE OR INSERT` sobre un `GEN_ID` ocupado pisaría una
  plantilla ajena. Mitigación (detectada en apply): si la plantilla es nueva, se avanza el generador
  hasta un código libre y se hace `INSERT`. El `UPDATE OR INSERT` solo opera sobre la fila propia.

- [Cliente sin `EMAIL`] → El dataset devuelve `EMAIL` NULL y el servicio no tendría destinatario.
  El SP de encolado no encola esos casos (`RESULTADO = 0`).
- [Nombre de parámetro desalineado] → `P_COD_RECLAMO` tiene que coincidir en el webservice, en
  `PARAMS_PLANTILLAS_NOTIF` y en `PARAMS_EVENTOS_NOTIF`. Queda documentado en proposal y spec.
- [`P_COD_CLIENTE` manipulable desde el navegador] → Se puede saltar conociendo el código de
  cliente del dueño del reclamo. El daño queda acotado: el mail va siempre al dueño, sin datos para
  quien lo dispara, y como máximo uno por reclamo (decisión 11).
- [`RESULTADO` de `PROC_INSERT_RECLAMO_ARCHIVO` no refleja el alta del mensaje] → Es el del
  adjunto. El JS decide por `COD_RECLAMO` y el SP de encolado valida igual que el reclamo exista.
- [Modificar un SP existente] → Solo se agrega una salida al final de `RETURNS`; el respaldo previo
  queda en `rollback/` y el consumidor actual (`SELECT *` en el webservice) la ignora hasta usarla.
- [Script corrido antes que el webservice] → No inserta nada. El `SELECT` de verificación lo
  muestra y basta con re-ejecutarlo.
- [Texto genérico para todos los clientes] → Sin datos propios de cada empresa. Se edita por base
  re-ejecutando el script con el texto ajustado o desde el ABM de plantillas.

## Migration Plan

Por base: (1) aplicar el DDL del SP, (2) crear el webservice `PROC_GET_DATOS_NOTIF_RECLAMO`, (3)
ejecutar el script de plantilla y revisar el `SELECT` de verificación, (4) aplicar el DDL del SP de
encolado, (5) crear el webservice `PROC_PROGRAMAR_NOTIF_RECLAMO`, (6) aplicar
`PROC_INSERT_RECLAMO_ARCHIVO` con la salida `COD_RECLAMO`, (7) publicar el JS del formulario.
Para revertir el SP existente: `rollback/<AAAAMMDD>-proc-insert-reclamo-archivo-rollback.sql`.
Rollback: `UPDATE PLANTILLAS_NOTIFICACIONES SET ACTIVO = 0 WHERE EVENTO = 'ALTARECLAMOAUTG'`. Con la
plantilla inactiva el SP de encolado devuelve `RESULTADO = 0` y el JS no muestra nada, así que el
resto puede quedar sin efecto.
