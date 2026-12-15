## Why

En el SAC (`100384960-sac`), cuando el asistente actualiza una gestión desde la solapa "Actualizar
Gestión" y la deja en un estado que la cierra, el cliente no recibe ninguna respuesta. Se necesita
que, en ese momento, el sistema le envíe un email con un texto fijo de respuesta a su PQRS-F y las
observaciones que cargó el asistente. Para eso se usa el servicio de notificaciones, con una
plantilla configurable por base.

## What Changes

- Nuevo SP `PROC_GET_DATOS_NOTIF_CIERRE_REC(P_COD_MENSAJE_CLIENTE)`: dataset de la plantilla. Devuelve
  cliente, email, número de reclamo, fecha y `RESPUESTA` (el `MENSAJE` de esa actualización, escapado
  como HTML y con los saltos de línea como `<br>`).
- Nuevo webservice `PROC_GET_DATOS_NOTIF_CIERRE_REC`, que es el `COD_METODO_WEBSERVICE` de la plantilla.
- Nuevo script de configuración por base para la plantilla `EVENTO = 'CIERREGESTIONSAC'` en
  `PLANTILLAS_NOTIFICACIONES` (tipo `EMAIL`), con su parámetro `P_COD_MENSAJE_CLIENTE` en
  `PARAMS_PLANTILLAS_NOTIF`.
  - Es idempotente por `EVENTO`, no usa códigos fijos y no inserta nada si el webservice no existe en
    la base. Sigue el mismo patrón que `ALTARECLAMOAUTG`.
  - Cuerpo: el texto pedido, literal (sin número después de "PQRS-F"), con la respuesta entre los dos
    párrafos.
- Nuevo SP `PROC_PROGRAMAR_NOTIF_CIERRE_REC(P_COD_MENSAJE_CLIENTE)`, con contrato
  `RESULTADO`/`MENSAJE_ERROR`. Encola una fila en `EVENTOS_NOTIFICACIONES` y una en
  `PARAMS_EVENTOS_NOTIF`, solo si:
  - la plantilla existe y está activa;
  - el mensaje pertenece a un reclamo;
  - el estado grabado (`DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO`) tiene
    `RESULTADOS_RECLAMOS.CERRADO = 1`;
  - el cliente tiene email;
  - ese mensaje no tiene ya una notificación encolada.
- Nuevo webservice `PROC_PROGRAMAR_NOTIF_CIERRE_REC`, linkeado al formulario `100384960-sac`.
- `CONTROL_FORM_10008120_CLICK` (botón Actualizar de `tbAct`): después del OK de `GuardarTicketSac`,
  llama al webservice nuevo con el `COD_MENSAJE_CLIENTE` devuelto, sin bloquear al usuario. Si no
  corresponde notificar o el encolado falla, la gestión queda grabada y el mensaje de éxito es el
  mismo.

Fuera de alcance:
- El flag `CAT_MENSAJE.ENVIA_MAIL_ACTUALIZA_SAC` (existe pero no se usa): por decisión del
  desarrollador, el disparo es solo por estado `CERRADO = 1`.
- Configurar qué estados cierran la gestión (`RESULTADOS_RECLAMOS.CERRADO`): es dato de cada base. En
  DESARROLLO hoy no hay ninguno.
- El email a `@parquesanto.com.ec` que el mismo evento manda con `PRJ_SANTA_ROSA`, y el resto del
  evento.
- Notificar desde otros puntos del SAC (inicio de gestión, finalizar desde pendientes).

## Capabilities

### New Capabilities
- `sac/notificacion-email-cierre-gestion`: plantilla de notificación email de cierre de gestión del
  SAC, su dataset, su configuración portable por base y el encolado al actualizar una gestión a un
  estado que la cierra.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/100384960-sac/`. Solo cambia el evento existente
  `eventos/100384960-10038120-CONTROL_FORM_10008120_CLICK.js` (se edita el `.js`). No hay controles
  nuevos.
- **Tools MCP para el cambio estructural**:
  - `crear_webservice_desde_procedure` para `PROC_GET_DATOS_NOTIF_CIERRE_REC` y
    `PROC_PROGRAMAR_NOTIF_CIERRE_REC`, una vez aplicado cada SP.
  - `listar_webservices_del_formulario` para verificar el link del segundo (o
    `linkear_webservice_formulario` si no quedó linkeado).
  - `compilar_y_previsualizar` después del JS.
- **Cambios de BD**:
  - DDL: `CREATE OR ALTER PROCEDURE` de `PROC_GET_DATOS_NOTIF_CIERRE_REC` y
    `PROC_PROGRAMAR_NOTIF_CIERRE_REC`. Son objetos nuevos y ninguno existe en DESARROLLO.
  - Datos: alta o actualización de una fila en `PLANTILLAS_NOTIFICACIONES` y una en
    `PARAMS_PLANTILLAS_NOTIF`, con un script por base. En ejecución, el SP de encolado inserta en
    `EVENTOS_NOTIFICACIONES` y `PARAMS_EVENTOS_NOTIF`.
  - Sin cambios de esquema. Los scripts van en `db-scripts/sac/pendientes/` y se ejecutan solo con
    confirmación explícita del desarrollador.
  - No se modifica ningún SP, webservice, browser ni reporte existente (`GuardarTicketSac` /
    `PROC_INSERT_MENSAJE_RECLAMO` no cambian), así que no aplica `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas a declarar en `dependencias.json`**: `PROC_PROGRAMAR_NOTIF_CIERRE_REC`, que
  llama el formulario. `PROC_GET_DATOS_NOTIF_CIERRE_REC` no se declara: lo consume el servicio de
  notificaciones, no un formulario.
- **Orden de despliegue por base**: SP de datos → su webservice → script de plantilla → SP de encolado
  → su webservice → JS del formulario → marcar con `CERRADO = 1` los estados que cierran.
  - Si el JS llega antes que la plantilla, el SP devuelve `RESULTADO = 0` y la actualización no se ve
    afectada.
  - Si ningún estado tiene `CERRADO = 1`, nunca se notifica.
