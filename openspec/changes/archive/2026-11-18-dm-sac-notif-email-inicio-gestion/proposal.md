## Why

En el SAC (`100384960-sac`), el cliente recibe un email cuando su gestión se cierra (plantilla
`CIERREGESTIONSAC`, change `dm-sac-notif-email-cierre-gestion`), pero no recibe nada cuando se graba
un mensaje que deja la gestión en un estado iniciado. Se necesita el mismo mecanismo del servicio de
notificaciones para ese momento, con su propio asunto y texto.

## What Changes

- Nuevo SP `PROC_GET_DATOS_NOTIF_INICIO_REC(P_COD_MENSAJE_CLIENTE)`: dataset de la plantilla. Devuelve
  cliente, email, número de reclamo, la categoría del mensaje y su padre, `TIPO_SOLICITUD`
  (`Categoría - Subcategoría`, o solo `Categoría` si no hay subcategoría) y la fecha del mensaje.
- Nuevo webservice `PROC_GET_DATOS_NOTIF_INICIO_REC`, que es el `COD_METODO_WEBSERVICE` de la
  plantilla.
- Nuevo script de configuración por base para la plantilla `EVENTO = 'INICIOGESTIONSAC'` en
  `PLANTILLAS_NOTIFICACIONES` (tipo `EMAIL`), con su parámetro `P_COD_MENSAJE_CLIENTE` en
  `PARAMS_PLANTILLAS_NOTIF`.
  - Idempotente por `EVENTO`, sin códigos fijos. No inserta nada si falta el webservice del dataset.
  - Asunto y cuerpo: **copia literal** de la plantilla `ALTARECLAMOAUTG` (alta de solicitud desde
    autogestión, `abm/ingreso_reclamo`). Es una plantilla aparte, así el texto de cada una puede
    cambiar por separado.
- Nuevo SP `PROC_PROGRAMAR_NOTIF_INICIO_REC(P_COD_MENSAJE_CLIENTE)`, con contrato
  `RESULTADO`/`MENSAJE_ERROR`. Encola una fila en `EVENTOS_NOTIFICACIONES` y una en
  `PARAMS_EVENTOS_NOTIF`, solo si:
  - la plantilla existe y está activa;
  - el mensaje pertenece a un reclamo;
  - el resultado grabado (`DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO`) pertenece a un estado con
    `ESTADOS_RECLAMOS.INICIADO = 1`;
  - ese resultado **no** tiene `RESULTADOS_RECLAMOS.CERRADO = 1` (en ese caso corresponde el email
    de cierre);
  - el cliente tiene email;
  - ese mensaje no tiene ya una notificación de inicio encolada.
- Nuevo webservice `PROC_PROGRAMAR_NOTIF_INICIO_REC`, linkeado al formulario `100384960-sac`.
- JS: después del OK de `GuardarTicketSac`, llamar al webservice nuevo con el `COD_MENSAJE_CLIENTE`
  devuelto, sin bloquear al usuario, en:
  - `BTNGRABARINI_CLICK` (Nuevo ingreso, `btnGrabarIni`);
  - `CONTROL_FORM_10008120_CLICK` (Actualizar Gestión, `btnActualizarAct`).

Fuera de alcance:
- El modal Finalizar trámite (`CONTROL_FORM_10039735_CLICK`): no notifica inicio.
- Cambiar `PROC_PROGRAMAR_NOTIF_CIERRE_REC`, `PROC_GET_DATOS_NOTIF_CIERRE_REC`, la plantilla
  `CIERREGESTIONSAC`, la plantilla `ALTARECLAMOAUTG` o `GuardarTicketSac`.
- Evitar un segundo aviso si el asistente vuelve a elegir el resultado del estado iniciado en una
  gestión existente: la configuración del cliente tiene un único estado iniciado y hacerlo es un
  error de usuario.
- Configurar qué resultados pertenecen a un estado iniciado: es dato de cada base. En DESARROLLO los
  30 resultados están en el estado ACTIVO (`INICIADO = 1`).
- El email a `@parquesanto.com.ec` con `PRJ_SANTA_ROSA` y el resto de los eventos.

## Capabilities

### New Capabilities
- `sac/notificacion-email-inicio-gestion`: plantilla de notificación email de inicio de gestión del
  SAC, su configuración portable por base y el encolado al grabar un mensaje en un estado iniciado
  desde Nuevo ingreso o Actualizar Gestión.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/100384960-sac/` (hoy no está montado: hay que
  tomarlo antes de implementar). Cambian dos eventos existentes, editando su `.js`:
  - `eventos/100384960-1003881-BTNGRABARINI_CLICK.js`
  - `eventos/100384960-10038120-CONTROL_FORM_10008120_CLICK.js`

  No hay controles nuevos.
- **Tools MCP para el cambio estructural**:
  - `crear_webservice_desde_procedure` para `PROC_GET_DATOS_NOTIF_INICIO_REC` y
    `PROC_PROGRAMAR_NOTIF_INICIO_REC`, una vez aplicado cada SP.
  - `listar_webservices_del_formulario` para verificar el link (o `linkear_webservice_formulario`).
  - `compilar_y_previsualizar` después del JS.
- **Cambios de BD**:
  - DDL: `CREATE OR ALTER PROCEDURE` de `PROC_GET_DATOS_NOTIF_INICIO_REC` y
    `PROC_PROGRAMAR_NOTIF_INICIO_REC` (objetos nuevos, ninguno existe en DESARROLLO).
  - Datos: alta o actualización de una fila en `PLANTILLAS_NOTIFICACIONES` y una en
    `PARAMS_PLANTILLAS_NOTIF`, con un script por base. En ejecución, el SP inserta en
    `EVENTOS_NOTIFICACIONES` y `PARAMS_EVENTOS_NOTIF`.
  - Sin cambios de esquema. Scripts en `db-scripts/sac/pendientes/`, se ejecutan solo con
    confirmación explícita del desarrollador.
  - No se modifica ningún SP, webservice, browser ni reporte existente, así que no aplica
    `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas a declarar en `dependencias.json`**: `PROC_PROGRAMAR_NOTIF_INICIO_REC`.
  `PROC_GET_DATOS_NOTIF_INICIO_REC` no se declara: lo consume el servicio de notificaciones, no el JS.
- **Orden de despliegue por base**: SP de datos → su webservice → script de plantilla → SP de
  encolado → su webservice → JS.
- **Configuración por base**: revisar qué resultados pertenecen a un estado con `INICIADO = 1`. Si
  todos lo están (como en DESARROLLO), se notifica cada mensaje que no cierre.
